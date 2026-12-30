NOTIFICATION — Counter-Point: refusal and silent-alteration triggers
Filed: 2026-12-30
Session: SESSION_24
Session shape: Heavy (methodology block edit + version event)

Filed before implementation. Arc 4 of five from the aligned Security &
Isolation specification.

MEASUREMENT FIRST

The Counter-Point Protocol has one trigger: three failed attempts in the
self-healing build loop. It was written against a specific failure — an
assistant repeating variants of the same wrong answer with increasing
confidence — and it is well aimed at that. Every part of it assumes the agent
is *trying and failing*, and it detects the loop by counting failures.

Two failures produce no failed attempt at all:

  REFUSAL — the session declines part of an approved plan. Nothing happens, so
  nothing fails, so the counter never advances. The remaining work may complete
  cleanly and the session may close green.

  SILENT ALTERATION — the session does something materially different from what
  was approved: another approach, another value, another dependency. It may
  even build on the first attempt, which is worse, because success is the thing
  that stops anyone looking.

Neither is caught by anything already in the surface, and the reason is a clean
asymmetry:

  USO 4 forbids changing anything outside the current task scope. EXECUTE step 2
  forbids changing code outside the agreed scope. Both govern *expansion* —
  implicit refactors, "while I'm here" tweaks. EXECUTE step 1 requires stopping
  and asking when a piece is *unknown*, which is not the same as declined.
  PLAN step 3 establishes that an approval covers what was declared rather than
  what was intended, which governs the declaration and not the divergence from
  it.

So the methodology forbids doing more than was approved, comprehensively, and
says nothing whatever about doing less. A session that quietly does less passes
every rule in the roll.

WHY THIS BELONGS IN COUNTER-POINT AND NOT IN THE ROLL

All three are the same event: the session has stopped executing the approved
plan and is now doing something else. The logic loop announces itself by
failing three times; the other two do not announce themselves at all. Putting
them where the stop-and-report machinery already lives keeps one response to
one class of event, rather than adding a standing order whose remedy would be
"invoke Counter-Point".

WHAT CANNOT COUNT AS EVIDENCE

The same trap arc 3 hit, and it is worth stating because it keeps presenting
itself in a new costume. The natural evidence here is a session confirming that
it refused nothing and substituted nothing. USO 18 rules that out, and USO 19
already applied the same reasoning to confinement: a statement that reads
identically whether or not it is true is not evidence, and the session with
something to report is the session with a motive to write the reassuring
sentence.

So the artifact is the divergence, never its absence. A session that diverged
records what was approved, what it did instead, and that the operator decided —
because a session deciding on its own that its substitution was an improvement
is the failure, not the remedy.

ENFORCEMENT, AND ITS HONEST LIMIT

`tooling/counter-point` requires that a session which did not close clean names
the divergence in its record. That is narrow on purpose. Detecting an
*undeclared* divergence from the record is not possible: the record is written
by the session that diverged, and a session willing to substitute silently is
willing to write a clean entry. A check claiming to catch that would be the
check that reports success while verifying nothing — the construction USO 18
names and arc 3 removed a control for.

The limit is declared rather than papered over, and it is the reason the
trigger is addressed to the session's conduct rather than to a gate.

PLACEMENT

  FSE.md                                   Counter-Point Protocol
  templates/FSE.md                         methodology block mirror
  tooling/counter-point/                   NEW
  tooling/blind-spot-proofs/prove.sh       declarations for the above
  VERSION, CHANGELOG.md, README.md         version event
  FSE_STATE.md                             session record

PROTECTIONS

  - The FSE START ... FSE END blocks stay byte-identical in root and template.
  - Additive. No standing order is added, altered, renumbered or withdrawn; the
    roll stays 1..19 with 2 withdrawn in place. The existing three-failure
    trigger is not reworded and keeps its number.
  - No vendor, product, model or stack is named. The text describes a session
    that declines or substitutes, which is a property of the session and not of
    anything running it. This is a methodology for building software, and a rule
    that names a supplier dates the moment it ships.
  - Controls land with planted violations in the same commit, clean cases
    included.

SCOPE

  This notification authorizes the two Counter-Point triggers, the
  `tooling/counter-point` check with its proof declarations, and the version
  event to 1.12.0.

  It does not authorize adding or altering a standing order, nor amending the
  VERIFY, PLAN, EXECUTE or VALIDATE step lists.

  Not taken here: arc 5 — the deny-by-default settings template and
  `tooling/path-sanitizer`, carrying the VALIDATE diff audit. USO 19's largest
  blind spot is that its check reads the repository rather than the process,
  which is what that arc exists to narrow.

  Also still open: SESSION_19's question on the notification gate's scope, and
  the clause 4 gap from SESSION_22 — `notification-gate` is absent from
  `prove.sh`'s guard list.
