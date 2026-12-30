#!/usr/bin/env bash
# ============================================================================
# check-counter-point — a session that did not close clean names the divergence
# ----------------------------------------------------------------------------
# Enforces the recording half of the Counter-Point Protocol's refusal and
# substitution triggers. Where a session declined part of an approved plan, or
# did something materially different from it, the record says what was approved,
# what happened instead, and that the operator decided.
#
# The marker is a `**Diverged:**` line in the session's history entry, in the
# same shape as run-provenance's `**Run:**`. A marker is used rather than prose
# matching because prose matching would make the gate an opinion about wording.
#
# WHAT THIS DELIBERATELY DOES NOT CLAIM
#
# It cannot detect an undeclared divergence, and no check reading this record
# could. The record is written by the session that diverged, and a session
# willing to substitute silently is willing to close itself `success` and write
# a clean entry. A gate claiming to catch that would report success while
# verifying nothing — the construction Universal Standing Order 18 names, and the
# reason arc 3 deleted a control it found unprovable.
#
# So this checks that a declared divergence is recorded properly. It does not
# and cannot check that every divergence was declared. That limit is the reason
# the triggers are addressed to the session's conduct rather than to this file.
#
# Blind spot (USO 14):
#   - [B1] a session that diverged and closed itself `success`. Invisible here, and
#     the largest gap in the check by a wide margin;
#   - [B2] a `**Diverged:**` line that is present, well-formed and false. The check
#     reads for the marker and for content after it; it cannot read for truth;
#     (A fourth form was declared here in the first draft — divergence recorded in
#     a commit message rather than the entry — and found to FIRE when tested in
#     SESSION_25. It is a loud direction, not a blindness: the check demands the
#     marker where it looks, and not finding it there is the finding.)
#   - [B4] any session at or before the grandfather threshold.
# A non-clean close with no marker, and a marker with nothing after it, are NOT
# blind spots: they are the findings, and they exit 1. Each blind form above is
# planted and run by tooling/blind-spot-proofs/prove.sh.
#
# Usage:  check-counter-point.sh [--root PATH] [--state FILE] [--from N]
# Exit:   0 every non-clean close names its divergence | 1 finding | 2 cannot run
# ============================================================================
set -u

ROOT=""; STATE=""; FROM=24
while [[ $# -gt 0 ]]; do
  case "$1" in
    --root)  ROOT="${2:-}"; shift 2 ;;
    --state) STATE="${2:-}"; shift 2 ;;
    --from)  FROM="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,40p' "$0"; exit 0 ;;
    *) echo "counter-point: unknown arg: $1" >&2; exit 2 ;;
  esac
done
if [[ -z "$STATE" ]]; then
  if [[ -z "$ROOT" ]]; then
    ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
      echo "counter-point: not inside a git repository and no --state given" >&2; exit 2; }
  fi
  STATE="$ROOT/FSE_STATE.md"
fi
[[ -r "$STATE" ]] || { echo "counter-point: cannot read $STATE" >&2; exit 2; }
[[ "$FROM" =~ ^[0-9]+$ ]] || { echo "counter-point: --from must be a number: $FROM" >&2; exit 2; }

# Status is located by vocabulary, not by column index. An early draft took the
# second-to-last pipe field and got the report column, so every row read as a
# non-clean close and the control fired on all of them — which, tested only
# against violations, is indistinguishable from working.
CLEAN_RE='^(success|in progress)$'
KNOWN_RE='^(success|partial|reverted|failed|stood down|in progress)$'

status_of() {                      # $1 = table row
  local f s
  while IFS= read -r f; do
    s="$(printf '%s' "$f" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | tr '[:upper:]' '[:lower:]')"
    if [[ "$s" =~ $KNOWN_RE ]]; then printf '%s' "$s"; return 0; fi
  done < <( printf '%s' "$1" | tr '|' '\n' )
  return 1
}

rows=0; checked=0; findings=()

while IFS= read -r line; do
  line="${line%$'\r'}"
  [[ "$line" == \|\ SESSION_* ]] || continue
  rows=$((rows+1))

  id="$(printf '%s' "$line" | awk -F'|' '{gsub(/ /,"",$2); print $2}')"
  num="${id#SESSION_}"
  [[ "$num" =~ ^[0-9]+$ ]] || continue
  (( 10#$num >= 10#$FROM )) || continue

  status="$(status_of "$line")" || {
    findings+=("$id carries no recognizable status — the row says none of: success, partial, reverted, failed, stood down")
    continue; }
  [[ "$status" =~ $CLEAN_RE ]] && continue

  checked=$((checked+1))

  # the session's own history entry: from its heading to the next heading
  entry="$(awk -v id="$id" '
    $0 ~ "^### " id " " { inside=1; next }
    inside && /^### SESSION_/ { exit }
    inside { print }
  ' "$STATE")"

  if [[ -z "$entry" ]]; then
    findings+=("$id closed \"$status\" and has no Session History entry")
    continue
  fi
  marker="$(printf '%s\n' "$entry" | grep -m1 -E '^\*\*Diverged:\*\*')" || marker=""
  if [[ -z "$marker" ]]; then
    findings+=("$id closed \"$status\" without a **Diverged:** line naming what was approved and what happened instead")
    continue
  fi
  body="${marker#\*\*Diverged:\*\*}"
  body="${body#"${body%%[![:space:]]*}"}"
  if [[ "${#body}" -lt 12 ]]; then
    findings+=("$id has a **Diverged:** line with nothing after it")
  fi
done < "$STATE"

if (( rows == 0 )); then
  echo "counter-point: no session rows found in $STATE — refusing to report green" >&2
  exit 2
fi

if ((${#findings[@]})); then
  echo "counter-point: ${#findings[@]} session(s) closed without naming the divergence" >&2
  for f in "${findings[@]}"; do echo "  FAIL: $f" >&2; done
  echo "" >&2
  echo "Counter-Point triggers 2 and 3: the evidence is the divergence recorded — what was" >&2
  echo "approved, what happened instead, and that the operator decided. Add a **Diverged:**" >&2
  echo "line to the session's history entry." >&2
  exit 1
fi

if (( checked == 0 )); then
  echo "counter-point: $rows row(s) checked at or after SESSION_$FROM, none closed outside clean — nothing to name"
else
  echo "counter-point: $rows row(s) checked, $checked non-clean close(s) at or after SESSION_$FROM, each naming its divergence"
fi
exit 0
