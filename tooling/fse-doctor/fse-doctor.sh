#!/usr/bin/env bash
# ============================================================================
# fse-doctor — FSE conformance validator + structural pass
# ----------------------------------------------------------------------------
# Reads a holding's FSE_CONFORMANCE.md (the fenced yaml block), validates it,
# reports pin drift against fse-core, and runs a structural pass that enforces
# the holding's declared bindings.
#
#   Layer 1  SCHEMA      -> FAIL (exit 1)   malformed/incomplete conformance file
#   Layer 2  PIN DRIFT   -> WARN            how many fse-core tags behind the pin is
#   Layer 3  STRUCTURAL  -> FAIL (exit 1)   binding violations not covered by a
#                                           deviation's scope glob
#
# A deviation entry with a `scope:` glob suppresses structural findings whose
# path matches, and only for the USO named in its `rule:`. A deviation with no
# scope is advisory: findings are still reported.
#
# A value the conformance template shipped is refused. Each is valid by its
# form, which is why the format checks pass it, and each is impossible or was
# never anybody's: the example holding name; a rebase or a doctor date earlier
# than the first release that carried this file and a doctor, 1.3.0; a pin on
# a release earlier than that one, which holds no doctor to be the matching
# enforcer of; and the example deviation's own summary and reason. A slot left
# as the template publishes it is refused the same way. Through 1.15.0 a file
# copied from the template of any release from 1.3.0 to 1.13.0, and never
# opened, was reported clean.
#
# Where FSE_STATE.md at the root states an FSE version in its version field,
# that version is the pin's: one fact, written in two files.
#
# The block is read a line at a time; this is not a YAML parser. A ledger
# entry opens at a list mark and its fields are the lines at the column of its
# first one. What is deeper is inside a field, and is not read. What the
# reader cannot place is a finding: an entry with no id, a field written with
# no entry open, a line that stands short of its entry's fields, indentation
# that is not spaces, a ledger written on the deviations line itself or
# beneath a line that says there is none, and a field written twice — at the
# margin, among the bindings, or in one entry. Through 1.15.0 an entry opened
# only at "- id:", so an entry written with another key first gave its fields,
# its scope among them, to the entry before.
#
# A value ends where YAML ends it: at the quotation mark that closes it, or at
# the first comment sign that follows a space. A block ends at the next key at
# the margin, however that key is written, and a block written twice is read
# once. A value is read on one line: one that opens a quotation mark, a
# bracket or a brace and does not close it there is a finding, and in the
# ledger neither the entry it stands in nor anything beneath it is read. A
# line is read from its start as YAML reads it, past every mark, tag, anchor
# and key that can stand before a value.
#
# The structural pass reads the files git tracks under the root. A root that
# is not inside a git repository, one that tracks nothing, and one whose every
# tracked file is under a path the pass does not read, are each a subject it
# did not see: it refuses, exit 2. Through 1.15.0 it read no file in each case
# and reported clean.
#
# What this cannot see is stated in the README beside this file, form by form,
# and each form is planted by tooling/blind-spot-proofs/prove.sh.
#
# Zero dependencies beyond bash, awk, sed, grep, git, curl — fse-core has no
# build and takes no runtime dependencies.
#
# Usage:  fse-doctor.sh                 (run from a holding's bedrock root)
#         fse-doctor.sh --file PATH     (explicit conformance file)
#         fse-doctor.sh --root PATH     (holding root to scan)
#         fse-doctor.sh --no-net        (skip the pin-drift fetch)
#         fse-doctor.sh --quiet         (findings only)
#
# Exit:   0 clean (warnings allowed) | 1 findings | 2 cannot run: a usage
#         error, no conformance file, no yaml block in it, or no tracked file
#         for the structural pass to read
# ============================================================================
set -u
export LC_ALL=C

CORE_REPO="https://github.com/Joticle-Git/fse-core.git"
SUPPORTED_SCHEMA=1
# The first release that carried a conformance file and a doctor to read it,
# and the day it was cut. Nothing a conformance file states can be older.
FIRST_TAG="v1.3.0"; FIRST_MAJOR=1; FIRST_MINOR=3; FIRST_DAY="2026-07-26"
# What the template has shipped in fields whose form is free.
TEMPLATE_HOLDING="ExampleHolding"
TEMPLATE_DEV_SUMMARY="one-line description of the deviation"
TEMPLATE_DEV_REASON="why the deviation exists and cannot be removed now"
VERBS="create|alter|seed|drop|fix|verify"
# A hard-coded visual literal after a colon: a hex colour, rgb()/rgba(), or a
# non-zero px length. Written without \b, which is a GNU extension: each word
# boundary is spelled out as the character class it stands for.
W='0-9A-Za-z_'
LITERAL_RE=":[^;{]*#[0-9a-fA-F]{3,8}([^$W]|\$)|:([^;{]*[^$W;{])?rgba?\(|:[^;{]*[^0a-zA-Z-][1-9][0-9]*px([^$W]|\$)"
LAYOUT_A_RE="^db/[A-Za-z0-9_]+/[0-9]{3}_(${VERBS})_[a-z0-9_]+\.sql\$"

CONF=""; ROOT=""; NO_NET=0; QUIET=0
fail_hits=(); warn_hits=(); note_hits=(); suppressed=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --file)  CONF="${2:-}"; shift 2 ;;
    --root)  ROOT="${2:-}"; shift 2 ;;
    --no-net) NO_NET=1; shift ;;
    --quiet) QUIET=1; shift ;;
    -h|--help) awk 'NR <= 2 { next } /^# =+$/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    *) echo "unknown arg: $1" >&2; exit 2 ;;
  esac
done

[[ -z "$ROOT" ]] && ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
[[ -z "$CONF" ]] && CONF="$ROOT/FSE_CONFORMANCE.md"
if [[ ! -f "$CONF" ]]; then
  echo "fse-doctor: no FSE_CONFORMANCE.md at $CONF" >&2
  echo "            run from a holding's bedrock root, or pass --file" >&2
  exit 2
fi

fail() { fail_hits+=("$1"); }
warn() { warn_hits+=("$1"); }
note() { note_hits+=("$1"); }
say()  { [[ $QUIET -eq 1 ]] || printf '%s\n' "$1"; }

# ---------------------------------------------------------------------------
# Extract the first fenced yaml block, strip comments and blanks.
# ---------------------------------------------------------------------------
YAML="$(awk '/^```yaml/{f=1;next} /^```/{if(f)exit} f' "$CONF")"
if [[ "$YAML" != *[![:space:]]* ]]; then
  echo "fse-doctor: no fenced \`\`\`yaml block found in $CONF" >&2
  exit 2
fi
# The value of a line, as YAML ends it. A value that opens with a quotation
# mark ends at the mark that closes it, and what follows is not part of it.
# Any other value ends at the first comment sign that follows a space.
# Inside single marks a doubled mark is YAML's way of writing one, and does
# not end the value. Inside double marks a backslash and the character after
# it are read together, so a mark written after one does not end the value
# and a mark written after two does. Nothing else written with a backslash
# is interpreted, and a doubled mark is kept as it is written.
# Through 1.15.0 a comment was taken off only where no quotation mark stood
# after its sign. One that held a mark stayed in the value: the example
# holding followed by such a comment was not the example, a date followed by
# one was not a date, and a scope followed by one matched nothing, unsaid.
DQ_RE='^"([^"\\]|\\.)*"'
SQ_RE="^('([^']|'')*')([^']|\$)"
strip_comment() {
  local v="$1"
  v="${v#"${v%%[![:space:]]*}"}"
  if   [[ "$v" =~ $DQ_RE ]]; then printf '%s' "${BASH_REMATCH[0]}"
  elif [[ "$v" =~ $SQ_RE ]]; then printf '%s' "${BASH_REMATCH[1]}"
  elif [[ "$v" == \#* ]]; then :
  else printf '%s' "${v%%[[:space:]]#*}"
  fi
}

# What a line states, and what it opens and does not close. A value is read
# on one line. To a YAML parser a value that opens a quotation mark, a bracket
# or a brace runs to the line that closes it, wherever the lines between
# stand. To this reader each of those is a line of its own, and through
# 1.15.0 one that reads like a field was taken for a field: a scope of every
# path, inside a quoted summary that ran over three lines, was the entry's.
# A line is read from its start as YAML reads it: past every mark that can
# stand before a value — a list mark, and the question mark that opens a key
# written out in full — past every tag and anchor, and past every key, written
# plainly, in quotation marks or in brackets. The colon that opens the value
# of a key written out in full is read as a key with nothing before its
# colon. As first built in this release the value was looked for after a
# list mark, after a key and at the start of the line, and a quotation mark
# left open after a question mark, a colon or a tag was not seen.
# The text of a value is what stands deeper than the mark or the key the
# value belongs to. For an item written straight after its list mark that is
# the mark: an entry written as a block of text has no fields, and as first
# built in this release the lines of its text were read as fields.
#   value_of BODY COLUMN   BODY is a line without its indentation
#     V_OPEN  1 where the line opens what it does not close
#     V_HAS   1 where the line states a value: what is deeper than V_COL is its text
#     V_COL   the column of the mark or the key the value belongs to
#     V_BARE  1 where the line holds one mark at most, tags and anchors, and
#             nothing else. A mark followed by a second mark is not a mark
#             alone: the second opens a list, or a key, inside what the first
#             opened. As first built in this release it was read as one, and
#             the lines beneath a list written so were read as an entry's.
V_OPEN=0; V_HAS=0; V_COL=0; V_BARE=0; F_END=0
KEY_RE='^(([^:]|:[^[:space:]])*):([[:space:]]+(.*))?$'
QKEY_RE='^[[:space:]]*:([[:space:]]+(.*))?$'
flow_closed() {                # $1 begins with a bracket or a brace -> 0 where the line closes it, F_END the place after
  local s="$1" n=${#1} i=0 c depth=0 q="" start=1 prev=""
  while (( i < n )); do
    c="${s:i:1}"
    if [[ "$q" == '"' ]]; then
      if [[ "$c" == "\\" ]]; then i=$(( i + 1 )); elif [[ "$c" == '"' ]]; then q=""; fi
    elif [[ "$q" == "'" ]]; then
      if [[ "$c" == "'" ]]; then
        if [[ "${s:i+1:1}" == "'" ]]; then i=$(( i + 1 )); else q=""; fi
      fi
    else
      case "$c" in
        '"'|"'") (( start )) && q="$c"; start=0 ;;   # a mark opens a quoted value only where a value begins
        '['|'{') depth=$(( depth + 1 )); start=1 ;;
        ']'|'}') depth=$(( depth - 1 )); if (( depth == 0 )); then F_END=$(( i + 1 )); return 0; fi; start=0 ;;
        ','|':') start=1 ;;
        '#')     [[ "$prev" == [[:space:]] ]] && return 1; start=0 ;;
        [[:space:]]) ;;
        *)       start=0 ;;
      esac
    fi
    prev="$c"; i=$(( i + 1 ))
  done
  return 1
}
value_of() {
  local v="$1" col=$2 at rest keyed=0 marks=0
  V_OPEN=0; V_HAS=0; V_COL=$2; V_BARE=0
  while :; do
    while [[ "$v" == [-?] || "$v" == [-?][[:space:]]* ]]; do       # a mark that can stand before a value
      V_COL=$col; marks=$(( marks + 1 ))
      rest="${v:1}"; rest="${rest#"${rest%%[![:space:]]*}"}"; col=$(( col + ${#v} - ${#rest} )); v="$rest"
    done
    at=$col
    while [[ "$v" == [\&\!]* ]]; do                               # a tag or an anchor stands before what it marks
      if [[ "$v" == *[[:space:]]* ]]; then rest="${v#*[[:space:]]}"; rest="${rest#"${rest%%[![:space:]]*}"}"; else rest=""; fi
      col=$(( col + ${#v} - ${#rest} )); v="$rest"
    done
    case "$v" in
      ""|\#*)  (( keyed || marks > 1 )) || V_BARE=1; return 0 ;;  # nothing is stated: what is deeper is structure
      \"*)     if [[ "$v" =~ $DQ_RE ]]; then rest="${v:${#BASH_REMATCH[0]}}"; else V_OPEN=1; return 0; fi ;;
      \'*)     if [[ "$v" =~ $SQ_RE ]]; then rest="${v:${#BASH_REMATCH[1]}}"; else V_OPEN=1; return 0; fi ;;
      \[*|\{*) if flow_closed "$v"; then rest="${v:F_END}"; else V_OPEN=1; return 0; fi ;;
      # Plain words end at a comment. What a comment holds is neither a key
      # nor a value, and a quotation mark written there opens nothing.
      *)       if [[ "${v%%[[:space:]]#*}" =~ $KEY_RE ]]; then rest="${v:${#BASH_REMATCH[1]}}"; else V_HAS=1; return 0; fi ;;
    esac
    # A key, where a colon follows: plain words, or what is quoted or bracketed
    # and closed. The value it states is what follows the colon.
    if [[ "$rest" =~ $QKEY_RE ]]; then
      V_COL=$at; keyed=1; rest="${BASH_REMATCH[2]}"; col=$(( col + ${#v} - ${#rest} )); v="$rest"; continue
    fi
    V_HAS=1; return 0
  done
}
unquote() { local v="$1"; v="${v%\"}"; v="${v#\"}"; v="${v%\'}"; v="${v#\'}"; printf '%s' "$v"; }
trim() { local v="$1"; v="${v#"${v%%[![:space:]]*}"}"; v="${v%"${v##*[![:space:]]}"}"; printf '%s' "$v"; }

# The lines beneath a key at the margin, to the next key there. A key at the
# margin is a line that begins there with something other than a list mark or
# a comment sign and holds a colon followed by a space or by nothing, which is
# how YAML tells a key from other text. Through 1.15.0 only a key written in
# lower-case letters and underscores ended a block, and the lines beneath any
# other were read as part of the block above: a line named scope, there, was
# given to the last entry of the ledger.
# A key written twice at the margin is a finding that says the first is read.
# The first block is the one given here. Through 1.15.0 the lines of both were
# read as one, so a second ledger was applied whole.
block() {                      # $1=key at the margin -> the lines of its block; with $2, every line but those and the key's
  printf '%s\n' "$YAML" | awk -v k="$1:" -v rest="${2:-0}" '
    !seen && index($0, k) == 1 { seen = 1; f = 1; next }
    /^[^[:space:]#]/ && !/^-([[:space:]]|$)/ && /:([[:space:]]|$)/ { f = 0 }
    f != rest'
}

top_scalar() {                 # $1=key -> value at column 0
  local line; line="$(printf '%s\n' "$YAML" | grep -E "^$1:" | head -1)"
  [[ -z "$line" ]] && return 1
  unquote "$(trim "$(strip_comment "${line#*:}")")"
}
binding() {                    # $1=key -> value under bindings:
  local line; line="$(block bindings | grep -E "^[[:space:]]+$1:" | head -1)"
  [[ -z "$line" ]] && return 1
  unquote "$(trim "$(strip_comment "${line#*:}")")"
}

is_date() { [[ "$1" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; }
# A slot: a value the template publishes in square brackets, for a decision the
# holding has not recorded. No identifier, layout, prefix or path begins so.
is_slot() { [[ "$1" == \[* ]]; }

# ---------------------------------------------------------------------------
# The subject of the structural pass: the files git tracks under the root.
# Tracked, source-ish files only — never build output or vendor trees.
# Names are taken NUL-terminated: in its default form git prints a name holding
# a character outside ASCII quoted and escaped, and through 1.13.1 a file so
# named was looked for under the quoted form, not found, and skipped.
# It is settled here, before any layer runs. A pass that read nothing has
# found nothing, and a run that ends on the word clean would say otherwise.
# ---------------------------------------------------------------------------
FILES=(); tracked=0; passed_over=0
SKIP_RE='(^|/)(bin|obj|node_modules|dist|\.git|artifacts)/'
while IFS= read -r -d '' f; do
  [[ -n "$f" ]] || continue
  tracked=$((tracked+1))
  if [[ "$f" =~ $SKIP_RE ]]; then passed_over=$((passed_over+1)); continue; fi
  FILES+=("$f")
done < <(git -C "$ROOT" ls-files -z 2>/dev/null)
if (( tracked == 0 )); then
  if [[ "$(git -C "$ROOT" rev-parse --is-inside-work-tree 2>/dev/null)" == "true" ]]; then
    echo "fse-doctor: git tracks no file under $ROOT" >&2
  else
    echo "fse-doctor: $ROOT is not inside a git repository" >&2
  fi
  echo "            the structural pass reads the files git tracks, and would have read none — refusing to report clean" >&2
  exit 2
fi
if (( ${#FILES[@]} == 0 )); then
  echo "fse-doctor: every one of the $tracked file(s) git tracks under $ROOT is under a build or vendor path" >&2
  echo "            the structural pass does not read those, and would have read none — refusing to report clean" >&2
  exit 2
fi

# ---------------------------------------------------------------------------
# LAYER 1 — schema
# ---------------------------------------------------------------------------
schema="$(top_scalar conformance_schema || true)"
if [[ -z "$schema" ]]; then
  fail "schema | conformance_schema is missing — cannot parse safely"
elif ! [[ "$schema" =~ ^[0-9]+$ ]]; then
  fail "schema | conformance_schema must be an integer (got '$schema')"
elif [[ "$schema" -ne $SUPPORTED_SCHEMA ]]; then
  fail "schema | conformance_schema $schema unsupported — this fse-doctor speaks $SUPPORTED_SCHEMA"
fi

# A field written twice. Of the two, one is read — the first, at the margin of
# the block and among the bindings — and the other is a statement that nothing
# was held to. A file with several authors comes to hold one when two changes
# to it are merged. Through 1.15.0 nothing was said.
while IFS= read -r dup; do
  [[ -n "$dup" ]] && fail "schema | the block states $dup twice — the first is read and the second is not: keep the one that is true"
done < <(printf '%s\n' "$YAML" | sed -n 's/^\([A-Za-z_][A-Za-z0-9_-]*\):.*$/\1/p' | sort | uniq -d)
while IFS= read -r dup; do
  [[ -n "$dup" ]] && fail "schema | the bindings state $dup twice — the first is read and the second is not: keep the one that is true"
done < <(block bindings | sed -n 's/^[[:space:]]\{1,\}\([A-Za-z_][A-Za-z0-9_-]*\):.*$/\1/p' | sort | uniq -d)

# A value opened and not closed on its line, anywhere but in the ledger, which
# says it for itself. Said once, for the first: what stands beneath such a
# line cannot be placed. What is deeper than a line that states a value is
# that value's text, and is passed over.
out_text=-1
while IFS= read -r line; do
  [[ "$line" != *[![:space:]]* ]] && continue
  out_indent="${line%%[![:space:]]*}"; out_col=${#out_indent}
  out_body="${line#"$out_indent"}"
  [[ "$out_body" == \#* ]] && continue
  (( out_text >= 0 && out_col > out_text )) && continue
  value_of "$out_body" "$out_col"
  out_text=-1; (( V_HAS )) && out_text=$V_COL
  if (( V_OPEN )); then
    fail "schema | a value opens a quotation mark, a bracket or a brace and does not close it on its line — a value is read on one line: write it on one line, or as a folded block: $(trim "$line")"
    break
  fi
done < <(block deviations 1)

holding="$(top_scalar holding || true)"
if [[ -z "$holding" ]]; then fail "schema | holding is missing"
elif is_slot "$holding"; then
  fail "schema | holding is still the template's slot ($holding) — write this holding's own identifier"
elif [[ "$holding" == "$TEMPLATE_HOLDING" ]]; then
  fail "schema | holding is $TEMPLATE_HOLDING, the example the template shipped through 1.15.0 — write this holding's own identifier"
fi

pin="$(top_scalar fse_core_pin || true)"; pin_ok=0
if [[ -z "$pin" ]]; then fail "schema | fse_core_pin is missing"
elif ! [[ "$pin" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  fail "schema | fse_core_pin must be an exact tag like $FIRST_TAG (got '$pin')"
else
  IFS=. read -r pin_major pin_minor _ <<< "${pin#v}"
  if (( 10#$pin_major < FIRST_MAJOR || ( 10#$pin_major == FIRST_MAJOR && 10#$pin_minor < FIRST_MINOR ) )); then
    fail "schema | fse_core_pin is $pin, a release that holds no doctor — the first that does is $FIRST_TAG, and a project carries the guards of the release it pins. v1.0.0 was the template's default through 1.13.0: write the release this project follows"
  else
    pin_ok=1
  fi
fi

for k in last_rebase last_doctor; do
  v="$(top_scalar "$k" || true)"
  if [[ -z "$v" ]]; then fail "schema | $k is missing"
  elif ! is_date "$v"; then fail "schema | $k must be UTC YYYY-MM-DD (got '$v')"
  elif [[ "$v" < "$FIRST_DAY" ]]; then
    fail "schema | $k is $v, earlier than $FIRST_DAY, the day the first release to carry this file and a doctor was cut. 2026-01-01 was the template's default through 1.13.0: write the day it happened"
  fi
done

sql_layout="$(binding sql_layout || true)"
case "$sql_layout" in
  A|B) ;;
  "")  fail "schema | bindings.sql_layout is missing" ;;
  \[*) fail "schema | bindings.sql_layout is still the template's slot ($sql_layout) — write A or B" ;;
  *)   fail "schema | bindings.sql_layout must be A or B (got '$sql_layout')" ;;
esac

css_prefix="$(binding css_prefix || true)"
if [[ -z "$css_prefix" ]]; then fail "schema | bindings.css_prefix is missing"
elif is_slot "$css_prefix"; then
  fail "schema | bindings.css_prefix is still the template's slot ($css_prefix) — write this project's token prefix, like --ex-"
elif ! [[ "$css_prefix" =~ ^--[A-Za-z0-9]+-$ ]]; then
  warn "schema | bindings.css_prefix '$css_prefix' is unconventional (expected like --ex-)"
fi

cross_module="$(binding cross_module || true)"
case "$cross_module" in
  raw-sql|contracts|both) ;;
  "") fail "schema | bindings.cross_module is missing" ;;
  \[*) fail "schema | bindings.cross_module is still the template's slot ($cross_module) — write raw-sql, contracts or both" ;;
  *)  fail "schema | bindings.cross_module must be raw-sql|contracts|both (got '$cross_module')" ;;
esac

seed_home="$(binding reference_seed_home || true)"
if [[ -z "$seed_home" ]]; then fail "schema | bindings.reference_seed_home is missing"
elif is_slot "$seed_home"; then
  fail "schema | bindings.reference_seed_home is still the template's slot ($seed_home) — write the directory this project keeps its standing seeds in"
fi

tier2_raw="$(binding tier2_present || true)"
tier2_raw="${tier2_raw#[}"; tier2_raw="${tier2_raw%]}"

# --- deviations -------------------------------------------------------------
# The ledger is read a line at a time, one entry to a block. An entry opens at
# a list mark, whatever key follows the mark, and its fields are the lines
# written at the column of its first field. Through 1.15.0 an entry opened only
# at a line beginning "- id:", and every field line went to whichever entry was
# open: an entry written with another key first was never opened, its fields
# went to the entry before it, and a scope written for one rule was applied to
# another, with nothing said. An entry with no entry before it was dropped.
dev_ids=(); dev_rules=(); dev_scopes=()
dev_inline="$(top_scalar deviations || true)"
dev_block="$(block deviations)"
# What the line says is held against the ways of writing none, with its
# whitespace gone. tr takes it out: a substitution through a string costs
# minutes under bash 3.2 on a long one, and this line is a project's to write.
case "$(printf '%s' "$dev_inline" | tr -d '[:space:]')" in
  "") ;;
  "[]"|"~"|null|Null|NULL)         # none recorded: an empty list, or a way YAML writes no value
    # A line that says there is none, over a ledger. They are the brackets the
    # template publishes, left where a first entry was written beneath them.
    # The entries are still read, so that this is the one thing to repair.
    if grep -q '^[[:space:]]*[^[:space:]#]' <<<"$dev_block"; then
      fail "ledger | deviations says $dev_inline on its own line, which records none, and something is written beneath it — take $dev_inline off the line: a ledger is the entries beneath a line that says deviations: and nothing more"
    fi ;;
  *) fail "ledger | deviations is given on its own line as '$dev_inline', which is not read — write deviations: [] for none, or one entry to a block beneath it, each beginning with a list mark: - id: DEV-001" ;;
esac
cur_open=0; cur_col=-1; cur_seen=" "; dev_mark_col=-1; dev_stray=0; dev_odd=0; dev_text=-1
cur_id=""; cur_rule=""; cur_status=""; cur_remed=""; cur_scope=""; cur_date=""; cur_sum=""; cur_reason=""
reset_dev() {
  cur_open=0; cur_col=-1; cur_seen=" "; dev_text=-1
  cur_id=""; cur_rule=""; cur_status=""; cur_remed=""; cur_scope=""; cur_date=""; cur_sum=""; cur_reason=""
}
flush_dev() {
  (( cur_open )) || return 0
  if [[ -z "$cur_id" ]]; then
    fail "ledger | an entry of the ledger states no id${cur_rule:+ (its rule is $cur_rule)} — every entry carries one, like DEV-001, and an entry without one is not read"
    reset_dev; return 0
  fi
  local tag="deviation $cur_id"
  [[ "$cur_id" =~ ^DEV-[0-9]{3,}$ ]] || fail "ledger | $tag | id must look like DEV-001"
  for i in "${dev_ids[@]:-}"; do [[ "$i" == "$cur_id" ]] && fail "ledger | $tag | duplicate id"; done
  [[ -z "$cur_rule"   ]] && fail "ledger | $tag | rule is missing"
  [[ -z "$cur_sum"    ]] && fail "ledger | $tag | summary is missing"
  [[ -z "$cur_reason" ]] && fail "ledger | $tag | reason is missing"
  [[ "$cur_sum" == "$TEMPLATE_DEV_SUMMARY" ]] && fail "ledger | $tag | summary is the template's example text — record the departure this entry stands for, or take the entry out"
  [[ "$cur_reason" == "$TEMPLATE_DEV_REASON" ]] && fail "ledger | $tag | reason is the template's example text — record the departure this entry stands for, or take the entry out"
  case "$cur_status" in
    accepted)
      [[ -n "$cur_remed" ]] && warn "ledger | $tag | remediate_by is set but status is 'accepted' — it has no meaning" ;;
    remediation-planned)
      if [[ -z "$cur_remed" ]]; then fail "ledger | $tag | status is 'remediation-planned' but remediate_by is empty"
      elif ! is_date "$cur_remed"; then fail "ledger | $tag | remediate_by must be UTC YYYY-MM-DD (got '$cur_remed')"; fi ;;
    "") fail "ledger | $tag | status is missing" ;;
    *)  fail "ledger | $tag | status must be accepted|remediation-planned (got '$cur_status')" ;;
  esac
  if [[ -z "$cur_date" ]]; then fail "ledger | $tag | date is missing"
  elif ! is_date "$cur_date"; then fail "ledger | $tag | date must be UTC YYYY-MM-DD (got '$cur_date')"; fi
  [[ -z "$cur_scope" ]] && note "ledger | $tag | no scope glob — advisory only, findings are still reported"
  dev_ids+=("$cur_id"); dev_rules+=("$cur_rule"); dev_scopes+=("$cur_scope")
  reset_dev
}
while IFS= read -r line; do
  line="${line%$'\r'}"
  [[ "$line" != *[![:space:]]* ]] && continue
  dev_indent="${line%%[![:space:]]*}"; dev_col=${#dev_indent}
  dev_body="${line#"$dev_indent"}"
  [[ "$dev_body" == \#* ]] && continue
  # Inside an entry, what stands deeper than the key or the mark a stated
  # value belongs to is the text of that value: the rest of a folded or a
  # literal block, or of a plain value written over lines. It is passed over,
  # and it is held to nothing: a tab in the text of a reason is part of what
  # the reason says. An entry written as text straight after its list mark
  # has no fields: every line beneath the mark is its text.
  (( cur_open && dev_text >= 0 && dev_col > dev_text )) && continue
  dev_mark=0; dev_lead=""; dev_inner=0; dev_tabbed=0
  if [[ "$dev_body" == "-" || "$dev_body" == -[[:space:]]* ]]; then
    dev_mark=1; dev_rest="${dev_body#-}"; dev_lead="${dev_rest%%[![:space:]]*}"
  fi
  [[ "$dev_indent$dev_lead" == *[!\ ]* ]] && dev_tabbed=1
  # A line is placed by the column it stands at, and a character is counted as
  # one column. A tab is shown as several: a line indented with tabs can stand,
  # to this reader, at the column of an entry's fields, and to the eye inside
  # one of them. Such a line cannot be placed. It ends the entry it stands in.
  if (( dev_tabbed )); then
    if (( ! dev_odd )); then
      dev_odd=1
      fail "ledger | a line of the ledger is indented with a tab, or with another character that is not a space, and cannot be placed — the ledger is read by the column a line stands at: indent it with spaces: $(trim "$line")"
    fi
    flush_dev; continue
  fi
  if (( dev_mark )); then
    (( dev_mark_col < 0 )) && dev_mark_col=$dev_col
    # A list mark deeper than the ledger's own is a list inside an entry.
    if (( dev_col > dev_mark_col )); then dev_inner=1; else flush_dev; cur_open=1; fi
  fi
  # A value is read on one line. One that opens a quotation mark, a bracket or
  # a brace and does not close it there runs on, to a YAML parser, over the
  # lines beneath, and this reader cannot tell which of them are its text: a
  # list mark among them can stand inside the value. The entry it stands in is
  # not read, and nothing beneath it in the ledger is. The entries above it
  # stand as they were read.
  value_of "$dev_body" "$dev_col"
  if (( V_OPEN )); then
    fail "ledger | ${cur_id:+deviation $cur_id | }a value opens a quotation mark, a bracket or a brace and does not close it on its line — the entry is not read, and nothing beneath the line is: write the value on one line, or as a folded block: $(trim "$line")"
    reset_dev; break
  fi
  if (( dev_inner )); then
    # A list inside an entry is not read. Standing first beneath the entry's
    # mark it is the entry's first line of content, and the column of the
    # fields is its column: what stands deeper is inside the list. As first
    # built in this release the line beneath it set that column, and an entry
    # written as a list was read as one with fields.
    if (( cur_open )); then
      (( cur_col < 0 )) && cur_col=$dev_col
      dev_text=-1; (( V_HAS )) && dev_text=$V_COL
    fi
    continue
  fi
  if (( dev_mark )); then
    # A mark with nothing after it but a comment, a tag or an anchor is a mark
    # alone: the column of the fields is that of the first line of content.
    (( V_BARE )) && continue
    dev_body="${dev_rest#"$dev_lead"}"
    dev_col=$(( dev_col + 1 + ${#dev_lead} ))
  fi
  # The fields of an entry stand at one column, which is where its first line
  # of content stands. What is deeper is inside one of them, and is not read.
  # What stands short of them is no part of a field and opens no entry. It is
  # a finding, and it ends the entry: nothing beneath it is read into this
  # entry, or into any other, until a list mark opens the next.
  if (( cur_open )); then
    (( cur_col < 0 )) && cur_col=$dev_col
    if (( dev_col < cur_col )); then
      fail "ledger | ${cur_id:+deviation $cur_id | }a line stands short of the column this entry's fields are written at, and ends the entry — the fields of an entry stand at one column: $(trim "$dev_body")"
      flush_dev; continue
    fi
    dev_text=-1; (( V_HAS )) && dev_text=$V_COL
    (( dev_col > cur_col )) && continue
  fi
  [[ "$dev_body" == *:* ]] || continue
  dev_key="${dev_body%%:*}"
  case "$dev_key" in
    id|rule|summary|reason|status|remediate_by|scope|date) ;;
    *) continue ;;                 # a field this reader does not know
  esac
  if (( ! cur_open )); then
    if (( ! dev_stray )); then
      dev_stray=1
      fail "ledger | $dev_key is written in the ledger with no entry open, and is not read — an entry begins with a list mark: - id: DEV-001"
    fi
    continue
  fi
  # A field written twice in one entry: the first is kept, and it is a finding.
  # Through 1.15.0 the last was read, so a second scope line widened the first.
  if [[ "$cur_seen" == *" $dev_key "* ]]; then
    fail "ledger | ${cur_id:+deviation $cur_id | }$dev_key is written twice in one entry — the first is read and the second is not: keep the one that is true"
    continue
  fi
  cur_seen="$cur_seen$dev_key "
  local_val="$(unquote "$(trim "$(strip_comment "${dev_body#*:}")")")"
  case "$dev_key" in
    id)           cur_id="$local_val" ;;
    rule)         cur_rule="$local_val" ;;
    summary)      cur_sum="$local_val" ;;
    reason)       cur_reason="$local_val" ;;
    status)       cur_status="$local_val" ;;
    remediate_by) cur_remed="$local_val" ;;
    scope)        cur_scope="$local_val" ;;
    date)         cur_date="$local_val" ;;
  esac
done <<< "$dev_block"
flush_dev

# ---------------------------------------------------------------------------
# LAYER 2 — pin drift
# ---------------------------------------------------------------------------
latest_tag=""
if [[ $NO_NET -eq 0 && -n "$pin" ]]; then
  latest_tag="$(git ls-remote --tags --refs "$CORE_REPO" 2>/dev/null \
    | sed -E 's#.*refs/tags/##' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' \
    | sed 's/^v//' | sort -t. -k1,1n -k2,2n -k3,3n | sed 's/^/v/' | tail -1)"
  if [[ -z "$latest_tag" ]]; then
    warn "pin | could not reach fse-core to check drift (offline?) — use --no-net to silence"
  else
    if ! git ls-remote --tags --refs "$CORE_REPO" 2>/dev/null | grep -qE "refs/tags/${pin}$"; then
      fail "pin | fse_core_pin $pin does not exist in fse-core"
    fi
    if [[ "$pin" != "$latest_tag" ]]; then
      behind="$(git ls-remote --tags --refs "$CORE_REPO" 2>/dev/null \
        | sed -E 's#.*refs/tags/##' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' \
        | sed 's/^v//' | sort -t. -k1,1n -k2,2n -k3,3n | sed 's/^/v/' | awk -v p="$pin" 'BEGIN{s=0} {if(s)c++} $0==p{s=1} END{print c+0}')"
      warn "pin | pinned at $pin; latest fse-core is $latest_tag ($behind release(s) behind) — rebase ritual due"
    fi
  fi
fi

# ---------------------------------------------------------------------------
# LAYER 3 — structural pass
# ---------------------------------------------------------------------------
glob_to_regex() {              # translate a scope glob into an ERE
  # Done char-by-char in pure bash: passing globs through sed needs escaping of
  # both glob and sed metacharacters, and {} inside a bracket expression breaks
  # sed's interval parser. Direct translation is shorter and total.
  local g="$1" out="" c i=0
  while (( i < ${#g} )); do
    c="${g:i:1}"
    case "$c" in
      '*')
        if [[ "${g:i:3}" == '**/' ]]; then out+='(.*/)?'; i=$((i+3)); continue
        elif [[ "${g:i:2}" == '**' ]]; then out+='.*';    i=$((i+2)); continue
        else out+='[^/]*'; fi ;;
      '?') out+='[^/]' ;;
      '.'|'['|']'|'('|')'|'{'|'}'|'+'|'^'|'$'|'|'|'\') out+="\\$c" ;;
      *) out+="$c" ;;
    esac
    i=$((i+1))
  done
  printf '^%s$' "$out"
}
is_suppressed() {              # $1=path $2=uso -> 0 if a matching deviation covers it
  local path="$1" uso="$2" i re
  ((${#dev_ids[@]})) || return 1
  for i in "${!dev_ids[@]}"; do
    [[ -z "${dev_scopes[$i]}" ]] && continue
    [[ "${dev_rules[$i]}" != "$uso" ]] && continue
    re="$(glob_to_regex "${dev_scopes[$i]}")"
    if printf '%s' "$path" | grep -qE "$re"; then return 0; fi
  done
  return 1
}
record() {                     # $1=uso $2=path:line $3=desc
  local p="${2%%:*}"
  if is_suppressed "$p" "$1"; then suppressed=$((suppressed+1)); return 0; fi
  fail "$1 | $2 | $3"
}

# -- claims: tier2_present files must exist
if [[ "$tier2_raw" == *[![:space:]]* ]]; then
  IFS=',' read -ra t2 <<< "$tier2_raw"
  for f in "${t2[@]}"; do
    f="$(unquote "$(trim "$f")")"; [[ -z "$f" ]] && continue
    [[ -f "$ROOT/$f" ]] || fail "claim | bindings.tier2_present lists $f but it does not exist"
  done
fi

# -- claims: where FSE_STATE.md states an FSE version, it states the pinned one.
# The field is the state template's own: the first line that, past its list
# mark and emphasis, begins "FSE Version:". A field holding no number in the
# form X.Y.Z — the template's slot, or words pointing at this file — states
# nothing, and nothing is held. One field is read, and no other line.
STATE="$ROOT/FSE_STATE.md"
if (( pin_ok )) && [[ -f "$STATE" ]]; then
  if [[ ! -r "$STATE" ]]; then
    fail "claim | FSE_STATE.md is there and cannot be read, so its version was not held against the pin"
  else
    FIELD_RE='^[Ff][Ss][Ee][[:space:]]+[Vv][Ee][Rr][Ss][Ii][Oo][Nn][[:space:]*]*:'
    NOT_SPACE_RE='[^ ]'
    while IFS= read -r l || [[ -n "$l" ]]; do
      l="${l%$'\r'}"
      while [[ "$l" == [-\*\#\>\ ]* || "$l" == $'\t'* ]]; do l="${l:1}"; done
      [[ "$l" =~ $FIELD_RE ]] || continue
      stated="$(printf '%s\n' "${l#*:}" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | tr '\n' ' ')"
      if [[ "$stated" =~ $NOT_SPACE_RE ]]; then
        case " $stated" in
          *" ${pin#v} "*) ;;
          *) fail "claim | FSE_STATE.md states FSE version ${stated%% *} and fse_core_pin is $pin — one fact, written twice: correct the one that is stale. 1.0.0 was the state template's default through 1.13.0" ;;
        esac
      fi
      break
    done < <(tr -d '\000' < "$STATE")
  fi
fi

# -- binding: reference_seed_home
if [[ -n "$seed_home" ]] && ! is_slot "$seed_home" && [[ ! -d "$ROOT/${seed_home%/}" ]]; then
  warn "binding | reference_seed_home '$seed_home' does not exist (no standing seeds yet?)"
fi

# File content is read as bytes, in the two passes below. The C locale is set at
# the top, so a byte outside the locale's encoding does not have grep answer
# with a notice in place of the line. And the NUL bytes are taken out first, so
# a marker in a file that holds one is reported at its line, and a source file
# saved as UTF-16 is read: with the NUL bytes out it is the bytes of its text.

# -- USO-01: no stubs / TODOs / placeholders
for f in "${FILES[@]:-}"; do
  [[ -f "$ROOT/$f" ]] || continue
  case "$f" in *.md|*.txt|*fse-doctor*|*secret-scan*) continue ;; esac
  while IFS=: read -r ln _; do
    [[ -z "$ln" ]] && continue
    record "USO-01" "$f:$ln" "stub/TODO marker"
  done < <(tr -d '\000' < "$ROOT/$f" 2>/dev/null | grep -anwE '(TODO|FIXME|NotImplementedException)' | cut -d: -f1 | sed 's/$/:/')
done

# -- USO-08: token-first — hard-coded visual literals outside the token file
# The prefix is text, and is matched as text. Through 1.15.0 it was written
# into the pattern as it stood, so a prefix holding a character the pattern
# language reads matched more than itself, and one that matched every line
# exempted every stylesheet under nothing louder than a warning.
css_prefix_re="$(printf '%s' "$css_prefix" | sed 's/[][\.*^$()+?{}|]/\\&/g')"
for f in "${FILES[@]:-}"; do
  case "$f" in *.css|*.scss|*.cshtml|*.razor) ;; *) continue ;; esac
  [[ -f "$ROOT/$f" ]] || continue
  # the file that DEFINES the tokens is exempt
  if tr -d '\000' < "$ROOT/$f" 2>/dev/null | grep -aqE "^[[:space:]]*${css_prefix_re}[A-Za-z0-9-]+[[:space:]]*:"; then continue; fi
  while IFS= read -r hit; do
    [[ -z "$hit" ]] && continue
    record "USO-08" "$f:${hit%%:*}" "hard-coded visual literal (use a ${css_prefix}* token)"
  done < <(tr -d '\000' < "$ROOT/$f" 2>/dev/null | grep -anE "$LITERAL_RE" | cut -d: -f1 | sed 's/$/:/')
done

# -- USO-13: query artifact discipline — the declared sql_layout is authoritative
sql_files=(); for f in "${FILES[@]:-}"; do case "$f" in db/*.sql|db/*/*.sql|db/*/*/*.sql) sql_files+=("$f") ;; esac; done
if [[ "$sql_layout" == "A" ]]; then
  for f in "${sql_files[@]:-}"; do
    [[ -z "$f" ]] && continue
    if [[ "$f" == db/migrations/* ]]; then
      record "USO-13" "$f:1" "layout A declared but a flat db/migrations/ ledger is present (mixed layouts)"
    elif ! [[ "$f" =~ $LAYOUT_A_RE ]]; then
      record "USO-13" "$f:1" "layout A requires db/{Module}/{NNN}_{verb}_{object}.sql with verb in ${VERBS//|/,}"
    fi
  done
elif [[ "$sql_layout" == "B" ]]; then
  for f in "${sql_files[@]:-}"; do
    [[ -z "$f" ]] && continue
    if [[ "$f" != db/migrations/* && "$f" != db/_meta/* ]]; then
      record "USO-13" "$f:1" "layout B declared: applied scripts live in db/migrations/ (or db/_meta/)"
    elif [[ "$f" == db/migrations/* ]] && ! [[ "$f" =~ ^db/migrations/[0-9]{3}_[a-z0-9_]+\.sql$ ]]; then
      record "USO-13" "$f:1" "layout B requires db/migrations/{NNN}_{topic}.sql"
    fi
  done
fi

# ---------------------------------------------------------------------------
# Report
# ---------------------------------------------------------------------------
say "fse-doctor — ${holding:-<unknown holding>} @ ${pin:-<no pin>}"
for x in "${note_hits[@]:-}";  do [[ -n "$x" ]] && printf 'note:  %s\n' "$x"; done
for x in "${warn_hits[@]:-}";  do [[ -n "$x" ]] && printf 'WARN:  %s\n' "$x"; done
for x in "${fail_hits[@]:-}";  do [[ -n "$x" ]] && printf 'FAIL:  %s\n' "$x"; done
[[ $suppressed -gt 0 ]] && say "       ($suppressed finding(s) suppressed by deviation scope globs)"
if ((${#fail_hits[@]})); then
  printf '\nfse-doctor: %d finding(s). Fix them, or record an accepted deviation with a scope glob in FSE_CONFORMANCE.md.\n' "${#fail_hits[@]}" >&2
  exit 1
fi
say "fse-doctor: clean — ${#FILES[@]} tracked file(s) in the structural pass, $passed_over under build or vendor paths left out${latest_tag:+ (fse-core latest: $latest_tag)}"
exit 0
