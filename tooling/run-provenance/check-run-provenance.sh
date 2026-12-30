#!/usr/bin/env bash
# ============================================================================
# check-run-provenance — USO 17
# ----------------------------------------------------------------------------
# USO 15 makes a session name the commit it was taken at. USO 17 makes it name
# the rest of the inputs: the model, the mode or effort, and whether the
# platform substituted either mid-session. This check enforces that the session
# record carries that line.
#
# It exists because the runtime moves. Automatic model switching is ordinary
# across vendors, a classifier or a rollout can swap a model mid-session, and a
# session's own identity line may continue naming the model it started as. A
# methodology that names its commit and not its runtime has named the cheaper
# half of the pair.
#
# Required in each session entry at or after the floor: a line carrying the
# marker, a model, and a substitution statement.
#
#   **Run:** model `<id>` · mode `<effort>` · substitution: none observed
#   **Run:** model `<id>` · mode `<effort>` · substitution: fell back to `<id>`
#   **Run:** model `<id>` · mode unknown · substitution: undetectable — no channel reports one
#
# Fails loudly rather than skipping: not a repo, an unreadable state file, no
# session entries, or no entries at or after the floor is an error, not a pass.
# A gate whose subject set is empty must not report green.
#
# Blind spot (USO 14). The first one is load-bearing and is the honest limit of
# the whole idea:
#   - [B1 unprovable: the runtime that would have to disagree with the record does
#     not exist inside a fixture] this reads the RECORD, never the runtime. It can enforce that a session
#     wrote down its model and whether it was substituted. It cannot verify the
#     claim. A session that records "no substitution" while it was in fact
#     swapped passes this check, and no check running inside that session could
#     do better, because the session is the thing being misinformed. USO 17
#     buys disclosure, not accuracy, and says so.
# It is further blind to:
#   - [B2] a run line whose markers are present but empty. Presence is checked, not
#     values, so `**Run:** model substitution:` satisfies it;
#   - [B3] a hierarchically numbered entry sitting alongside `### SESSION_NN` ones:
#     it is skipped without comment. A record where EVERY entry is hierarchical
#     is not blind - the subject set is empty and it exits 2;
#   - [B4] a second, contradictory run line in the same entry. Only the first is read;
#   - [B5] anything but the working tree.
# Two things are NOT blind spots, each checked rather than assumed: provenance
# written in prose without the marker FIRES, and so does a missing model or a
# missing substitution statement. Each blind form above is planted and run by
# tooling/blind-spot-proofs/prove.sh.
#
# Usage:  check-run-provenance.sh [--since N] [--file PATH]   (floor default 20)
# Exit:   0 every entry in scope names its run | 1 one does not | 2 cannot run
# ============================================================================
set -u

FLOOR=20; STATE_OVERRIDE=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --since) FLOOR="${2:-}"; shift 2 ;;
    --file)  STATE_OVERRIDE="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,46p' "$0"; exit 0 ;;
    *) echo "run-provenance: unknown arg: $1" >&2; exit 2 ;;
  esac
done
[[ "$FLOOR" =~ ^[0-9]+$ ]] || { echo "run-provenance: --since needs a whole number" >&2; exit 2; }

if [[ -n "$STATE_OVERRIDE" ]]; then
  STATE="$STATE_OVERRIDE"
else
  ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "run-provenance: not inside a git repository" >&2; exit 2; }
  STATE="$ROOT/FSE_STATE.md"
fi
[[ -r "$STATE" ]] || { echo "run-provenance: cannot read $STATE" >&2; exit 2; }

mapfile -t heads < <(grep -nE '^### SESSION_[0-9]+' "$STATE" | sed 's/\r$//')
if [[ ${#heads[@]} -eq 0 ]]; then
  echo "run-provenance: no '### SESSION_NN' entries found in $STATE" >&2
  echo "            the subject set is empty — refusing to report green" >&2
  exit 2
fi

total=$(wc -l < "$STATE")
inscope=0; missing=()
for i in "${!heads[@]}"; do
  line="${heads[$i]}"
  ln="${line%%:*}"
  id="$(sed -E 's/^[0-9]+:### (SESSION_[0-9]+).*/\1/' <<<"$line")"
  num="$(sed -E 's/^SESSION_0*([0-9]+)$/\1/' <<<"$id")"
  (( num < FLOOR )) && continue
  inscope=$((inscope+1))
  # the entry runs to the next session heading, or to the end of the file
  if (( i > 0 )); then end="${heads[$((i-1))]%%:*}"; else end="$total"; fi
  (( end <= ln )) && end="$total"
  body="$(sed -n "${ln},${end}p" "$STATE")"
  if ! grep -q '\*\*Run:\*\*' <<<"$body"; then
    missing+=("$id has no run line"); continue
  fi
  runline="$(grep -m1 '\*\*Run:\*\*' <<<"$body")"
  grep -qi 'model' <<<"$runline"        || { missing+=("$id run line names no model"); continue; }
  grep -qi 'substitution:' <<<"$runline" || { missing+=("$id run line makes no substitution statement"); continue; }
done

if (( inscope == 0 )); then
  echo "run-provenance: no session entry at or after SESSION_$FLOOR" >&2
  echo "            nothing in scope — refusing to report green" >&2
  exit 2
fi

if ((${#missing[@]})); then
  echo "run-provenance: ${#missing[@]} of $inscope entr(ies) in scope do not name their run" >&2
  for m in "${missing[@]}"; do echo "  FAIL: $m" >&2; done
  echo "" >&2
  echo "USO 17: name the model and mode the session ran under, and state whether the" >&2
  echo "platform substituted either — including that the session could not tell." >&2
  exit 1
fi

echo "run-provenance: $inscope entr(ies) at or after SESSION_$FLOOR, each naming its run"
exit 0
