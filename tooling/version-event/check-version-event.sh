#!/usr/bin/env bash
# ============================================================================
# check-version-event — the version is one fact, and a block change moves it
# ----------------------------------------------------------------------------
# fse-core's VALIDATE gate has said since its first session that the
# methodology blocks are "unchanged unless the change is an explicit methodology
# version bump". Nothing checked it. Nothing checked the number either: VERSION
# holds it, and the README, the state file and the changelog each restate it.
#
# Those copies have not held. Three released tags — v1.1.0, v1.2.0 and v1.2.1 —
# shipped a README that said 1.0.0. Stale version lines have been corrected by
# hand more than once since. And when this guard was written the changelog's
# five newest version headings had no link definition, so they rendered as
# bracketed text beside thirteen that rendered as links.
#
# Fails when:
#   - VERSION is not one line holding X.Y.Z
#   - a file named with --mirror states a different version, or states none
#   - the changelog's newest entry is not VERSION, its entries are not in
#     descending order, a version heading has no link definition, a definition
#     has no heading, or a definition's target does not end in its own tag
#   - VERSION is behind the newest release tag in this history
#   - the methodology block differs from the block at that tag and VERSION is
#     not greater than it — a block change is a version event
#   - a commit carrying a release tag does not carry that tag's number
#
# The working tree is read, as the session would commit it, for everything but
# the last: a tag names a commit, so that check reads the commit.
#
# Refuses, exit 2, when it cannot bound the question: a shallow clone, a
# history that reaches no release tag, a file it was told to read and cannot.
#
# Blind spot (USO 14 clause 4). This guard reads a number and a block:
#   - [B1] a copy of the version it was not told about, or one not written as a
#     field. A mirror is a file named on the roster and a line that begins
#     "FSE ... version:". The same number in a sentence, a badge or a table is
#     not read, and neither is a field in a file nobody named.
#   - [B2] the size of the bump. A change that invalidates existing conformance
#     and ships as a patch satisfies this guard: the number moved.
#   - [B3] a change to the methodology made outside the FSE START/END markers.
#   - [B4] the tags are believed. A release tag that was deleted or re-pointed
#     changes what this guard compares against, and it compares against what it
#     finds.
#   - [B5] what a changelog entry says. A heading with the right number and
#     nothing true beneath it passes.
#   - [B6] where a link definition leads. Its target is checked for ending in
#     its own tag and is never fetched.
#   - [B7] the template's copy of the block. Only the root file's block is held
#     against the tag; check-block-parity.sh is what ties the template to it.
#
# Usage:  check-version-event.sh [--root DIR] [--mirror FILE]... [--changelog FILE]
# Exit:   0 one version, moved where it had to | 1 finding(s) | 2 cannot run
# ============================================================================
set -u
export LC_ALL=C

ROOT=""; MIRRORS=(); CHANGELOG=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --root)      ROOT="${2:-}"; shift 2 ;;
    --mirror)    [[ -n "${2:-}" ]] || { echo "version-event: --mirror needs a file" >&2; exit 2; }
                 MIRRORS+=("$2"); shift 2 ;;
    --changelog) [[ -n "${2:-}" ]] || { echo "version-event: --changelog needs a file" >&2; exit 2; }
                 CHANGELOG="$2"; shift 2 ;;
    -h|--help) awk 'NR <= 2 { next } /^# =+$/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    *) echo "version-event: unknown arg: $1" >&2; exit 2 ;;
  esac
done
if [[ -z "$ROOT" ]]; then
  ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "version-event: not inside a git repository" >&2; exit 2; }
fi
cd "$ROOT" 2>/dev/null || { echo "version-event: cannot enter $ROOT" >&2; exit 2; }
git rev-parse --git-dir >/dev/null 2>&1 || { echo "version-event: $ROOT is not a git repository" >&2; exit 2; }
git rev-parse --verify --quiet HEAD >/dev/null 2>&1 || { echo "version-event: the repository has no commit — nothing to compare" >&2; exit 2; }
if [[ "$(git rev-parse --is-shallow-repository 2>/dev/null)" == "true" || -f "$(git rev-parse --git-dir 2>/dev/null)/shallow" ]]; then
  echo "version-event: this is a shallow clone — the release this guard compares against may not be here" >&2
  echo "               refusing to report green. Fetch full history and run again." >&2
  exit 2
fi
[[ -r VERSION ]] || { echo "version-event: cannot read VERSION" >&2; exit 2; }
[[ -r FSE.md ]]  || { echo "version-event: cannot read FSE.md" >&2; exit 2; }

VER_RE='^[0-9]+\.[0-9]+\.[0-9]+$'
TAG_RE='^v[0-9]+\.[0-9]+\.[0-9]+$'

findings=()
finding() { findings+=("$1"); }

# a.b.c against d.e.f:  prints  lt | eq | gt
cmp_ver() {
  local a1 a2 a3 b1 b2 b3
  IFS=. read -r a1 a2 a3 <<< "$1"; IFS=. read -r b1 b2 b3 <<< "$2"
  if   (( 10#$a1 != 10#$b1 )); then (( 10#$a1 < 10#$b1 )) && echo lt || echo gt
  elif (( 10#$a2 != 10#$b2 )); then (( 10#$a2 < 10#$b2 )) && echo lt || echo gt
  elif (( 10#$a3 != 10#$b3 )); then (( 10#$a3 < 10#$b3 )) && echo lt || echo gt
  else echo eq; fi
}

# the methodology block of a file read on stdin, carriage returns dropped
block_of() { tr -d '\r' | awk '/^<!-- FSE START/ { f = 1 } f { print } /^<!-- FSE END/ { if (f) exit }'; }

# --- VERSION is one line holding X.Y.Z ---------------------------------------
VERSION_TEXT="$(tr -d '\r' < VERSION)"
VERSION=""
if [[ "$VERSION_TEXT" =~ $VER_RE ]]; then
  VERSION="$VERSION_TEXT"
else
  finding "VERSION does not hold one line of the form X.Y.Z"
fi

# --- every named mirror states the same number --------------------------------
for m in ${MIRRORS[@]+"${MIRRORS[@]}"}; do
  [[ -f "$m" && -r "$m" ]] || { echo "version-event: cannot read the mirror $m" >&2; exit 2; }
  hits=0
  while IFS= read -r l || [[ -n "$l" ]]; do
    l="${l%$'\r'}"
    s="$l"
    while [[ "$s" == [-\*\#\>\ ]* || "$s" == $'\t'* ]]; do s="${s:1}"; done     # list marks, emphasis, quoting
    shopt -s nocasematch
    if [[ "$s" == fse* && "${s:0:48}" == *version:* ]]; then
      shopt -u nocasematch
      hits=$((hits+1))
      v="${s#*[Vv][Ee][Rr][Ss][Ii][Oo][Nn]:}"
      v="${v//\*/}"; v="${v#"${v%%[![:space:]]*}"}"; v="${v%"${v##*[![:space:]]}"}"
      if ! [[ "$v" =~ $VER_RE ]]; then
        finding "$m states its version as \"${v:0:40}\", which is not a version"
      elif [[ -n "$VERSION" && "$v" != "$VERSION" ]]; then
        finding "$m says $v and VERSION says $VERSION"
      fi
    fi
    shopt -u nocasematch
  done < "$m"
  (( hits > 0 )) || finding "$m is named as a mirror and states no version — restore its version line, or take it off the roster line"
done

# --- the changelog is an index of the releases -------------------------------
if [[ -n "$CHANGELOG" ]]; then
  [[ -f "$CHANGELOG" && -r "$CHANGELOG" ]] || { echo "version-event: cannot read the changelog $CHANGELOG" >&2; exit 2; }
  HEADS=(); DEFS=(); DEF_TARGETS=()
  HEAD_RE='^## \[([0-9]+\.[0-9]+\.[0-9]+)\]'
  DEF_RE='^\[([0-9]+\.[0-9]+\.[0-9]+)\]:[[:space:]]*([^[:space:]]*)'
  while IFS= read -r l || [[ -n "$l" ]]; do
    l="${l%$'\r'}"
    if   [[ "$l" =~ $HEAD_RE ]]; then HEADS+=("${BASH_REMATCH[1]}")
    elif [[ "$l" =~ $DEF_RE  ]]; then DEFS+=("${BASH_REMATCH[1]}"); DEF_TARGETS+=("${BASH_REMATCH[2]}")
    fi
  done < "$CHANGELOG"
  if (( ${#HEADS[@]} == 0 )); then
    finding "$CHANGELOG holds no version entry"
  else
    [[ -z "$VERSION" || "${HEADS[0]}" == "$VERSION" ]] || finding "$CHANGELOG's newest entry is ${HEADS[0]} and VERSION says $VERSION"
    i=1
    while (( i < ${#HEADS[@]} )); do
      [[ "$(cmp_ver "${HEADS[$i]}" "${HEADS[$((i-1))]}")" == "lt" ]] || finding "$CHANGELOG lists ${HEADS[$i]} after ${HEADS[$((i-1))]} — entries run newest first, each once"
      i=$((i+1))
    done
    for h in "${HEADS[@]}"; do
      found=0; i=0
      while (( i < ${#DEFS[@]} )); do
        if [[ "${DEFS[$i]}" == "$h" ]]; then
          found=$((found+1))
          [[ "${DEF_TARGETS[$i]}" == *"v$h" ]] || finding "$CHANGELOG defines [$h] as ${DEF_TARGETS[$i]:-nothing}, which does not end in v$h"
        fi
        i=$((i+1))
      done
      (( found == 1 )) || finding "$CHANGELOG's heading [$h] has $found link definition(s) — it renders as a link only with exactly one"
    done
    for d in ${DEFS[@]+"${DEFS[@]}"}; do
      found=0
      for h in "${HEADS[@]}"; do [[ "$h" == "$d" ]] && found=1; done
      (( found )) || finding "$CHANGELOG defines a link for [$d] and has no entry for it"
    done
  fi
fi

# --- the newest release tag this history reaches ------------------------------
TAGS="$(git tag --merged HEAD -l 'v[0-9]*' 2>/dev/null)" || { echo "version-event: git could not list the tags" >&2; exit 2; }
LAST=""
while IFS= read -r t; do
  [[ "$t" =~ $TAG_RE ]] || continue
  if [[ -z "$LAST" || "$(cmp_ver "${t#v}" "${LAST#v}")" == "gt" ]]; then LAST="$t"; fi
done <<< "$TAGS"
if [[ -z "$LAST" ]]; then
  echo "version-event: this history reaches no release tag — there is nothing to hold the version against" >&2
  echo "               refusing to report green. (A clone fetched without its tags looks like this.)" >&2
  exit 2
fi
LAST_VER="${LAST#v}"

AT_TAG="$(git show "$LAST:VERSION" 2>/dev/null | tr -d '\r')"
[[ "$AT_TAG" == "$LAST_VER" ]] || finding "the commit tagged $LAST carries VERSION \"${AT_TAG:-nothing}\" — a release tag sits on the commit that carries its number"

HEAD_VER="$(git show HEAD:VERSION 2>/dev/null | tr -d '\r')"
while IFS= read -r t; do
  [[ "$t" =~ $TAG_RE ]] || continue
  [[ "$t" == "$LAST" ]] && continue
  [[ "$HEAD_VER" == "${t#v}" ]] || finding "this commit is tagged $t and carries VERSION \"${HEAD_VER:-nothing}\""
done < <(git tag --points-at HEAD -l 'v[0-9]*' 2>/dev/null)

OLD_BLOCK="$(git show "$LAST:FSE.md" 2>/dev/null | block_of)"
NEW_BLOCK="$(block_of < FSE.md)"
[[ -n "$NEW_BLOCK" ]] || { echo "version-event: FSE.md holds no FSE START ... FSE END block — nothing to compare" >&2; exit 2; }
[[ -n "$OLD_BLOCK" ]] || { echo "version-event: FSE.md at $LAST holds no methodology block — cannot tell whether it changed" >&2; exit 2; }
changed=0; [[ "$OLD_BLOCK" == "$NEW_BLOCK" ]] || changed=1

if [[ -n "$VERSION" ]]; then
  rel="$(cmp_ver "$VERSION" "$LAST_VER")"
  if [[ "$rel" == "lt" ]]; then
    finding "VERSION says $VERSION and this history already carries the release $LAST — the version never moves backwards"
  elif (( changed )) && [[ "$rel" == "eq" ]]; then
    finding "the methodology block differs from the block released as $LAST and VERSION is still $VERSION — a block change is a version event"
  fi
fi

if ((${#findings[@]})); then
  echo "version-event: ${#findings[@]} finding(s)" >&2
  for f in "${findings[@]}"; do echo "  FAIL: $f" >&2; done
  echo "" >&2
  echo "The version lives in VERSION. Every copy of it says the same thing, the changelog" >&2
  echo "indexes it, and a change to the methodology block moves it." >&2
  exit 1
fi

if (( changed )); then
  echo "version-event: $VERSION — the methodology block differs from $LAST, and the version moved with it"
else
  echo "version-event: $VERSION — the methodology block is the one released as $LAST"
fi
extra=""; [[ -n "$CHANGELOG" ]] && extra=", ${#HEADS[@]} changelog entries each with its link definition"
echo "version-event: ${#MIRRORS[@]} mirror(s) agree with VERSION$extra"
exit 0
