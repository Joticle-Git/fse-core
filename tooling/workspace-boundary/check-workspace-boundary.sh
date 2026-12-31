#!/usr/bin/env bash
# ============================================================================
# check-workspace-boundary — nothing in the repository reaches outside it
# ----------------------------------------------------------------------------
# Enforces Universal Standing Order 19. The order sets the default to refusal:
# a session acts inside one declared root, and reaches beyond it only where the
# plan said it would, naming the path and what it is for.
#
# USO 19 is explicit that confinement itself cannot be the evidence — a session
# asserting it stayed inside its root has produced a sentence that reads
# identically whether or not it is true. So this check never asks for such a
# statement and never accepts one. It asks two answerable questions instead:
#
#   REACH      - does anything tracked in this repository name or resolve to a
#                path outside it?
#   EXCEPTIONS - where a reach is declared, does the declaration say what it is
#                for? An exception without a purpose is not an exception; it is
#                a path somebody wanted and a reason nobody wrote down.
#
# Declared exceptions live in two lists, one per line, as:
#     <repo-relative-path><TAB or spaces><purpose>
# Lines starting with # are comments.
#
#   tooling/workspace-boundary/EXCEPTIONS   shipped with the guards. It declares
#                                           the guards' own files and nothing
#                                           else: an entry naming a path outside
#                                           tooling/ is a finding.
#   .fse-boundary  (at the root)            the project's own. A project that
#                                           carries these guards declares here,
#                                           and leaves the shipped list as it
#                                           was published.
#
# The division exists so that a project never has to edit a file it carries in
# order to pass its own gate. An exception counts only if it names a file the
# repository tracks: one naming a path that holds nothing is leave granted in
# advance to whatever later appears there, and is refused.
#
# Blind spot (USO 14). Two of these were found missing AFTER this guard shipped,
# and missing from this list as well: relative traversal and untracked files, both
# demonstrated in SESSION_25. A blind form that goes undeclared is the one nobody
# compensates for, which is the whole point of clause 4. Recorded here rather than
# quietly corrected:
#   - [B1 unprovable: a session that wrote outside the root and committed nothing
#     leaves no artifact for a fixture to contain] THE SESSION ITSELF. This reads the repository, not the process. A session
#     that writes to a path outside the root and commits nothing leaves no trace
#     here and this check reports green. That is the largest gap in it, it is
#     not closeable from inside a repository, and it is the reason the order's
#     evidence is the declared exception rather than this check alone;
#   - [B2] prose. Only scripts and configuration are scanned. A path written in a
#     markdown file is not matched, on the reasoning that a document mentioning
#     a path does not reach it. A human who then follows the path is outside
#     what any of this sees;
#   - [B3] a path assembled at runtime. `$HOME/.ssh` is matched; a path built from a
#     variable set elsewhere, or concatenated piecewise, or read from input, is
#     not. The matcher reads source text, not program behaviour;
#   - [B4] RELATIVE TRAVERSAL that escapes the root. This matcher keys on absolute
#     forms, so `cp ../../sibling/.env .` is not matched: a traversal lands here
#     only when its destination happens to be one of the absolute forms, and
#     `../../../etc/passwd` is caught for the wrong reason — the `/etc/` matched,
#     not the `..`. Covered at VALIDATE by tooling/path-sanitizer, which resolves
#     the traversal instead of matching it;
#   - [B5] UNTRACKED FILES. git ls-files enumerates the index, so a script that reaches
#     outside the root and is never added is invisible here. Also covered by
#     path-sanitizer, which reads the working tree;
#   - [B6] history, siblings, and anything outside --root;
#   - [B7] WHAT AN EXCEPTED FILE GOES ON TO HOLD. An exception is for a file, not
#     for a line. Once declared, every out-of-root literal in that file passes,
#     including one added a year after the purpose was written. The purpose is
#     read by a person at the review that admits it and by nothing afterwards.
# A tracked symlink escaping the root, and an undeclared out-of-root literal in
# a script, are NOT blind spots: they are the findings, and they exit 1.
#
# Not checked, because git prevents it: a tracked path containing a `..` segment.
# git refuses such a path at index time ("Invalid path"), by --cacheinfo as well as
# by add, so the condition is unreachable rather than merely unobserved. A branch
# guarding it could never fire and could never be proven, and an unprovable control
# reads in the output exactly like a proven one. Each blind form above is planted and run by
# tooling/blind-spot-proofs/prove.sh.
#
# Usage:  check-workspace-boundary.sh [--root PATH]
# Exit:   0 nothing reaches outside | 1 finding | 2 cannot run
# ============================================================================
set -u

ROOT=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --root) ROOT="${2:-}"; shift 2 ;;
    -h|--help) awk 'NR <= 2 { next } /^# =+$/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    *) echo "workspace-boundary: unknown arg: $1" >&2; exit 2 ;;
  esac
done
if [[ -z "$ROOT" ]]; then
  ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "workspace-boundary: not inside a git repository" >&2; exit 2; }
fi
[[ -d "$ROOT" ]] || { echo "workspace-boundary: root is not a directory: $ROOT" >&2; exit 2; }
( cd "$ROOT" && git rev-parse --git-dir >/dev/null 2>&1 ) || {
  echo "workspace-boundary: $ROOT is not a git repository — nothing to enumerate" >&2; exit 2; }

SHIPPED="tooling/workspace-boundary/EXCEPTIONS"     # the guards' own files
PROJECT=".fse-boundary"                             # this project's
TRACKED="$( cd "$ROOT" && git -c core.quotepath=false ls-files 2>/dev/null )"
tracked() { [[ -n "$TRACKED" ]] && grep -qxF -- "$1" <<<"$TRACKED"; }

declared=0; n_shipped=0; n_project=0; bad_exc=()
EXC_PATHS=""
read_list() {                      # $1 = list, relative to the root   $2 = shipped|project
  local list="$1" kind="$2" line path purpose
  [[ -f "$ROOT/$list" ]] || return 0
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    [[ -z "${line//[$' \t']/}" ]] && continue
    [[ "$line" == \#* ]] && continue
    path="${line%%[$' \t']*}"
    purpose="${line#"$path"}"; purpose="${purpose#"${purpose%%[![:space:]]*}"}"
    if [[ -z "$purpose" ]]; then
      bad_exc+=("$list: $path is declared with no stated purpose")
    elif [[ "$kind" == shipped && "$path" != tooling/* ]]; then
      bad_exc+=("$list: $path is outside tooling/ — the list shipped with the guards declares their own files only; a project's exception goes in $PROJECT")
    elif ! tracked "$path"; then
      bad_exc+=("$list: $path is declared and the repository tracks no such file — leave granted in advance is refused")
    else
      EXC_PATHS="$EXC_PATHS$path"$'\n'
      declared=$((declared+1))
      if [[ "$kind" == shipped ]]; then n_shipped=$((n_shipped+1)); else n_project=$((n_project+1)); fi
    fi
  done < "$ROOT/$list"
}
read_list "$SHIPPED" shipped
read_list "$PROJECT" project

excepted() {                       # $1 = repo-relative path
  local p="$1" e
  while IFS= read -r e; do
    [[ -z "$e" ]] && continue
    [[ "$p" == "$e" ]] && return 0
  done <<< "$EXC_PATHS"
  return 1
}

findings=()

# 1. tracked symlinks that resolve outside the root
while IFS= read -r rel; do
  [[ -z "$rel" ]] && continue
  tgt="$( cd "$ROOT" && git show ":$rel" 2>/dev/null )" || continue
  case "$tgt" in
    /*|[A-Za-z]:[\\/]*) findings+=("$rel is a tracked symlink to an absolute path outside the root: $tgt") ;;
    *..*) ( cd "$ROOT/$(dirname "$rel")" 2>/dev/null && [[ "$(cd "$(dirname "$tgt")" 2>/dev/null && pwd)" == "$ROOT"* ]] ) \
            || findings+=("$rel is a tracked symlink escaping the root: $tgt") ;;
  esac
done < <( cd "$ROOT" && git ls-files -s 2>/dev/null | awk '$1=="120000"{ $1=$2=$3=""; sub(/^\t?[ ]*/,""); print }' )

# 2. out-of-root path literals in tracked scripts and configuration
OUT_RE='(C:[\\/]+(Users|Windows)|/home/|/Users/|/etc/|/root/|\$HOME|%APPDATA%|%LOCALAPPDATA%|%USERPROFILE%|(^|[^A-Za-z0-9_])~/)'
while IFS= read -r rel; do
  [[ -z "$rel" ]] && continue
  case "$rel" in
    *.sh|*.bash|*.ps1|*.bat|*.cmd|*.json|*.yml|*.yaml|*.toml|*.ini|*.config|*.env.example) ;;
    *) continue ;;
  esac
  excepted "$rel" && continue
  if grep -nEq "$OUT_RE" "$ROOT/$rel" 2>/dev/null; then
    hit="$( grep -nE "$OUT_RE" "$ROOT/$rel" 2>/dev/null | head -1 | cut -c1-90 )"
    findings+=("$rel names a path outside the root, undeclared: $hit")
  fi
done < <( cd "$ROOT" && git ls-files 2>/dev/null )

rc=0
if ((${#findings[@]})); then
  echo "workspace-boundary: ${#findings[@]} reach(es) beyond the root" >&2
  for f in "${findings[@]}"; do echo "  FAIL reach: $f" >&2; done
  rc=1
fi
if ((${#bad_exc[@]})); then
  echo "workspace-boundary: ${#bad_exc[@]} exception(s) that do not stand" >&2
  for b in "${bad_exc[@]}"; do echo "  FAIL exception: $b" >&2; done
  rc=1
fi
if [[ $rc -ne 0 ]]; then
  echo "" >&2
  echo "Universal Standing Order 19: the default is refusal. A path outside the root is" >&2
  echo "declared with what it is for — a project's in $PROJECT, the guards' own in" >&2
  echo "$SHIPPED — or it is not reached." >&2
  exit 1
fi

echo "workspace-boundary: nothing tracked reaches beyond the root; $declared declared exception(s), each naming a tracked file and what it is for ($n_shipped the guards' own, $n_project this project's)"
exit 0
