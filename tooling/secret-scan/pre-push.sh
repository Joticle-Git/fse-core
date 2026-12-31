#!/usr/bin/env bash
# ============================================================================
# FlowState Engineering — secret-scan   (fse-core / tooling)
# ----------------------------------------------------------------------------
# Layer 1  DETERMINISTIC  -> HARD BLOCK (exit 1)
#   B1-B6 : provider tokens, secret assignment, connection-string passwords
#   A1-A3 : structural "shape" patterns (JWT / hex / base64)
#           A2/A3 are CONTEXT-BOUND (value position only) — a deliberate,
#           operator-approved deviation from the literal "shape pattern" scope
#           to avoid hard-blocking on git SHAs, lockfile hashes, and assets.
#   A4-A5 : project-local literals (retired credentials, deploy profile names)
#           loaded at runtime from <repo-root>/.fse-secrets-patterns
# Layer 2  ENTROPY        -> WARN ONLY (does not block on its own)
#           base64 >= 4.5 bits/char, hex >= 3.0 bits/char, min length 20
#
# Escape:  append   # fse-allow: <reason>   (reason REQUIRED) to suppress a line
# Carve-outs (never a secret): empty string, bare env-var ref, ${..}/%..% interp
#
# Four ways in, one scanner. The file keeps the name of the first of them:
#
#   (git pre-push)     Mounted as a hook, git passes the remote's name and URL
#                      and writes the ref updates to stdin. Every commit the
#                      push would publish is read — each commit's own message
#                      and the lines it adds, not the net difference of the
#                      range. A secret added in one commit and removed in the
#                      next is in the pushed history, and it is found. The
#                      message of an annotated tag being pushed is read too.
#   --tracked          every tracked file as it stands in the working tree.
#   --history [BASE]   every commit in BASE..HEAD, read the way the hook reads a
#                      push, and the message of every annotated tag on those
#                      commits. BASE may also come from FSE_SCAN_BASE; with
#                      neither, all history reachable from HEAD is read. BASE
#                      must be an ancestor of HEAD.
#   --scan-file F      one file, by path. Used by the proofs.
#
# Fails loudly rather than skipping. Nothing tracked to read, a BASE that does
# not resolve, a shallow clone, or a git that could not list the commits is
# exit 2 — a scan that could not see its subject does not report green. A scan
# that read its subject and found nothing says what it read.
#
# Portable to bash 3.2 and to POSIX awk: the build server runs this on three
# operating systems, and one of them ships a shell from 2007. Matching runs in
# the C locale, so a pattern means the same bytes on every machine.
#
# What this cannot see is stated in README.md beside this file, each form with
# the planted violation it is proven against.
#
# Usage:  pre-push.sh <remote> <url>     (git pre-push; ref updates on stdin)
#         pre-push.sh --tracked
#         pre-push.sh --history [BASE]
#         pre-push.sh --scan-file F
# Exit:   0 no blocking finding | 1 blocking finding(s) | 2 cannot run
# ============================================================================
set -u
export LC_ALL=C

ENTROPY_MIN_LEN=20
ENTROPY_B64_BITS=4.5
ENTROPY_HEX_BITS=3.0
ENT_FLUSH_AT=4000           # candidate lines held before an entropy pass

block_hits=()   # LOCATION | ID | description
warn_hits=()    # LOCATION | entropy | token-info
note_hits=()    # advisories (e.g. fse-allow with no reason)
ENT_ARR=()      # LOCATION \t content, one candidate line per element
ENT_N=0
LINES=0         # lines read
ALLOWED=0       # lines suppressed by an fse-allow annotation carrying a reason

# ---------------------------------------------------------------------------
# DETERMINISTIC PATTERNS  (POSIX ERE, used with bash =~)
# The provider and shape patterns are case-sensitive and run against the raw
# line. The two keyword patterns (B2, B6) are case-insensitive. bash ERE has no
# (?i) and lower-casing by parameter expansion needs bash 4, so they are matched
# with nocasematch switched on around them and around nothing else.
# ---------------------------------------------------------------------------
RE_B1='(AKIA|ASIA|AGPA|AIDA|AROA)[0-9A-Z]{16}'                    # AWS access key id
RE_B3='-----BEGIN ([A-Z0-9]+ )?PRIVATE KEY-----'                 # PEM private key
RE_B4='(gh[pousr]_[0-9A-Za-z]{36}|github_pat_[0-9A-Za-z_]{22,})'  # GitHub token
RE_B5='xox[baprs]-[0-9A-Za-z]{8,}-[0-9A-Za-z-]{8,}'              # Slack token
RE_A1='eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{8,}'  # JWT

# B2 generic secret assignment  (keyword + assign + value)  -> value captured
RE_B2='(password|passwd|pwd|secret|api[_-]?key|apikey|access[_-]?key|client[_-]?secret|auth[_-]?token|token|credential)["'"'"']?[[:space:]]*[:=][[:space:]]*(.*)$'
# B6 connection-string password, in either spelling of the key   -> value captured
RE_B6='(password|pwd)=([^;"'"'"'[:space:]]{6,})'

# A2/A3 shapes are CONTEXT-BOUND (must be a quoted/assigned value).
RE_A2='[:=][[:space:]]*["'"'"']?[0-9a-fA-F]{64,}'                 # hex secret (>=64) in value position
RE_A3='[:=][[:space:]]*["'"'"']?[A-Za-z0-9+/]{40,}={0,2}'        # base64 blob (>=40) in value position

# # fse-allow: <reason>  — reason REQUIRED. A bare `fse-allow:` with no reason
# is NOT honored and is reported as an ignored advisory.
RE_ALLOW_REASON='#[[:space:]]*fse-allow:[[:space:]]*[^[:space:]]'
RE_ALLOW_BARE='#[[:space:]]*fse-allow:'

# ---------------------------------------------------------------------------
# A4/A5 — load project-local literals from sibling patterns file.
# Each non-blank, non-comment line is matched as a CASE-INSENSITIVE literal
# substring (A4 = retired-credential strings, A5 = deploy profile names).
# The file lives at the repo root and is gitignored — never committed.
# ---------------------------------------------------------------------------
LOCAL_PATTERNS=()
load_local_patterns() {
  local root pf ln
  root="$(git rev-parse --show-toplevel 2>/dev/null)" || return 0
  pf="$root/.fse-secrets-patterns"
  [[ -f "$pf" ]] || return 0
  while IFS= read -r ln || [[ -n "$ln" ]]; do
    ln="${ln%%$'\r'}"                       # tolerate CRLF
    [[ -z "${ln//[[:space:]]/}" ]] && continue
    [[ "${ln#"${ln%%[![:space:]]*}"}" == \#* ]] && continue
    LOCAL_PATTERNS+=("$ln")
  done < "$pf"
}

# ---------------------------------------------------------------------------
# CARVE-OUTS — value-level tests that PREVENT B2/B6 from firing on legitimate
# code. Applied to the captured value (and full RHS for env refs).
# Carve-out regexes are held in variables so bash treats them as patterns,
# not shell syntax (literal ()/{}/<> in an inline =~ break the [[ ]] parser).
# Returns 0 (carve-out, NOT a secret) or 1 (treat as candidate secret).
#
# The value and the RHS arrive lower-cased, as they always have, and these
# tests are case-sensitive against that copy. The alternatives in CO_ENVREF
# written with capitals therefore never match. That is a known quirk and it is
# kept on purpose: the portability work in this file changes how the scanner
# runs, not what it decides.
# ---------------------------------------------------------------------------
CO_DOLLAR_BRACE='^\$\{[^}]*\}$'
CO_PERCENT='^%[^%]*%$'
CO_HANDLEBARS='^\{\{[^}]*\}\}$'
CO_DOLLAR_PAREN='^\$\([^)]*\)$'
CO_HASH_BRACE='^#\{[^}]*\}$'
CO_ANGLE='^<[^>]*>$'
CO_ENVREF='(process\.env|os\.environ|os\.getenv|getenv|System\.getenv|Environment\.GetEnvironmentVariable|configuration\[|builder\.configuration|\.GetConnectionString|ENV\[|[^A-Za-z]env\[)'

LOWER=""
lower() {                      # $1 -> LOWER, ASCII only, no fork. Call with nocasematch off.
  LOWER="$1"
  [[ $LOWER == *[A-Z]* ]] || return 0             # C locale: exactly the 26 ASCII capitals
  LOWER="${LOWER//A/a}"; LOWER="${LOWER//B/b}"; LOWER="${LOWER//C/c}"; LOWER="${LOWER//D/d}"
  LOWER="${LOWER//E/e}"; LOWER="${LOWER//F/f}"; LOWER="${LOWER//G/g}"; LOWER="${LOWER//H/h}"
  LOWER="${LOWER//I/i}"; LOWER="${LOWER//J/j}"; LOWER="${LOWER//K/k}"; LOWER="${LOWER//L/l}"
  LOWER="${LOWER//M/m}"; LOWER="${LOWER//N/n}"; LOWER="${LOWER//O/o}"; LOWER="${LOWER//P/p}"
  LOWER="${LOWER//Q/q}"; LOWER="${LOWER//R/r}"; LOWER="${LOWER//S/s}"; LOWER="${LOWER//T/t}"
  LOWER="${LOWER//U/u}"; LOWER="${LOWER//V/v}"; LOWER="${LOWER//W/w}"; LOWER="${LOWER//X/x}"
  LOWER="${LOWER//Y/y}"; LOWER="${LOWER//Z/z}"
}

LITERAL=""
RE_DQ='^"([^"]*)"'
RE_SQ="^'([^']*)'"
extract_literal() {            # $1 = RHS text after the : or =   -> LITERAL
  local rhs="$1"
  rhs="${rhs#"${rhs%%[![:space:]]*}"}"                 # ltrim
  if   [[ $rhs =~ $RE_DQ ]]; then LITERAL="${BASH_REMATCH[1]}"
  elif [[ $rhs =~ $RE_SQ ]]; then LITERAL="${BASH_REMATCH[1]}"
  else LITERAL="${rhs%%[[:space:];,)]*}"; fi          # unquoted: up to delimiter
}
is_carveout() {                # $1 = literal value, $2 = full RHS   (both lower-cased)
  local v="$1" rhs="$2"
  [[ -z "$v" ]] && return 0                                   # empty string  ""
  [[ $v =~ $CO_DOLLAR_BRACE ]] && return 0                    # ${VAR}
  [[ $v =~ $CO_PERCENT      ]] && return 0                    # %VAR%
  [[ $v =~ $CO_HANDLEBARS   ]] && return 0                    # {{VAR}}
  [[ $v =~ $CO_DOLLAR_PAREN ]] && return 0                    # $(VAR)
  [[ $v =~ $CO_HASH_BRACE   ]] && return 0                    # #{VAR}
  [[ $v =~ $CO_ANGLE        ]] && return 0                    # <PLACEHOLDER>
  [[ $rhs =~ $CO_ENVREF     ]] && return 0                    # bare env/config ref
  case "$v" in
    your_*|changeme|change_me|replace_me|replaceme|placeholder|example|redacted|dummy|none|null|n/a|tbd|todo) return 0;;
  esac
  [[ $v =~ ^x+$ ]] && return 0                                # xxxxxxxx
  [[ $v =~ ^\*+$ ]] && return 0                               # ********
  return 1
}

# ---------------------------------------------------------------------------
# ENTROPY — Shannon bits/char, with the 4.5/3.0/20 gates.
# One awk pass over the candidate lines held in ENT_ARR, where there used to be
# a grep and two awks for every line. That per-line form took about four
# minutes over this repository on Windows, which is one reason this scanner
# never became a gate. The tokeniser avoids interval expressions so that it
# means the same thing to gawk, mawk and the awk macOS ships.
# ---------------------------------------------------------------------------
ent_flush() {
  (( ENT_N == 0 )) && return 0
  local w
  while IFS= read -r w; do
    [[ -n "$w" ]] && warn_hits+=("$w")
  done < <(printf '%s\n' "${ENT_ARR[@]}" | awk -v minlen="$ENTROPY_MIN_LEN" \
                                               -v b64bits="$ENTROPY_B64_BITS" -v hexbits="$ENTROPY_HEX_BITS" '
    {
      t1 = index($0, "\t"); if (!t1) next
      loc = substr($0, 1, t1 - 1)
      s = substr($0, t1 + 1)
      gsub("[^A-Za-z0-9+/=_-]+", " ", s)
      n = split(s, tok, " ")
      for (i = 1; i <= n; i++) {
        t = tok[i]; L = length(t)
        if (L < minlen + 0) continue
        if (t ~ /^[0-9a-fA-F]+$/) { gate = hexbits; kind = "hex" } else { gate = b64bits; kind = "base64" }
        split("", f)
        for (j = 1; j <= L; j++) f[substr(t, j, 1)]++
        e = 0
        for (c in f) { p = f[c] / L; e -= p * log(p) / log(2) }
        bits = sprintf("%.4f", e)
        if (bits + 0 >= gate + 0)
          printf "%s | entropy | %s len=%d bits=%s (>= %s)\n", loc, kind, L, bits, gate
      }
    }')
  ENT_ARR=(); ENT_N=0
}

# ---------------------------------------------------------------------------
# Core scanner — one logical line.
# ---------------------------------------------------------------------------
scan_line() {                  # $1=location  $2=content
  local loc="$1" line="$2" rhs val p
  LINES=$((LINES+1))
  if [[ $line =~ $RE_ALLOW_REASON ]]; then
    ALLOWED=$((ALLOWED+1)); return 0                          # suppressed (reason present)
  elif [[ $line =~ $RE_ALLOW_BARE ]]; then
    note_hits+=("$loc | fse-allow with no reason — ignored (reason required)")
  fi

  if   [[ $line =~ $RE_B1 ]]; then block_hits+=("$loc | B1 | AWS access key id"); return 0
  elif [[ $line =~ $RE_B3 ]]; then block_hits+=("$loc | B3 | private key PEM block"); return 0
  elif [[ $line =~ $RE_B4 ]]; then block_hits+=("$loc | B4 | GitHub token"); return 0
  elif [[ $line =~ $RE_B5 ]]; then block_hits+=("$loc | B5 | Slack token"); return 0
  elif [[ $line =~ $RE_A1 ]]; then block_hits+=("$loc | A1 | JWT"); return 0
  elif [[ $line =~ $RE_A2 ]]; then block_hits+=("$loc | A2 | hex secret (>=64) in value position"); return 0
  elif [[ $line =~ $RE_A3 ]]; then block_hits+=("$loc | A3 | base64 blob (>=40) in value position"); return 0
  fi

  shopt -s nocasematch
  if [[ $line =~ $RE_B2 ]]; then
    rhs="${BASH_REMATCH[2]}"
    shopt -u nocasematch
    lower "$rhs"; rhs="$LOWER"
    extract_literal "$rhs"; val="$LITERAL"
    if ! is_carveout "$val" "$rhs"; then
      block_hits+=("$loc | B2 | secret-like assignment with literal value"); return 0
    fi
    shopt -s nocasematch
  fi
  if [[ $line =~ $RE_B6 ]]; then
    val="${BASH_REMATCH[2]}"
    shopt -u nocasematch
    lower "$val"; val="$LOWER"
    if ! is_carveout "$val" "$val"; then
      block_hits+=("$loc | B6 | connection-string password"); return 0
    fi
    shopt -s nocasematch
  fi
  for p in "${LOCAL_PATTERNS[@]:-}"; do
    [[ -z "$p" ]] && continue
    if [[ "$line" == *"$p"* ]]; then
      shopt -u nocasematch
      block_hits+=("$loc | A4/A5 | project-local secret literal"); return 0
    fi
  done
  shopt -u nocasematch

  ENT_ARR+=("$loc"$'\t'"$line"); ENT_N=$((ENT_N+1))
  (( ENT_N >= ENT_FLUSH_AT )) && ent_flush
  return 0
}

# ---------------------------------------------------------------------------
# Producers
# ---------------------------------------------------------------------------
scan_file() {                  # $1 = path on disk; reported under that name
  local file="$1" no=0 line
  while IFS= read -r line || [[ -n "$line" ]]; do
    no=$((no+1)); scan_line "$file:$no" "$line"
  done < "$file"
}

FILES=0
scan_tracked() {               # every tracked file, working-tree content
  local root f
  root="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "secret-scan: --tracked needs a git work tree" >&2; exit 2; }
  cd "$root" || exit 2
  while IFS= read -r -d '' f; do
    [[ -L "$f" ]] && continue                 # a link is not followed: its target may sit outside the root
    [[ -f "$f" ]] || continue                 # deleted in the working tree, or a submodule
    grep -Iq . "$f" 2>/dev/null || continue   # git would call it binary, or it is empty
    FILES=$((FILES+1))
    scan_file "$f"
  done < <(git ls-files -z)
  if (( FILES == 0 )); then
    echo "secret-scan: no tracked text file to read under $root — refusing to report green" >&2
    exit 2
  fi
}

# Every commit named by the revision arguments: its message, then the lines it
# adds, read from its own patch.
#
# The raw format is parsed by position, not by keyword, because a commit's
# message and a file's content are both attacker-controlled text. git indents
# every message line by four columns and prefixes every patch line, so a line
# that starts at column 0 is always git's own structure and can be trusted to
# mean what it says. The header is skipped whole, up to its blank line, so a
# hand-made commit object cannot plant a structural line there either.
#
# A merge is read against each parent (-m). That re-reads lines the merged
# commits already introduced, and it is redundant on purpose: what a merge
# resolution adds on its own is in no other commit's patch. Every option that a
# personal git configuration could use to change the output is pinned.
COMMITS=0
GIT_RC=""
scan_commits() {               # $@ = revision arguments for git log
  local l state="" full="" sha="" file="?" no=0 msgno=0 dup=0 s
  GIT_RC=""
  while IFS= read -r l || [[ -n "$l" ]]; do
    case "$state" in
      hunk)
        case "$l" in
          +*)        no=$((no+1)); scan_line "$file:$no@$sha" "${l:1}"; continue ;;
          " "*)      no=$((no+1)); continue ;;
          -*|\\*)    continue ;;
        esac ;;
      chdr)
        [[ -z "$l" ]] && state="msg"
        continue ;;
      msg)
        if [[ $l == "    "* ]]; then
          if (( ! dup )); then msgno=$((msgno+1)); scan_line "COMMIT_MSG:$msgno@$sha" "${l:4}"; fi
          continue
        fi
        [[ -z "$l" ]] && continue ;;
    esac
    # A line at column 0 outside a header, a message and a hunk body: structure.
    if [[ $l == "commit "* ]]; then
      s="${l#commit }"; s="${s%% *}"
      if [[ "$s" == "$full" ]]; then dup=1; else dup=0; COMMITS=$((COMMITS+1)); msgno=0; fi
      full="$s"; sha="${s:0:7}"; file="?"; state="chdr"
    elif [[ $l == "diff --git "* ]]; then file="?"; state="head"
    elif [[ $l == "@@ "* ]]; then
      no="${l#*+}"; no="${no%%[!0-9]*}"; no=$(( ${no:-1} - 1 )); state="hunk"
    elif [[ $state == "head" && $l == "+++ b/"* ]]; then file="${l#+++ b/}"
    elif [[ $l == $'\002'status\ * ]]; then GIT_RC="${l#$'\002'status }"; continue
    fi
    GIT_RC=""
  done < <(git -c core.quotepath=false -c log.showRoot=true -c diff.renames=false \
               -c diff.relative=false -c diff.noprefix=false -c diff.mnemonicPrefix=false \
               -c diff.interHunkContext=0 -c diff.submodule=short -c log.showSignature=false \
               log --format=raw -p -m -U0 --no-color --no-ext-diff --no-textconv --no-renames \
               --no-decorate --no-notes --no-abbrev-commit --src-prefix=a/ --dst-prefix=b/ "$@"
           printf '\n\002status %s\n' "$?")
  if [[ "$GIT_RC" != "0" ]]; then
    echo "secret-scan: git could not list the commits to scan (status '${GIT_RC:-none}') — refusing to report green" >&2
    exit 2
  fi
}

# An annotated tag carries a message of its own, held in an object that no
# commit's patch contains. A signature block is skipped: it is base64 by design
# and the entropy layer would report it line by line.
TAGS=0
scan_tag() {                   # $1 = object id; reads it if it is a tag object, and any tag it points to
  local obj="$1" next l state n short depth=0
  while [[ -n "$obj" && "$(git cat-file -t "$obj" 2>/dev/null)" == "tag" ]] && (( depth < 8 )); do
    state="hdr"; n=0; next=""; short="${obj:0:7}"; depth=$((depth+1))
    while IFS= read -r l || [[ -n "$l" ]]; do
      case "$state" in
        hdr) if [[ -z "$l" ]]; then state="msg"; elif [[ $l == "object "* ]]; then next="${l#object }"; fi ;;
        msg) if [[ $l == "-----BEGIN "*" SIGNATURE-----" ]]; then state="sig"
             else n=$((n+1)); scan_line "TAG_MSG:$n@$short" "$l"; fi ;;
        sig) [[ $l == "-----END "*" SIGNATURE-----" ]] && state="msg" ;;
      esac
    done < <(git cat-file tag "$obj" 2>/dev/null)
    TAGS=$((TAGS+1)); obj="$next"
  done
}
# Every annotated tag sitting on a commit that the history scan covers.
scan_tags_in_history() {       # $1 = base commit id, or empty for all history
  local kind obj rc="" args=(--merged HEAD)
  [[ -n "${1:-}" ]] && args+=(--no-merged "$1")
  while read -r kind obj; do
    if [[ "$kind" == $'\002'status ]]; then rc="$obj"; continue; fi
    [[ "$kind" == "tag" ]] && scan_tag "$obj"
  done < <(git for-each-ref --format='%(objecttype) %(objectname)' "${args[@]}" refs/tags
           printf '\002status %s\n' "$?")
  if [[ "$rc" != "0" ]]; then
    echo "secret-scan: git could not list the tags to scan (status '${rc:-none}') — refusing to report green" >&2
    exit 2
  fi
}

# ---------------------------------------------------------------------------
# Report + exit
# ---------------------------------------------------------------------------
WHAT="scan"
report() {                     # $1 = what was read, in words
  local x
  ent_flush
  for x in "${note_hits[@]:-}";  do [[ -n "$x" ]] && printf 'note:  %s\n' "$x" >&2; done
  for x in "${warn_hits[@]:-}";  do [[ -n "$x" ]] && printf 'WARN:  %s\n' "$x" >&2; done
  for x in "${block_hits[@]:-}"; do [[ -n "$x" ]] && printf 'BLOCK: %s\n' "$x" >&2; done
  if ((${#block_hits[@]})); then
    printf '\nfse secret-scan: %s BLOCKED — %d finding(s) in %s. Remove the secret, or annotate the line with `# fse-allow: <reason>` if it is a documented false positive.\n' "$WHAT" "${#block_hits[@]}" "$1" >&2
    return 1
  fi
  ((${#warn_hits[@]})) && printf '\nfse secret-scan: %d entropy warning(s) — %s allowed.\n' "${#warn_hits[@]}" "$WHAT" >&2
  printf 'secret-scan: %s read, %d line(s), 0 blocking, %d entropy warning(s), %d line(s) suppressed by fse-allow\n' \
    "$1" "$LINES" "${#warn_hits[@]}" "$ALLOWED"
  return 0
}

need_repo() {
  git rev-parse --git-dir >/dev/null 2>&1 || { echo "secret-scan: not inside a git repository" >&2; exit 2; }
}
refuse_shallow() {
  if [[ "$(git rev-parse --is-shallow-repository 2>/dev/null)" == "true" ]]; then
    echo "secret-scan: this is a shallow clone — the history to scan is not here. Refusing to report green." >&2
    exit 2
  fi
}

main() {
  load_local_patterns
  case "${1:-}" in
    --scan-file)
      [[ -n "${2:-}" && -f "$2" ]] || { echo "usage: pre-push.sh --scan-file <path>" >&2; exit 2; }
      WHAT="file"; scan_file "$2"; report "1 file"; exit $? ;;
    --tracked)
      need_repo; WHAT="tree"; scan_tracked; report "$FILES tracked file(s)"; exit $? ;;
    --history)
      need_repo; refuse_shallow; WHAT="history"
      local base="${2:-${FSE_SCAN_BASE:-}}" base_sha
      if [[ -n "$base" ]]; then
        base_sha="$(git rev-parse --verify --quiet "$base^{commit}" 2>/dev/null)" || base_sha=""
        if [[ -z "$base_sha" ]]; then
          echo "secret-scan: base '$base' does not resolve to a commit — refusing to scan an unknown range" >&2
          exit 2
        fi
        if ! git merge-base --is-ancestor "$base_sha" HEAD 2>/dev/null; then
          echo "secret-scan: base ${base_sha:0:12} is not an ancestor of HEAD — it does not bound this history" >&2
          exit 2
        fi
        scan_commits "$base_sha..HEAD"
        scan_tags_in_history "$base_sha"
        report "${base_sha:0:12}..HEAD: $COMMITS commit(s) and $TAGS tag message(s)"; exit $?
      fi
      scan_commits HEAD
      if (( COMMITS == 0 )); then
        echo "secret-scan: no commit reachable from HEAD — refusing to report green" >&2; exit 2
      fi
      scan_tags_in_history ""
      report "all history: $COMMITS commit(s) and $TAGS tag message(s)"; exit $? ;;
    -h|--help)
      awk 'NR <= 2 { next } /^# =+$/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    --*)
      echo "secret-scan: unknown option: $1" >&2; exit 2 ;;
  esac

  # git pre-push:  $1 = remote name, $2 = URL;  stdin = one line per ref update,
  #                <local ref> <local sha> <remote ref> <remote sha>
  need_repo; WHAT="push"
  if [[ -t 0 ]]; then
    echo "secret-scan: no ref updates on stdin. This form is run by git as a pre-push hook; from a terminal use --tracked or --history." >&2
    exit 2
  fi
  local remote="${1:-}" bound=() local_ref local_sha remote_ref remote_sha
  # A new ref is bounded by what THIS remote already has. A remote this clone
  # holds no tracking refs for bounds nothing, and everything reachable is read.
  if [[ -n "$remote" ]] && git config --get "remote.$remote.url" >/dev/null 2>&1; then
    bound=(--not "--remotes=$remote")
  fi
  while read -r local_ref local_sha remote_ref remote_sha; do
    [[ -z "${local_sha:-}" ]] && continue
    if ! [[ "$local_sha" =~ ^[0-9a-f]{40,64}$ && "${remote_sha:-}" =~ ^[0-9a-f]{40,64}$ ]]; then
      echo "secret-scan: stdin is not a pre-push ref update: '$local_ref $local_sha $remote_ref ${remote_sha:-}'" >&2
      exit 2
    fi
    [[ "$local_sha" =~ ^0+$ ]] && continue                    # a ref being deleted publishes nothing
    scan_tag "$local_sha"                                     # does nothing unless a tag object is being pushed
    if ! [[ "$remote_sha" =~ ^0+$ ]] && git cat-file -e "$remote_sha^{commit}" 2>/dev/null; then
      scan_commits "$remote_sha..$local_sha"
    else
      # a new ref, or a remote tip this clone has never fetched
      scan_commits "$local_sha" ${bound[@]+"${bound[@]}"}
    fi
  done
  report "this push: $COMMITS commit(s) and $TAGS tag message(s)"; exit $?
}
main "$@"
