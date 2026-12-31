#!/usr/bin/env bash
# ============================================================================
# check-context-fence — the read surface (VERIFY step 6)
# ----------------------------------------------------------------------------
# Before a session reads a codebase it establishes what it must not read. Once
# a secret has entered a context window it has left the file that was
# protecting it, and no later phase can put it back. This check runs at VERIFY,
# the only phase that runs before the reading starts.
#
# Two assertions, deliberately different in kind:
#
#   EXPOSURE  - a secret-shaped file that exists in the working tree and is
#               either tracked by git or excluded by nothing. This is a live
#               finding about a file that is there now.
#   COVERAGE  - the required patterns are declared by at least one ignore file,
#               so a secret-shaped file created tomorrow is excluded the moment
#               it appears. This is preventive, and it is the half that is
#               worth having before anything has gone wrong.
#
# Fails loudly rather than skipping: not a repo, or no ignore file of any kind,
# is an error. A repository that excludes nothing has no read surface to check,
# and a gate that cannot see its subject must not report green. Finding zero
# secret-shaped files is NOT that case - it is a clean result, reported with
# the count of patterns it looked for.
#
# Blind spot (USO 14):
#   - [B1] the ignore matcher is simplified. It matches a declared pattern against a
#     file's name and path with shell globbing. It does not implement negation
#     (!), directory-anchored semantics, or ** across segments, so a file that
#     a real client excludes by one of those forms reads here as exposed. That
#     direction is loud and safe. The dangerous direction is the reverse: an
#     over-broad declared pattern can mark a file covered when the client would
#     not exclude it;
#   - [B2 unprovable: the client is not an artifact in the repository, so no
#     fixture can express one that disregards its own ignore files] it reads ignore FILES, never the client. A client configured to ignore
#     ignore-files, or one that indexes a path regardless, is invisible here;
#   - [B3] the secret-shaped list is a list of names. A credential in a file named
#     nothing in particular - config.json, notes.md - is not shaped like one
#     and is not found. This check narrows the surface; it does not search it;
#   - [B4] anything but the working tree.
# A secret-shaped file that is tracked or unignored is not a blind spot: it is
# the finding, and it exits 1. Each blind form above is planted and run by
# tooling/blind-spot-proofs/prove.sh.
#
# Usage:  check-context-fence.sh [--root PATH]
# Exit:   0 read surface excludes what it must | 1 finding | 2 cannot run
# ============================================================================
set -u
export LC_ALL=C

ROOT=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --root) ROOT="${2:-}"; shift 2 ;;
    -h|--help) awk 'NR <= 2 { next } /^# =+$/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    *) echo "context-fence: unknown arg: $1" >&2; exit 2 ;;
  esac
done
if [[ -z "$ROOT" ]]; then
  ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "context-fence: not inside a git repository" >&2; exit 2; }
fi
[[ -d "$ROOT" ]] || { echo "context-fence: root is not a directory: $ROOT" >&2; exit 2; }

# patterns every project must exclude from the agent's read surface
REQUIRED=(".env" "*.pem" "*.key" "*.p12" "*.pfx" "id_rsa" "*.keystore")

IGNORE_FILES=()
for f in .claudeignore .cursorignore .aiignore .gitignore; do
  [[ -f "$ROOT/$f" ]] && IGNORE_FILES+=("$ROOT/$f")
done
if [[ ${#IGNORE_FILES[@]} -eq 0 ]]; then
  echo "context-fence: no ignore file of any kind under $ROOT" >&2
  echo "               the read surface excludes nothing — refusing to report green" >&2
  exit 2
fi

DECLARED="$(cat "${IGNORE_FILES[@]}" 2>/dev/null | tr -d '\r' | sed 's/#.*//' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | sed '/^$/d')"

declared_has() {                      # $1 = required pattern
  local want="$1" line
  while IFS= read -r line; do
    [[ "$line" == "$want" ]] && return 0
    [[ "$line" == "/$want" ]] && return 0
    [[ "$line" == "**/$want" ]] && return 0
  done <<< "$DECLARED"
  return 1
}

covered() {                           # $1 = path relative to ROOT
  local rel="$1" base line
  base="$(basename "$rel")"
  ( cd "$ROOT" && git check-ignore -q -- "$rel" ) 2>/dev/null && return 0
  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    [[ "$line" == \!* ]] && continue
    line="${line%/}"; line="${line#/}"
    # shellcheck disable=SC2053
    [[ "$base" == $line ]] && return 0
    [[ "$rel"  == $line ]] && return 0
    [[ "$rel"  == */$line ]] && return 0
  done <<< "$DECLARED"
  return 1
}

missing=()
for pat in "${REQUIRED[@]}"; do
  declared_has "$pat" || missing+=("$pat")
done

exposed=()
while IFS= read -r f; do
  [[ -z "$f" ]] && continue
  rel="${f#"$ROOT"/}"
  if ( cd "$ROOT" && git ls-files --error-unmatch -- "$rel" >/dev/null 2>&1 ); then
    exposed+=("$rel is tracked by git — a secret-shaped file that is already committed")
  elif ! covered "$rel"; then
    exposed+=("$rel exists and is excluded by nothing")
  fi
done < <(find "$ROOT" \( -name .git -o -name node_modules -o -name bin -o -name obj \) -prune -o \
         -type f \( -name ".env" -o -name ".env.*" -o -name "*.pem" -o -name "*.key" \
                    -o -name "*.p12" -o -name "*.pfx" -o -name "id_rsa" -o -name "*.keystore" \) -print 2>/dev/null)

rc=0
if ((${#exposed[@]})); then
  echo "context-fence: ${#exposed[@]} secret-shaped file(s) on the read surface" >&2
  for e in "${exposed[@]}"; do echo "  FAIL exposure: $e" >&2; done
  rc=1
fi
if ((${#missing[@]})); then
  echo "context-fence: ${#missing[@]} of ${#REQUIRED[@]} required pattern(s) declared by no ignore file" >&2
  for m in "${missing[@]}"; do echo "  FAIL coverage: $m" >&2; done
  rc=1
fi
if [[ $rc -ne 0 ]]; then
  echo "" >&2
  echo "VERIFY step 6: what the session must not read is excluded before the reading starts." >&2
  echo "Add the patterns to an ignore file the agent honours, and remove any committed secret." >&2
  exit 1
fi

echo "context-fence: ${#IGNORE_FILES[@]} ignore file(s), all ${#REQUIRED[@]} required patterns declared, 0 secret-shaped files exposed"
exit 0
