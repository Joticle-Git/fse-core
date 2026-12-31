#!/usr/bin/env bash
# ============================================================================
# check-gates — the gate roster, checked against the repository   (USO 20)
# ----------------------------------------------------------------------------
# Universal Standing Order 20 requires one declared list of the checks a project
# relies on, run through one entry point, in the session and at an enforcement
# point outside the session's reach. This guard is the mechanical half of that:
# it fails when a guard exists that the list does not account for.
#
# It was written against a specific failure. A session ran this repository's
# gates from the previous session's notes, eleven of them, and the twelfth —
# the secret scan — was not among them. Nothing noticed, because there was no
# list for a guard to be missing from.
#
# The roster is the fenced `gates` block in the project layer of FSE.md, one
# directive to a line:
#
#   entry        <script>                 the entry point that runs the list
#   enforced-by  <file>                   the file that defines the independent run
#   enforced-by  none: <reason>           ...or the statement that there is none
#   gate <where> <script> [arguments]     where = all | session | ci
#   off          <script> <reason>        a script under tooling/ deliberately not run
#
# A gate is a script in the repository. It is run as words, never through a
# shell, so a line cannot carry `|| true`; a command that is not a script gets
# a script of its own.
#
# Fails when:
#   - there is no roster, more than one, or one that does not close
#   - a line is not one of the directives above, or names a path that is absent,
#     untracked, a link, absolute, or holding a `.`/`..` segment
#   - an argument holds a character a shell would act on, or names a path
#     outside the root
#   - a script git tracks under tooling/ is on no line: not the entry, not a
#     gate, not switched off with a reason
#   - a script is both run and switched off, or a gate line appears twice
#   - a line still holds a bracketed template slot — a decision nobody has made
#   - either side — session, ci — has no gate at all
#   - no enforcement point is named and its absence is not stated
#   - the enforcement definition does not call the entry point as a plain call
#     on a line of its own, or sets a key that discards a failure
#
# `enforced-by none:` passes, and says so loudly on every run: the declaration
# is not compliance. What is forbidden is the absence nobody stated.
#
# Blind spot (USO 14 clause 4). This guard reads names and text:
#   - [B1] a check that is not a script under tooling/. The roster is held
#     against the files git tracks there that are named like a script or start
#     with `#!`. A check kept anywhere else is not required to be listed.
#   - [B2] what a gate's arguments do. They are checked for shape and for
#     reaching outside the root, not for meaning: `--help`, or a root pointed
#     at an empty directory inside the repository, runs a guard on nothing.
#   - [B3] the enforcement definition is matched as text. A file that calls the
#     entry point satisfies this guard whether or not a build server ever runs
#     it: a job conditioned away, a trigger that never fires, a path no
#     platform reads.
#   - [B4 unprovable: whether the platform requires the run before a merge is a
#     platform setting; no file in the repository holds it, so no fixture can
#     plant its absence]
#   - [B5] a change that removes a guard and its roster line together. The
#     roster is read from the tree being checked, so the change is held
#     against the list it leaves behind. tooling/control-ratchet holds the
#     roster of the last release against the change, and finds it there.
#   - [B6] an `off` reason is free text of a minimum length. A guard switched
#     off with any sentence passes.
#   - [B7] what a rostered script does when it runs. This guard establishes
#     that a script is on the list, not that it checks anything: a gate
#     replaced by `exit 0` is still listed. The proofs exist for that question,
#     and tooling/control-ratchet runs the last release's against the change.
#   - [B8 unprovable: skipping a hook is an act at the moment of a push and
#     leaves nothing in the repository or the clone for a fixture to hold] a
#     hook that is mounted and skipped. install-hooks.sh --check reads the hook
#     file; `git push --no-verify` runs no hook at all.
#
# With --template FILE the roster is read from FILE instead: the roster a
# project publishes for others to start from. It is held against the scripts
# this repository ships in the same way, so a guard added here and left out of
# the published roster fails here. A slot is allowed there in two places — the
# enforced-by line and a gate's arguments — because those are the adopter's to
# decide; the enforcement definition is theirs too and is not read. With
# --definition FILE as well, FILE is the enforcement definition published
# beside that roster, and it must be the same bytes as the one this project's
# own roster names: the copy adopters start from is the one that runs here.
#
# Usage:  check-gates.sh [--root DIR] [--emit | --template FILE [--definition FILE]]
#         --emit              after a clean check, print the roster as
#                             tab-separated records for run-gates.sh, nothing else
#         --template FILE     check the roster FILE publishes, not this project's
#         --definition FILE   the published copy of the enforcement definition
# Exit:   0 the roster accounts for every script | 1 finding(s) | 2 cannot run
# ============================================================================
set -u
export LC_ALL=C

ROOT=""; EMIT=0; TEMPLATE=""; PUBDEF=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --root) ROOT="${2:-}"; shift 2 ;;
    --emit) EMIT=1; shift ;;
    --template) TEMPLATE="${2:-}"; [[ -n "$TEMPLATE" ]] || { echo "check-gates: --template needs a file" >&2; exit 2; }; shift 2 ;;
    --definition) PUBDEF="${2:-}"; [[ -n "$PUBDEF" ]] || { echo "check-gates: --definition needs a file" >&2; exit 2; }; shift 2 ;;
    -h|--help) awk 'NR <= 2 { next } /^# =+$/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    *) echo "check-gates: unknown arg: $1" >&2; exit 2 ;;
  esac
done
if [[ -z "$ROOT" ]]; then
  ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "check-gates: not inside a git repository" >&2; exit 2; }
fi
[[ -d "$ROOT" ]] || { echo "check-gates: root is not a directory: $ROOT" >&2; exit 2; }
( cd "$ROOT" && git rev-parse --git-dir >/dev/null 2>&1 ) || {
  echo "check-gates: $ROOT is not a git repository — nothing to enumerate" >&2; exit 2; }
TMODE=0; WHAT="roster"; DOC="FSE.md"
if [[ -n "$TEMPLATE" ]]; then
  (( EMIT )) && { echo "check-gates: --emit and --template do not go together — a published roster is not run" >&2; exit 2; }
  case "/$TEMPLATE/" in /*/../*|//*) echo "check-gates: --template takes a path inside the repository, not '$TEMPLATE'" >&2; exit 2 ;; esac
  TMODE=1; WHAT="published roster"; DOC="$TEMPLATE"
fi
[[ -z "$PUBDEF" || $TMODE -eq 1 ]] || { echo "check-gates: --definition goes with --template" >&2; exit 2; }
FSE="$ROOT/$DOC"
[[ -f "$FSE" && -r "$FSE" ]] || { echo "check-gates: cannot read $FSE" >&2; exit 2; }

MIN_REASON=15
PATH_RE='^[A-Za-z0-9._/-]+$'
ARG_RE='^[A-Za-z0-9._/=:@%+,-]+$'
OUT_SEG_RE='(^|[=:,/])\.\.(/|$)'            # a .. segment anywhere in an argument
OUT_ABS_RE='(^|[=:,])(/|~|[A-Za-z]:/)'      # an absolute or home-relative path as its value

trim() { local v="$1"; v="${v#"${v%%[![:space:]]*}"}"; printf '%s' "${v%"${v##*[![:space:]]}"}"; }

findings=()
finding() { findings+=("$1"); }

# ---------------------------------------------------------------------------
# The roster: the `gates` fence below the methodology block's end marker, or
# anywhere in the file where there is no marker. A fence quoted inside the
# methodology text is documentation, not this project's roster.
# ---------------------------------------------------------------------------
roster_of() {                  # $1 = file; prints L/N/U records
  local has_end
  has_end="$(grep -c '^<!-- FSE END' "$1" 2>/dev/null)" || has_end=0
  awk -v has_end="$has_end" '
  BEGIN { armed = (has_end + 0 == 0) }
  /^<!-- FSE END/ { armed = 1; next }
  !armed { next }
  { line = $0; sub(/\r$/, "", line) }
  !inb && line ~ /^```gates[ \t]*$/ { inb = 1; n++; next }
  inb && line ~ /^```/ { inb = 0; next }
  inb && n == 1 { print "L\t" line }
  END { print "N\t" n + 0; if (inb) print "U\t" }
' "$1"
}
ROSTER="$(roster_of "$FSE")"

blocks=0; unterminated=0
entry=""; n_entry=0
enforce=""; enforce_none=""; n_enforce=0
G_WHERE=(); G_PATH=(); G_ARGS=(); n_gate=0
O_PATH=(); O_WHY=(); n_off=0
S_PATH=(); slots=0; enforce_slot=0          # scripts named on a line that was refused; template slots

# Why a path cannot be used, or nothing.
path_problem() {               # $1 = path as written
  local p="$1"
  [[ "$p" =~ $PATH_RE ]] || { printf 'holds a character outside A-Z a-z 0-9 . _ / -'; return; }
  case "$p" in /*|-*) printf 'is not a path relative to the root'; return ;; esac
  case "/$p/" in */../*|*/./*|*//*) printf 'holds an empty, . or .. segment'; return ;; esac
  [[ -L "$ROOT/$p" ]] && { printf 'is a symbolic link'; return; }
  [[ -f "$ROOT/$p" ]] || { printf 'does not exist'; return; }
  ( cd "$ROOT" && git ls-files --error-unmatch -- "$p" >/dev/null 2>&1 ) || { printf 'is not tracked by git'; return; }
}

while IFS= read -r rec; do
  kind="${rec%%$'\t'*}"; raw="${rec#*$'\t'}"
  case "$kind" in
    N) blocks="$raw"; continue ;;
    U) unterminated=1; continue ;;
    L) ;;
    *) continue ;;
  esac
  line="$(trim "$raw")"
  [[ -z "$line" || "$line" == \#* ]] && continue
  set -f; words=($line); set +f                 # split on blanks; never glob
  if [[ "$line" == *"["* || "$line" == *"]"* ]]; then
    # A bracketed slot. In a project's own roster it is a decision nobody has
    # made. In a published roster it is allowed where the adopter decides.
    slot_ok=0
    case "${words[0]}" in
      enforced-by)
        n_enforce=$((n_enforce+1))
        (( TMODE )) && { slot_ok=1; enforce_slot=1; }
        ;;
      gate)
        where="${words[1]:-}"; path="${words[2]:-}"
        case "$where" in all|session|ci) ;; *) where="" ;; esac
        if [[ -n "$where" && -n "$path" && "$path" != *"["* && "$path" != *"]"* && -z "$(path_problem "$path")" ]]; then
          if (( TMODE )); then
            slot_ok=1
            G_WHERE+=("$where"); G_PATH+=("$path"); G_ARGS+=("(slot ${n_gate})"); n_gate=$((n_gate+1))
          else
            S_PATH+=("$path")
          fi
        fi
        ;;
    esac
    if (( slot_ok )); then
      slots=$((slots+1))
    elif (( TMODE )); then
      finding "$WHAT: \"$line\" — a slot is allowed on the enforced-by line and in a gate's arguments, nowhere else"
    else
      finding "$WHAT: \"$line\" still holds a template slot — a bracketed placeholder is a decision nobody has made"
    fi
    continue
  fi
  case "${words[0]}" in
    entry)
      n_entry=$((n_entry+1))
      if (( ${#words[@]} != 2 )); then finding "$WHAT: \"$line\" — entry takes exactly one path"; continue; fi
      entry="${words[1]}"
      why="$(path_problem "$entry")"; [[ -n "$why" ]] && finding "$WHAT: the entry point $entry $why"
      ;;
    enforced-by)
      n_enforce=$((n_enforce+1))
      rest="$(trim "${line#enforced-by}")"
      if [[ "$rest" == none:* ]]; then
        enforce_none="$(trim "${rest#none:}")"
        if (( ${#enforce_none} < MIN_REASON )); then
          finding "$WHAT: enforced-by none: gives no reason — say why this project has no enforcement point"
          enforce_none="(no reason given)"
        fi
      elif (( ${#words[@]} != 2 )); then
        finding "$WHAT: \"$line\" — enforced-by takes one file, or none: and a reason"
      else
        enforce="${words[1]}"
        why="$(path_problem "$enforce")"; [[ -n "$why" ]] && { finding "$WHAT: the enforcement definition $enforce $why"; }
      fi
      ;;
    gate)
      if (( ${#words[@]} < 3 )); then finding "$WHAT: \"$line\" — gate takes a side and a script"; continue; fi
      where="${words[1]}"; path="${words[2]}"
      case "$where" in all|session|ci) ;; *) finding "$WHAT: \"$line\" — the side is all, session or ci, not '$where'"; continue ;; esac
      why="$(path_problem "$path")"; [[ -n "$why" ]] && { finding "$WHAT: gate $path $why"; continue; }
      args=""; bad=0; i=3
      while (( i < ${#words[@]} )); do
        a="${words[$i]}"; i=$((i+1))
        if ! [[ "$a" =~ $ARG_RE ]]; then
          finding "$WHAT: gate $path carries an argument a shell would act on: '$a' — a gate is run as words, and this one is refused"; bad=1
        elif [[ "$a" =~ $OUT_SEG_RE || "$a" =~ $OUT_ABS_RE ]]; then
          finding "$WHAT: gate $path carries an argument that names a path outside the root: '$a'"; bad=1
        fi
        args="$args${args:+ }$a"
      done
      # A refused line still names its script: report the line once, and do not
      # report the script again as being on no line.
      if (( bad )); then S_PATH+=("$path"); continue; fi
      G_WHERE+=("$where"); G_PATH+=("$path"); G_ARGS+=("$args"); n_gate=$((n_gate+1))
      ;;
    off)
      if (( ${#words[@]} < 2 )); then finding "$WHAT: \"$line\" — off takes a script and a reason"; continue; fi
      path="${words[1]}"
      why="$(path_problem "$path")"; [[ -n "$why" ]] && { finding "$WHAT: off $path $why — a line for a script that is not there is stale"; continue; }
      reason="$(trim "${line#off}")"; reason="$(trim "${reason#"$path"}")"
      if (( ${#reason} < MIN_REASON )); then
        finding "$WHAT: $path is switched off with no reason — say why it is not run"; reason="(no reason given)"
      fi
      O_PATH+=("$path"); O_WHY+=("$reason"); n_off=$((n_off+1))
      ;;
    *)
      finding "$WHAT: \"$line\" — not a directive (entry, enforced-by, gate, off)"
      ;;
  esac
done <<< "$ROSTER"

if (( blocks == 0 )); then
  echo "check-gates: 1 finding" >&2
  echo "  FAIL: $DOC holds no gate roster — no \`\`\`gates block in its project layer" >&2
  echo "" >&2
  echo "Universal Standing Order 20: the checks a project relies on are one declared list." >&2
  echo "A project with no list has checks that run when someone remembers them." >&2
  exit 1
fi
(( blocks > 1 ))     && finding "$DOC holds $blocks gate rosters — the list is one list; only the first was read"
(( unterminated ))   && finding "the gate roster's fence is never closed — everything after it was read as roster"
(( n_entry == 0 ))   && finding "$WHAT: names no entry point"
(( n_entry > 1 ))    && finding "$WHAT: names $n_entry entry points — there is one"
(( n_enforce == 0 )) && finding "$WHAT: names no enforcement point and does not say it has none — write enforced-by <file>, or enforced-by none: <reason>"
(( n_enforce > 1 ))  && finding "$WHAT: carries $n_enforce enforced-by lines — there is one"
(( n_gate == 0 && ${#S_PATH[@]} == 0 )) && finding "$WHAT: runs nothing — it has no gate line"

# --- a script cannot be both run and switched off; a gate line appears once ---
i=0
while (( i < n_gate )); do
  j=$((i+1))
  while (( j < n_gate )); do
    if [[ "${G_PATH[$i]}" == "${G_PATH[$j]}" && "${G_ARGS[$i]}" == "${G_ARGS[$j]}" ]]; then
      finding "$WHAT: ${G_PATH[$i]}${G_ARGS[$i]:+ ${G_ARGS[$i]}} is listed twice"
    fi
    j=$((j+1))
  done
  i=$((i+1))
done
i=0
while (( i < n_off )); do
  j=0
  while (( j < n_gate )); do
    [[ "${O_PATH[$i]}" == "${G_PATH[$j]}" ]] && { finding "$WHAT: ${O_PATH[$i]} is both run and switched off"; break; }
    j=$((j+1))
  done
  [[ -n "$entry" && "${O_PATH[$i]}" == "$entry" ]] && finding "$WHAT: the entry point is switched off"
  j=$((i+1))
  while (( j < n_off )); do
    [[ "${O_PATH[$i]}" == "${O_PATH[$j]}" ]] && finding "$WHAT: ${O_PATH[$i]} is switched off twice"
    j=$((j+1))
  done
  i=$((i+1))
done

# --- each side runs something ---
side_has() {                   # $1 = session | ci
  local k=0
  while (( k < n_gate )); do
    [[ "${G_WHERE[$k]}" == "all" || "${G_WHERE[$k]}" == "$1" ]] && return 0
    k=$((k+1))
  done
  return 1
}
if (( n_gate > 0 && ${#S_PATH[@]} == 0 )); then
  side_has session || finding "$WHAT: nothing runs on the session side"
  side_has ci      || finding "$WHAT: nothing runs on the enforcement side — every gate is marked session"
fi

# --- every script git tracks under tooling/ is accounted for ---
listed() {                     # $1 = repo-relative path
  local p="$1" k=0
  [[ -n "$entry" && "$p" == "$entry" ]] && return 0
  while (( k < n_gate )); do [[ "${G_PATH[$k]}" == "$p" ]] && return 0; k=$((k+1)); done
  k=0
  while (( k < n_off ));  do [[ "${O_PATH[$k]}" == "$p" ]] && return 0; k=$((k+1)); done
  k=0
  while (( k < ${#S_PATH[@]} )); do [[ "${S_PATH[$k]}" == "$p" ]] && return 0; k=$((k+1)); done
  return 1
}
is_script() {                  # $1 = repo-relative path: named like a script, or starting with #!
  local first=""
  case "$1" in *.sh|*.bash|*.zsh|*.ksh|*.py|*.rb|*.pl|*.js|*.mjs|*.cjs|*.ts|*.ps1|*.psm1|*.bat|*.cmd) return 0 ;; esac
  [[ -f "$ROOT/$1" ]] || return 1
  IFS= read -r -n 2 first < "$ROOT/$1" 2>/dev/null || true
  [[ "$first" == '#!' ]]
}
scripts=0
while IFS= read -r -d '' f; do
  is_script "$f" || continue
  scripts=$((scripts+1))
  listed "$f" || finding "$f is on no line of the roster — a guard on no list is a guard nothing runs"
done < <( cd "$ROOT" && git ls-files -z -- tooling 2>/dev/null )

# --- the enforcement definition calls the entry point, plainly ---
# Accepted: the call as a list item, or as the value of a command key, on one
# line — and for a Jenkinsfile, as the whole argument of sh. A call inside a
# multi-line script is refused: later lines can discard its result.
if (( ! TMODE )) && [[ -n "$enforce" && -n "$entry" && -f "$ROOT/$enforce" ]]; then
  esc="${entry//./\\.}"
  CALL="((/[A-Za-z0-9._/-]+/)?bash[[:space:]]+)?${esc}([[:space:]]+--where[[:space:]]+ci)?"
  KEY='(run|script|command|bash):[[:space:]]+'
  CALL_RE="^[[:space:]]*(-[[:space:]]+(${KEY})?|${KEY})${CALL}[[:space:]]*\$"
  SH1_RE="^[[:space:]]*sh[[:space:]]+'${CALL}'[[:space:]]*\$"
  SH2_RE="^[[:space:]]*sh[[:space:]]+\"${CALL}\"[[:space:]]*\$"
  DISCARD_RE='(continue-on-error|allow_failure|continueonerror)[[:space:]]*:'
  FALSE_RE=':[[:space:]]*false[[:space:]]*(#.*)?$'
  calls=0
  while IFS= read -r l || [[ -n "$l" ]]; do
    l="${l%$'\r'}"
    t="$(trim "$l")"
    [[ -z "$t" || "$t" == \#* ]] && continue
    if [[ "$l" == *"$entry"* ]]; then
      if [[ "$l" =~ $CALL_RE || "$l" =~ $SH1_RE || "$l" =~ $SH2_RE ]]; then
        calls=$((calls+1))
      else
        finding "$enforce mentions the entry point on a line that is not a plain call to it: \"${t:0:90}\" — a call is one line, alone, as a list item or a command key's value"
      fi
    fi
    shopt -s nocasematch
    if [[ "$t" =~ $DISCARD_RE ]] && ! [[ "$t" =~ $FALSE_RE ]]; then
      shopt -u nocasematch
      finding "$enforce sets a key that discards a failure: \"${t:0:90}\""
    fi
    shopt -u nocasematch
  done < "$ROOT/$enforce"
  (( calls == 0 )) && finding "$enforce never calls the entry point $entry"
fi

# --- the published enforcement definition is the one this project runs ---
if [[ -n "$PUBDEF" ]]; then
  why="$(path_problem "$PUBDEF")"
  if [[ -n "$why" ]]; then
    finding "the published enforcement definition $PUBDEF $why"
  elif [[ ! -r "$ROOT/FSE.md" ]]; then
    finding "this project has no FSE.md of its own, so there is no enforcement definition for $PUBDEF to be a copy of"
  else
    own=""
    while IFS= read -r rec; do
      [[ "${rec%%$'\t'*}" == "L" ]] || continue
      set -f; w=(${rec#*$'\t'}); set +f
      [[ "${w[0]:-}" == "enforced-by" && ${#w[@]} -eq 2 ]] && own="${w[1]}"
    done <<< "$(roster_of "$ROOT/FSE.md")"
    if [[ -z "$own" || ! -f "$ROOT/$own" ]]; then
      finding "this project's own roster names no enforcement definition, so $PUBDEF is a copy of nothing"
    elif ! cmp -s "$ROOT/$own" "$ROOT/$PUBDEF"; then
      finding "$PUBDEF is not the same bytes as $own — the copy adopters start from is not the one this repository runs"
    fi
  fi
fi

if ((${#findings[@]})); then
  echo "check-gates: ${#findings[@]} finding(s)" >&2
  for f in "${findings[@]}"; do echo "  FAIL: $f" >&2; done
  echo "" >&2
  echo "Universal Standing Order 20: every check the project relies on is on one declared" >&2
  echo "list, run through one entry point, in the session and at the enforcement point." >&2
  echo "Put the script on the roster in FSE.md, or switch it off there with the reason." >&2
  exit 1
fi

if (( EMIT )); then
  printf 'E\t%s\n' "$entry"
  if [[ -n "$enforce" ]]; then printf 'X\tfile\t%s\n' "$enforce"; else printf 'X\tnone\t%s\n' "$enforce_none"; fi
  i=0; while (( i < n_gate )); do printf 'G\t%s\t%s\t%s\n' "${G_WHERE[$i]}" "${G_PATH[$i]}" "${G_ARGS[$i]}"; i=$((i+1)); done
  i=0; while (( i < n_off ));  do printf 'O\t%s\t%s\n' "${O_PATH[$i]}" "${O_WHY[$i]}"; i=$((i+1)); done
  exit 0
fi

if (( TMODE )); then
  echo "check-gates: the roster published in $DOC accounts for all $scripts script(s) under tooling/ — $n_gate gate line(s), $n_off switched off with a reason, $slots slot(s) left for the adopter"
  [[ -n "$PUBDEF" ]] && echo "check-gates: $PUBDEF is the enforcement definition this repository runs, byte for byte"
  exit 0
fi
echo "check-gates: $scripts script(s) under tooling/, each on the roster — $n_gate gate line(s), $n_off switched off with a reason"
if [[ -n "$enforce" ]]; then
  echo "check-gates: enforced by $enforce, which calls $entry"
else
  echo "check-gates: NOT INDEPENDENTLY ENFORCED — $enforce_none"
  echo "             every result from this roster is session-run. That declaration is not compliance."
fi
exit 0
