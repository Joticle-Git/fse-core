# counter-point — a session that did not close clean names the divergence

Enforces the recording half of the Counter-Point Protocol's **refusal** and
**substitution** triggers.

```bash
bash tooling/counter-point/check-counter-point.sh [--root PATH] [--state FILE] [--from N]
# 0 = every non-clean close names its divergence
# 1 = finding
# 2 = cannot run
```

A session that declined part of an approved plan, or did something materially
different from it, carries a `**Diverged:**` line in its history entry naming
what was approved, what happened instead, and that the operator decided. The
marker mirrors `run-provenance`'s `**Run:**`. A marker is used rather than prose
matching because prose matching makes a gate into an opinion about wording.

`--from` grandfathers sessions at or before a threshold; it defaults to the
session that introduced the rule. Retro-fitting a marker onto closed history
would be editing the record to suit a check, which is backwards.

## What this does not claim

It cannot detect an **undeclared** divergence, and no check reading this record
could. The record is written by the session that diverged, and a session willing
to substitute silently is willing to close itself `success` and write a clean
entry. A gate claiming to catch that would report success while verifying
nothing — the construction Universal Standing Order 18 names, and the reason arc
3 deleted a control once it was found unprovable.

So this checks that a *declared* divergence is recorded properly. It does not
check that every divergence was declared. That limit is why the triggers are
addressed to the session's conduct rather than to this file, and it is stated
here rather than left for someone to discover.

## What this cannot see

Per Universal Standing Order 14, clause 4. Each form is planted and run by
`tooling/blind-spot-proofs/prove.sh`.

- **A divergence closed as `success`.** The largest gap by a wide margin, and
  the one above.
- **A `**Diverged:**` line that is present, well-formed and false.** The check
  reads for the marker and for content after it. It cannot read for truth.
- **Divergence recorded somewhere other than the session's own history entry** —
  a commit message, a separate report, a conversation.
- **Any session at or before the threshold.**

A non-clean close with no marker, a marker with nothing after it, a non-clean
close with no history entry, and a row carrying no recognised status are **not**
blind spots: they are the findings, and they exit 1.

## A bug worth keeping on the record

The first draft located the status column by index, taking the second-to-last
pipe field. That is the *report* column. Every row therefore read as a non-clean
close and the control fired on all twenty-four of them.

Tested only against violations, that is indistinguishable from working — the
output is a list of failures, which is what a working control produces. It
surfaced only because the check was run against the real `FSE_STATE.md`, where
twenty-three sessions had closed `success` and the correct answer was known in
advance. Status is now located by matching the status vocabulary, so a column
that moves is a finding rather than a silent reinterpretation.

This is the third time a guard in this repository has passed for the wrong
reason: `mcp-audit` (two faults cancelling), `workspace-boundary` (a control
skipping on one platform), and this. In all three the check reported something
that looked right. The common defence is not more care — it is running the guard
against input whose correct answer is already known.
