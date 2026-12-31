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

`--from N` names the first session held to the rule, and defaults to 1: every
session. A project that adopted the triggers partway through its history names
the session it adopted them at, on its gate roster, where the excusal is stated
and reviewed. Retro-fitting a marker onto closed history would be editing the
record to suit a check, which is backwards — and a threshold nobody wrote down
is the same excusal with no one answerable for it. Until SESSION_26 the default
was this repository's own adoption point, which every other project then
inherited without having chosen it.

The outcome words are the methodology's own, from Session End: `success`,
`partial`, `reverted`, `stood down`, and `in progress` for a claim still open. A
row reading anything else — `failed` included — carries no recognized outcome
and is a finding. `tooling/stale-claim` reads the same row with the same words.

An entry is its heading and everything down to the next heading of level three
or above. A marker under a later heading belongs to whatever that heading is.

A floor that leaves no row in scope is exit 2, not a pass, and so is a record
whose only rows carry identifiers this guard does not read. The closing line
says how many rows were in scope, and how many were not read and why:

```
counter-point: 3 row(s) in scope from SESSION_24, none closed outside clean — nothing to name (not read: 23 before the floor)
```

Through 1.13.1 the closing line counted every row in the file and reported that
number as rows checked at or after the floor. Given a floor above every session
it read nothing, reported them all checked, and exited 0.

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
- **Any session before the threshold given as `--from`.** The closing line says
  how many rows that was.
- **A row whose identifier is not `SESSION_` and a plain number.** The
  methodology permits hierarchical identifiers; this reads the flat ones. A
  hierarchical row is counted in the closing line and is not checked.

A non-clean close with no marker, a marker with nothing after it, a non-clean
close with no history entry, and a row carrying no recognized outcome are **not**
blind spots: they are the findings, and they exit 1. Nor is a divergence
recorded somewhere other than the session's own entry — a commit message, a
separate report. That was declared blind in the first draft and found to fire
when tested: the check demands the marker where it looks, and not finding it
there is the finding.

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
