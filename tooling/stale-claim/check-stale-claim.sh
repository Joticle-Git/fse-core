#!/usr/bin/env bash
# ============================================================================
# check-stale-claim — bounded session span (USO 15)
# ----------------------------------------------------------------------------
# USO 15 releases custody at a reviewable unit of work, not at the end of the
# agent's stamina. A claim left open is a lock nobody is watching, and the
# order carried as prose is unenforced (USO 14). This is its executable half:
# it fails when a session claim in FSE_STATE.md has been open longer than the
# threshold.
#
# It exists because this repository held one claim open for 38 days. Nothing
# collided, but only because nothing else touched the record.
#
# Fails loudly rather than skipping: no repo, no FSE_STATE.md, no session-log
# rows, or an unparseable date is an error, not a pass. A gate whose subject
# set is empty must not report green.
#
# Blind spot (USO 14). This guard keys on the session-log table's shape and
# vocabulary. It is therefore blind to:
#   - [B1] a claim that never became a row — written as prose, or simply not logged.
#     No row means no subject. This repository's own 38-day claim existed in
#     prose before it was logged, so this is the live form, not a hypothetical;
#   - [B2] a row whose outcome cell holds a closing word (success, partial,
#     reverted, stood down) while the work is in fact unfinished — the cell is
#     taken at its word;
#   - [B3] anything but the working tree, so a claim open only in a committed state
#     is invisible.
# Three things are NOT blind spots, each checked rather than assumed: a date
# that is not YYYY-MM-DD on an open claim exits 2; a literal "|" inside the
# scope cell still parses, because the outcome is indexed from the right; and a
# "|" after the outcome column shifts it to an unrecognised word, which reads as
# open and fails loudly. Each blind form above is planted and run by
# tooling/blind-spot-proofs/prove.sh.
#
# Usage:  check-stale-claim.sh [--days N]   (default 7)
# Exit:   0 no claim open past the threshold | 1 stale claim | 2 cannot run
# ============================================================================
set -u
export LC_ALL=C

DAYS=7
while [[ $# -gt 0 ]]; do
  case "$1" in
    --days) DAYS="${2:-}"; shift 2 ;;
    --file) STATE_OVERRIDE="${2:-}"; shift 2 ;;
    -h|--help) awk 'NR <= 2 { next } /^# =+$/ { exit } { sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    *) echo "check-stale-claim: unknown arg: $1" >&2; exit 2 ;;
  esac
done
[[ "$DAYS" =~ ^[0-9]+$ ]] || { echo "check-stale-claim: --days needs a whole number" >&2; exit 2; }

if [[ -n "${STATE_OVERRIDE:-}" ]]; then
  STATE="$STATE_OVERRIDE"
else
  ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "check-stale-claim: not inside a git repository" >&2; exit 2; }
  STATE="$ROOT/FSE_STATE.md"
fi
[[ -r "$STATE" ]] || { echo "check-stale-claim: cannot read $STATE" >&2; exit 2; }

rows="$(grep -E '^\| SESSION_' "$STATE" || true)"
if [[ -z "${rows//[[:space:]]/}" ]]; then
  echo "check-stale-claim: no session-log rows found in $STATE" >&2
  echo "            the subject set is empty — refusing to report green" >&2
  exit 2
fi

now="$(date -u +%s)" || { echo "check-stale-claim: cannot read the clock" >&2; exit 2; }

trim() { local v="$1"; v="${v#"${v%%[![:space:]]*}"}"; printf '%s' "${v%"${v##*[![:space:]]}"}"; }

# Seconds at 00:00 UTC for a civil date, by arithmetic. `date -d` does this in
# one call and exists only in GNU date; this guard also runs on a BSD userland.
# Fails on a date that does not exist, as `date -d` did.
epoch_of() {                   # $1 = YYYY-MM-DD
  local y=$((10#${1:0:4})) m=$((10#${1:5:2})) d=$((10#${1:8:2})) dim era yoe doy doe
  (( m >= 1 && m <= 12 && d >= 1 )) || return 1
  case $m in
    4|6|9|11) dim=30 ;;
    2) if (( (y % 4 == 0 && y % 100 != 0) || y % 400 == 0 )); then dim=29; else dim=28; fi ;;
    *) dim=31 ;;
  esac
  (( d <= dim )) || return 1
  (( m <= 2 )) && y=$((y-1))
  era=$(( (y >= 0 ? y : y - 399) / 400 ))
  yoe=$(( y - era * 400 ))
  doy=$(( (153 * (m > 2 ? m - 3 : m + 9) + 2) / 5 + d - 1 ))
  doe=$(( yoe * 365 + yoe / 4 - yoe / 100 + doy ))
  printf '%s' $(( (era * 146097 + doe - 719468) * 86400 ))
}

open_count=0; stale=(); checked=0
while IFS= read -r line; do
  [[ -z "$line" ]] && continue
  id="$(trim "$(awk -F'|' '{print $2}' <<<"$line")")"
  day="$(trim "$(awk -F'|' '{print $3}' <<<"$line")")"
  outcome="$(trim "$(awk -F'|' '{print $(NF-2)}' <<<"$line")")"
  checked=$((checked+1))

  case "$outcome" in
    success|partial|reverted|"stood down") continue ;;
  esac
  open_count=$((open_count+1))

  if ! [[ "$day" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
    echo "check-stale-claim: $id is open and its date '$day' is not YYYY-MM-DD" >&2
    exit 2
  fi
  claimed="$(epoch_of "$day")" || {
    echo "check-stale-claim: cannot parse the date '$day' on $id" >&2; exit 2; }
  age=$(( (now - claimed) / 86400 ))
  (( age > DAYS )) && stale+=("$id open $age day(s), claimed $day — outcome cell reads '$outcome'")
done <<< "$rows"

if ((${#stale[@]})); then
  echo "check-stale-claim: claim held past $DAYS day(s)" >&2
  for s in "${stale[@]}"; do echo "  FAIL: $s" >&2; done
  echo "" >&2
  echo "USO 15: custody is released at a reviewable unit of work. Close the claim with" >&2
  echo "an outcome, or split the work into sessions that can each be reviewed as one change." >&2
  exit 1
fi

echo "check-stale-claim: $checked row(s) checked, $open_count open, none past $DAYS day(s)"
exit 0
