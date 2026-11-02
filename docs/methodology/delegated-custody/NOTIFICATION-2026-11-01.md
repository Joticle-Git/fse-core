NOTIFICATION — Delegated custody and bounded session span
Filed: 2026-11-01
Session: SESSION_18
Session shape: Heavy (methodology block edit + version event)

Filed BEFORE implementation. SESSION_14 and SESSION_15 each authored their
implementation first and this artifact second, and SESSION_15 ruled that
Standing Order 2 should be encoded at a point on the session path a session
cannot pass. That encoding is not built yet; this arc honours the order by
hand in the meantime, because a third consecutive breach would retire the rule
by practice rather than by decision.

INTENT

Universal Standing Order 15 was written in September for a world with one
writer. It argues the failure case as "one operator with two windows is two
writers and one author." That framing has been overtaken, and the order is now
under-specified rather than wrong.

What changed, in the tooling the methodology runs on:

  - Subagents run in the background by default, and a forked subagent
    inherits the full conversation. Fork mode is on by default in interactive
    sessions.
  - Subagents spawn subagents, several levels deep.
  - Workflow scripts orchestrate many subagents from one session.
  - Sessions message one another directly.

A delegated worker that edits a file is a second writer carrying the same
author, the same branch and the same commit identity — precisely the collision
USO 15 describes, now arriving by default rather than by operator error. An
order that forbids it is unsatisfiable and will be ignored; an order silent on
it becomes ceremony. Neither outcome is acceptable for a rule this young.

The second half is the same argument from the other end. Long-horizon agent
runs — hours or days inside a single session — are now ordinary. Duration is
not itself the hazard. The hazard is that duration erases the checkpoints that
make work reviewable:

  - Every measurement taken at VERIFY goes stale, which is the exact failure
    USO 15's second obligation already names.
  - The PLAN approval gate degrades: a long run meets scope it could not have
    planned for, and either halts constantly or expands scope silently.
  - The Counter-Point Protocol caps attempts per change and nothing caps
    failures per session.
  - Custody is held for the whole span. This repository has a recorded
    instance: one claim was held 38 days. Nothing collided, but only because
    nothing else touched the record — luck, not design.

Both halves resolve to one principle, which is why they ship as one amendment:
**custody governs the accountable unit, not concurrency.** Work may fan out and
may run long; what may not happen is a write nobody is accountable for, or a
unit too large to review.

THE AMENDMENT

Two clauses added to USO 15. No existing clause is rewritten.

  1. Delegated custody. A session may delegate work to other agents. Reads
     delegate freely. A delegated writer does not take its own custody — it
     writes under the holder's claim, and the holder remains accountable for
     every write made under it. A delegated writer that cannot be attributed
     to a holding session is an unaccountable write.

  2. Bounded span. Custody is released at a reviewable unit of work, not at
     the end of the agent's stamina. A session whose output cannot be reviewed
     as one change has outgrown its claim and should have been several.
     Duration is not the measure; reviewability is.

Separately, a factual correction below the methodology block's authority: the
Tier 2 split trigger justifies itself on "context-window cost." At present
context sizes that justification is false. The trigger is kept; its stated
reason is corrected to the one that still holds — attention and token cost per
session, not fitting.

PLACEMENT

  FSE.md                                   USO 15 clauses; split-trigger reason
  templates/FSE.md                         methodology block mirror
  tooling/stale-claim/                     NEW — the executable half
  VERSION, CHANGELOG.md, README.md         version event
  FSE_STATE.md                             session record

PROTECTIONS

  - The FSE START ... FSE END blocks stay byte-identical in root and template,
    verified by tooling/block-parity after every edit.
  - No standing order is added, renumbered or withdrawn. The roll stays 1..16
    with 2 withdrawn in place. This amends USO 15 in place.
  - Each new clause states what it obliges and what evidence satisfies it.
  - The amendment lands satisfied by this repository in this arc, or it does
    not land. Under USO 14 a rule carried as prose is unenforced, so the span
    clause ships with an executable check that fails on a claim held past a
    threshold — the check that would have caught the 38-day hold. It is proven
    by observation before it is trusted, and its blind spots are declared and
    planted per USO 14 clause 4.
  - No holding name, codename, client or portfolio specific enters fse-core.

SCOPE

  This notification authorizes the two USO 15 clauses, the split-trigger
  rationale correction, the stale-claim check, and the version event.

  It does not authorize adding, renumbering or withdrawing any standing order.
  It does not authorize amending the PLAN, EXECUTE or VALIDATE step lists.

  Deliberately out of scope, each needing its own arc and its own evidence:
  an eval-discipline standing order; a rule on third-party tool and MCP
  provenance; declaring model and effort as reproducibility variables at
  VERIFY; and reopening the rule-classification question, which v1.4.0
  rejected as overhead and whose cost calculus has since changed. Naming them
  here is not scheduling them.
