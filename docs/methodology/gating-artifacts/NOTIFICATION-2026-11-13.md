NOTIFICATION — The gating artifact becomes a PLAN step
Filed: 2026-11-13
Session: SESSION_19
Session shape: Heavy (methodology block edit + version event)

Filed BEFORE implementation, as the rule it encodes requires. This arc exists
because that rule has been breached by two of the four sessions that faced it,
and honoured in the other two only by remembering to.

INTENT

Project-Specific Standing Order 2 requires a notification artifact authored and
committed before any methodology change. Its record under its own authors:

  SESSION_14  breached — implementation authored first, notification second
  SESSION_15  breached — the same way, within the hour of recording the first
  SESSION_18  honoured — by hand, by deciding to
  SESSION_19  honoured — by hand, by deciding to (this arc)

SESSION_15 ruled the cause rather than the instance: the order sits in prose,
off the session path, and every instruction sequence naturally begins with the
work. It ruled to encode the order at a point a session cannot pass, the way
the custody claim sits at VERIFY step 7. That ruling has itself now waited two
sessions, which is the same failure one level up.

THE AMENDMENT

The PLAN phase gains a step, placed after the file list exists and before
approval is sought:

  File any artifact this project requires before this class of change may be
  implemented. The file list determines whether one is required; where it is,
  the artifact is committed before approval is sought, and the plan is not
  approvable without it.

The step is universal, and deliberately not about notifications. Projects
gate changes behind different artifacts — an architecture decision record, a
design record, a change request, a migration plan. FSE had no hook for any of
them, so each project enforced its own by memory. fse-core's notification
becomes one instance of a general step rather than a special case smuggled into
a universal phase.

For projects that gate nothing, the step costs one reading and resolves to
nothing. That is the correct price for a step that exists to catch the case
where the artifact is the whole point.

fse-core's own Standing Order 2 is restated to name the step and the check,
rather than restating the obligation a third time in its own words.

WHY A STEP AND NOT A STANDING ORDER

A standing order already exists and is already breached. The defect is not that
the obligation is unstated — it is stated twice, in Standing Order 2 and in the
Extension convention bullet. The defect is that nothing in the sequence a
session actually follows mentions it. Adding a seventeenth standing order would
restate the obligation in a third place and change nothing about when a session
meets it.

PLACEMENT

  FSE.md                                   PLAN step; Standing Order 2 restated
  templates/FSE.md                         methodology block mirror
  tooling/notification-gate/               NEW — the executable half
  VERSION, CHANGELOG.md, README.md         version event
  FSE_STATE.md                             session record

PROTECTIONS

  - The FSE START ... FSE END blocks stay byte-identical in root and template.
  - No standing order is added, renumbered or withdrawn. The roll stays 1..16
    with 2 withdrawn in place.
  - The amendment lands satisfied by this repository in this arc. Under USO 14
    a rule carried as prose is unenforced, and this arc exists precisely
    because that was true of the rule being encoded, so the step ships with a
    check that fails a methodology-block commit with no notification committed
    ahead of it. It is proven by replaying the two real historical breaches,
    and its blind spots are declared and planted per USO 14 clause 4.
  - One blind spot is load-bearing and is stated here as well as in the guard:
    git records commit order, not authoring order. The check can prove a
    notification was committed first. It cannot prove it was written first.
    SESSION_14 and SESSION_15 both preserved commit order while breaching
    authoring order, so the check would have passed both. It closes the half
    that is mechanically knowable and says so rather than implying more.

SCOPE

  This notification authorizes the PLAN step, the restatement of fse-core's
  Standing Order 2, the notification-gate check, and the version event.

  It does not authorize adding, renumbering or withdrawing any standing order,
  and does not authorize amending the VERIFY, EXECUTE or VALIDATE step lists.

  Still out of scope and still unscheduled, carried from SESSION_18: an
  eval-discipline standing order; third-party tool and MCP provenance;
  declaring model and effort as reproducibility variables at VERIFY; and
  reopening the rule-classification question.
