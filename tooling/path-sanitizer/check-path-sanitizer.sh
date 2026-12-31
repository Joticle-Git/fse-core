#!/usr/bin/env bash
# ============================================================================
# check-path-sanitizer — what the change reaches (VALIDATE step 2)
# ----------------------------------------------------------------------------
# The VERIFY-time companion, tooling/workspace-boundary, reads the index: tracked
# files, as the repository stands when the session opens. This reads what is
# about to land. The two are scoped so the second is not a copy of the first.
#
#   workspace-boundary   the index, at VERIFY       absolute out-of-root forms
#   path-sanitizer       the working tree, at       RELATIVE TRAVERSAL that
#                        VALIDATE, untracked        escapes the root, and
#                        files included             UNTRACKED reaches
#
# Both forms above were found missing from workspace-boundary after it shipped,
# and missing from its declared blind spots too. `cp ../../sibling/.env .` is
# tracked, committed, and exits 0 there, because that matcher keys on absolute
# forms and a traversal lands only when its destination happens to be one of
# them. `../../../etc/passwd` is caught there for the wrong reason: the `/etc/`
# matched, not the `..`. This check exists mainly to close those two.
#
# Traversal is resolved, not pattern-matched. A `../` sequence is only a finding
# when it actually leaves the root once normalised against the file holding it:
# `src/../lib/x` stays inside and is not a finding, and treating it as one would
# train people to ignore the gate.
#
# WHAT THIS DOES NOT CLOSE
#
# USO 19's deepest blind spot is that its evidence reads the repository rather
# than the process. This narrows that — untracked files in the working tree are
# in scope, and that is where such a write most often lands — but it does not
# close it. A write to a path entirely outside the working tree leaves nothing
# for any repository-scoped guard to find, and no check shipped from inside a
# repository can change that. Said plainly, because the alternative is a reader
# assuming the last arc finished the job.
#
# Blind spot (USO 14):
#   - [B1 unprovable: a write that left no artifact leaves nothing for a fixture
#     to contain] anything outside the working tree, which is the limit above;
#   - [B2] a path assembled at runtime, as in the companion check. `../../x` is read
#     as source text; a traversal built from variables is not seen;
#   - [B3] absolute out-of-root forms in TRACKED files. Deliberately not re-reported:
#     those are workspace-boundary's finding and duplicating them would teach
#     people to read one of the two outputs;
#   - [B4] binary files, and any file over the scan ceiling;
#   - [B5] a reach in a file that holds a standing exception. The exception is for
#     the file, as in the companion check, so a traversal added to it later is
#     excused by a purpose written before the traversal existed.
# Known loud direction, NOT a blind spot: a traversal inside a comment or an
# unexecuted string is REPORTED. Declared blind in the first draft and found to
# fire when tested in SESSION_25 — the matcher reads text, not reachability, so it
# over-reports rather than under-reports. Left as is: a false positive here costs a
# declared exception, and the alternative is parsing every language it scans.
# An unresolved traversal escaping the root, and an untracked file naming an
# out-of-root path, are NOT blind spots: they are the findings, and they exit 1.
# Each blind form above is planted and run by tooling/blind-spot-proofs/prove.sh.
#
# Usage:  check-path-sanitizer.sh [--root PATH] [--staged-only]
# Exit:   0 nothing in the change reaches out | 1 finding | 2 cannot run
# ============================================================================
set -u

ROOT=""; STAGED_ONLY=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --root) ROOT="${2:-}"; shift 2 ;;
    --staged-only) STAGED_ONLY=1; shift ;;
    -h|--help) awk 'NR <= 2 { next } /^# =+$/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    *) echo "path-sanitizer: unknown arg: $1" >&2; exit 2 ;;
  esac
done
if [[ -z "$ROOT" ]]; then
  ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "path-sanitizer: not inside a git repository" >&2; exit 2; }
fi
[[ -d "$ROOT" ]] || { echo "path-sanitizer: root is not a directory: $ROOT" >&2; exit 2; }
( cd "$ROOT" && git rev-parse --git-dir >/dev/null 2>&1 ) || {
  echo "path-sanitizer: $ROOT is not a git repository" >&2; exit 2; }

SCANNABLE='*.sh|*.bash|*.ps1|*.bat|*.cmd|*.json|*.yml|*.yaml|*.toml|*.ini|*.config|*.py|*.js|*.ts|*.mjs|*.cjs|*.cs|*.rb|*.go|*.rs|*.php|*.pl|*.lua|*.mk|Makefile|Dockerfile'
MAXBYTES=1048576
OUT_RE='(C:[\\/]+(Users|Windows)|/home/|/Users/|/etc/|/root/|\$HOME|%APPDATA%|%LOCALAPPDATA%|%USERPROFILE%|(^|[^A-Za-z0-9_])~/)'

scannable() {                        # $1 = repo-relative path
  local b; b="$(basename "$1")"
  local IFS='|'; local pat
  for pat in $SCANNABLE; do
    # shellcheck disable=SC2053
    [[ "$b" == $pat ]] && return 0
  done
  return 1
}

# Normalise a traversal against the directory of the file holding it. Returns 0
# when the result escapes the repository root.
escapes() {                          # $1 = dir of holder (repo-relative), $2 = raw path
  local dir="$1" raw="$2" seg out=()
  case "$raw" in /*|[A-Za-z]:*) return 1 ;; esac   # absolute: not this check's job
  [[ "$dir" == "." ]] && dir=""
  local combined="${dir:+$dir/}$raw"
  local IFS='/'
  for seg in $combined; do
    case "$seg" in
      ''|'.') ;;
      '..')   if ((${#out[@]})); then unset "out[$(( ${#out[@]} - 1 ))]"; else return 0; fi ;;
      *)      out+=("$seg") ;;
    esac
  done
  return 1
}

# The same two lists the VERIFY-time companion reads: the one shipped with the
# guards, which declares their own files, and the project's own at its root. An
# earlier draft told the operator to declare a reach and then never read the
# declaration, so the remedy it printed did not work — a check whose instruction
# is ineffective is worse than a check with no instruction, because the operator
# follows it and nothing changes.
#
# An entry is honoured here on the terms the companion holds it to, and on no
# others: it states a purpose, it names a file the repository tracks, and an
# entry in the shipped list names a path under tooling/. An entry that fails one
# of those is the companion's finding; here it simply excuses nothing, so the
# reach it was meant to cover is reported.
SHIPPED="tooling/workspace-boundary/EXCEPTIONS"
PROJECT=".fse-boundary"
TRACKED="$( cd "$ROOT" && git -c core.quotepath=false ls-files 2>/dev/null )"
EXC_PATHS=""
read_list() {                        # $1 = list, relative to the root   $2 = shipped|project
  local list="$1" kind="$2" line path purpose
  [[ -f "$ROOT/$list" ]] || return 0
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    [[ -z "${line//[$' \t']/}" || "$line" == \#* ]] && continue
    path="${line%%[$' \t']*}"
    purpose="${line#"$path"}"; purpose="${purpose#"${purpose%%[![:space:]]*}"}"
    [[ -n "$purpose" ]] || continue
    [[ "$kind" == shipped && "$path" != tooling/* ]] && continue
    [[ -n "$TRACKED" ]] && grep -qxF -- "$path" <<<"$TRACKED" || continue
    EXC_PATHS="$EXC_PATHS$path"$'\n'
  done < "$ROOT/$list"
}
read_list "$SHIPPED" shipped
read_list "$PROJECT" project
excepted() {
  local q="$1" e
  while IFS= read -r e; do
    [[ -n "$e" && "$q" == "$e" ]] && return 0
  done <<< "$EXC_PATHS"
  return 1
}

findings=(); scanned=0

collect() {                          # emits repo-relative paths, NUL-free
  if (( STAGED_ONLY )); then
    ( cd "$ROOT" && git diff --cached --name-only --diff-filter=ACMR 2>/dev/null )
  else
    ( cd "$ROOT" && git ls-files --cached --others --exclude-standard 2>/dev/null )
  fi
}

while IFS= read -r rel; do
  [[ -z "$rel" ]] && continue
  f="$ROOT/$rel"
  [[ -f "$f" ]] || continue
  scannable "$rel" || continue
  excepted "$rel" && continue
  sz=$(wc -c < "$f" 2>/dev/null || echo 0)
  (( sz > MAXBYTES )) && continue
  grep -qI . "$f" 2>/dev/null || continue        # skip binary
  scanned=$((scanned+1))

  untracked=0
  ( cd "$ROOT" && git ls-files --error-unmatch -- "$rel" >/dev/null 2>&1 ) || untracked=1
  dir="$(dirname "$rel")"

  # 1. relative traversal that actually escapes, resolved not guessed
  while IFS= read -r raw; do
    [[ -z "$raw" ]] && continue
    if escapes "$dir" "$raw"; then
      findings+=("$rel reaches outside the root by traversal: $raw")
      break
    fi
  done < <( grep -oE '(^|[^A-Za-z0-9_./])\.\.(/[A-Za-z0-9_.@+-]+)+' "$f" 2>/dev/null \
            | sed -E 's/^[^.]*//' | sort -u | head -20 )

  # 2. untracked files naming an absolute out-of-root path. Tracked ones are
  #    workspace-boundary's finding and are not repeated here.
  if (( untracked )) && grep -qE "$OUT_RE" "$f" 2>/dev/null; then
    hit="$( grep -nE "$OUT_RE" "$f" 2>/dev/null | head -1 | cut -c1-80 )"
    findings+=("$rel is untracked and names a path outside the root: $hit")
  fi
done < <( collect )

if ((${#findings[@]})); then
  echo "path-sanitizer: ${#findings[@]} reach(es) in what this change leaves behind" >&2
  for f in "${findings[@]}"; do echo "  FAIL: $f" >&2; done
  echo "" >&2
  echo "VALIDATE step 2: a reach introduced by this change is the change's to answer for." >&2
  echo "Remove it, or declare the file in $PROJECT with what it is for. An exception counts" >&2
  echo "only for a file the repository tracks, so a reach in an untracked file is never excused." >&2
  exit 1
fi

echo "path-sanitizer: $scanned scannable file(s) in the working tree, 0 reaches beyond the root"
exit 0
