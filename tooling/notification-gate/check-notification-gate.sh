#!/usr/bin/env bash
# ============================================================================
# check-notification-gate — PLAN step 6, fse-core's instance (Standing Order 2)
# ----------------------------------------------------------------------------
# A commit that changes the FSE START ... FSE END methodology block must have a
# notification committed ahead of it, in the same arc. This is the executable
# half of PLAN step 6: the gating artifact is filed before the work, not after.
#
# It exists because the order it enforces had a 2-of-4 breach record under its
# own authors, and both breaches were of the "wrote it afterwards" kind.
#
# An arc is delimited by version tags, because every methodology-block change is
# a version event under Project-Specific Standing Order 1. For a block-changing
# commit C, the gate requires a commit touching
# docs/methodology/*/NOTIFICATION-*.md in (previous tag, C], other than C.
#
# Fails loudly rather than skipping: not a repo, an unreadable file, no block
# found, or no previous tag to bound the arc is an error, not a pass. So is a
# shallow clone. Its oldest commit has no parent to compare against, so a
# block-changing commit reads there as a root commit and the gate used to
# report itself not engaged — a pass on history that was not present, in the
# kind of checkout a build server makes by default.
#
# One commit is read unless told otherwise. --since REF reads every
# block-changing commit after REF, which is the form a build server needs: it
# is handed the tip of a push, and the block change is usually not the tip.
#
# Blind spot (USO 14). Load-bearing, and stated first because the rule's own
# failures live here:
#   - [B1] git records commit order, not authoring order. This proves a notification
#     was COMMITTED first. It cannot prove it was WRITTEN first. The two real
#     breaches this guard was built for both preserved commit order while
#     reversing authoring order, so this check would have passed both of them.
#     It closes the half that is mechanically knowable and claims nothing more.
# It is further blind to:
#   - [B2 loud: the gate reports no notification, which is the finding] a notification filed outside docs/methodology/*/NOTIFICATION-*.md, or
#     named differently;
#   - [B3] substance. It reads existence and path, never content, so a notification
#     describing a different change satisfies it;
#   - [B4] a methodology change made outside the FSE START/END markers - the
#     project-specific sections below the block are not watched;
#   - [B5] anything uncommitted: this reads history, not the working tree.
#   - [B6] every commit but the one named. Without --since or --all, a block
#     change one commit behind the tip is not read.
# A block-changing commit with NO notification in its arc is not a blind spot:
# it is the finding, and it exits 1. Each blind form above is planted and run
# by tooling/blind-spot-proofs/prove.sh.
#
# Usage:  check-notification-gate.sh [--rev REF] [--since REF] [--all]
#         --rev REF     read one commit (default: HEAD)
#         --since REF   read every block-changing commit in REF..HEAD; REF must
#                       be an ancestor of HEAD
#         --all         read every block-changing commit in history
# Exit:   0 gate satisfied | 1 block change with no notification | 2 cannot run
# ============================================================================
set -u
export LC_ALL=C

REV="HEAD"; ALL=0; SINCE=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --rev) REV="${2:-}"; shift 2 ;;
    --since) SINCE="${2:-}"; [[ -n "$SINCE" ]] || { echo "notification-gate: --since needs a commit" >&2; exit 2; }; shift 2 ;;
    --all) ALL=1; shift ;;
    -h|--help) awk 'NR <= 2 { next } /^# =+$/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    *) echo "notification-gate: unknown arg: $1" >&2; exit 2 ;;
  esac
done

ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "notification-gate: not inside a git repository" >&2; exit 2; }
cd "$ROOT" || exit 2

if [[ "$(git rev-parse --is-shallow-repository 2>/dev/null)" == "true" || -f "$(git rev-parse --git-dir 2>/dev/null)/shallow" ]]; then
  echo "notification-gate: this is a shallow clone — the history this gate reads is not here" >&2
  echo "            refusing to report green. Fetch full history and run again." >&2
  exit 2
fi

NOTIF_GLOB='docs/methodology/*/NOTIFICATION-*.md'
FILES=(FSE.md templates/FSE.md)

block_at() {   # $1 rev  $2 path -> the methodology block, markers included
  git show "$1:$2" 2>/dev/null \
    | awk '/^<!-- FSE START/{f=1} f{print} /^<!-- FSE END/{f=0}'
}

changes_block() {              # $1 commit -> 0 if it altered the block
  local c="$1" p f a b seen=0
  p="$(git rev-parse --verify "${c}^" 2>/dev/null)" || return 1   # root commit
  for f in "${FILES[@]}"; do
    a="$(block_at "$p" "$f")"; b="$(block_at "$c" "$f")"
    [[ -z "${b//[[:space:]]/}" && -z "${a//[[:space:]]/}" ]] && continue
    seen=1
    [[ "$a" != "$b" ]] && return 0
  done
  [[ $seen -eq 0 ]] && return 1
  return 1
}

gate_one() {                   # $1 commit -> 0 pass, 1 fail, 2 cannot run
  local c="$1" short tag range hits
  short="$(git rev-parse --short "$c")"
  tag="$(git describe --tags --abbrev=0 "${c}^" 2>/dev/null)" || tag=""
  if [[ -z "$tag" ]]; then
    echo "notification-gate: $short changes the block but no earlier tag bounds its arc" >&2
    echo "            cannot determine the arc window — refusing to report green" >&2
    return 2
  fi
  range="${tag}..${c}"
  hits="$(git log --format='%H' "$range" -- $NOTIF_GLOB 2>/dev/null | grep -v "^$(git rev-parse "$c")$" || true)"
  if [[ -z "${hits//[[:space:]]/}" ]]; then
    echo "  FAIL: $short changes the methodology block; no notification committed in ${tag}..${short}" >&2
    return 1
  fi
  printf '  ok:   %s changes the block; notification %s committed ahead of it in %s..\n' \
    "$short" "$(git rev-parse --short "$(head -1 <<<"$hits")")" "$tag"
  return 0
}

if [[ $ALL -eq 1 ]]; then
  cands=()
  while IFS= read -r c; do cands+=("$c"); done < <(git log --format='%H' -- "${FILES[@]}")
  [[ ${#cands[@]} -gt 0 ]] || { echo "notification-gate: no commits touch the block files" >&2; exit 2; }
  checked=0; failed=0
  for c in "${cands[@]}"; do
    changes_block "$c" || continue
    checked=$((checked+1))
    gate_one "$c"; rc=$?
    [[ $rc -eq 2 ]] && exit 2
    [[ $rc -eq 1 ]] && failed=$((failed+1))
  done
  [[ $checked -eq 0 ]] && { echo "notification-gate: no block-changing commit found in history" >&2; exit 2; }
  echo ""
  if (( failed )); then
    echo "notification-gate: $failed of $checked block-changing commit(s) filed no notification" >&2
    exit 1
  fi
  echo "notification-gate: $checked block-changing commit(s), each with a notification ahead of it"
  exit 0
fi

if [[ -n "$SINCE" ]]; then
  base="$(git rev-parse --verify --quiet "$SINCE^{commit}" 2>/dev/null)" || base=""
  [[ -n "$base" ]] || { echo "notification-gate: --since '$SINCE' does not resolve to a commit" >&2; exit 2; }
  git merge-base --is-ancestor "$base" HEAD 2>/dev/null || {
    echo "notification-gate: --since ${base:0:12} is not an ancestor of HEAD — it does not bound this history" >&2; exit 2; }
  total="$(( $(git rev-list --count "$base..HEAD") ))"
  cands=()
  while IFS= read -r c; do cands+=("$c"); done < <(git log --format='%H' "$base..HEAD" -- "${FILES[@]}")
  checked=0; failed=0
  for c in ${cands[@]+"${cands[@]}"}; do
    changes_block "$c" || continue
    checked=$((checked+1))
    gate_one "$c"; rc=$?
    [[ $rc -eq 2 ]] && exit 2
    [[ $rc -eq 1 ]] && failed=$((failed+1))
  done
  if (( failed )); then
    echo "" >&2
    echo "notification-gate: $failed of $checked block-changing commit(s) since ${base:0:12} filed no notification" >&2
    echo "PLAN step 6: the gating artifact is committed before approval is sought." >&2
    exit 1
  fi
  if (( checked == 0 )); then
    echo "notification-gate: $total commit(s) since ${base:0:12}, none changes the methodology block — gate not engaged"
  else
    echo "notification-gate: $checked block-changing commit(s) since ${base:0:12}, each with a notification ahead of it"
  fi
  exit 0
fi

C="$(git rev-parse --verify "$REV" 2>/dev/null)" || {
  echo "notification-gate: cannot resolve '$REV'" >&2; exit 2; }
if ! changes_block "$C"; then
  echo "notification-gate: $(git rev-parse --short "$C") does not change the methodology block — gate not engaged"
  exit 0
fi
gate_one "$C"; rc=$?
[[ $rc -eq 2 ]] && exit 2
if [[ $rc -eq 1 ]]; then
  echo "" >&2
  echo "PLAN step 6: the gating artifact is committed before approval is sought." >&2
  echo "File the notification, commit it, then commit the methodology change." >&2
  exit 1
fi
exit 0
