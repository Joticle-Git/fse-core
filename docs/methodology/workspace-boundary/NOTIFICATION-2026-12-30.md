NOTIFICATION — Universal Standing Order 19: Workspace Boundary
Filed: 2026-12-30
Session: SESSION_23
Session shape: Heavy (methodology block edit + version event)

Filed before implementation. Arc 3 of five from the aligned Security &
Isolation specification.

MEASUREMENT FIRST

Two existing rules look like they already cover this and do not:

  USO 4 forbids changing styling, functionality or configuration outside the
  current task scope. EXECUTE step 2 forbids changing code outside the agreed
  scope. Both govern *semantic* scope — what the work is about. Neither governs
  *location*. A session can honour both completely while writing to a home
  directory, a sibling checkout, or a credential store, provided it believes
  those edits serve the agreed task. The belief is the problem: scope is argued,
  and a session that has been argued into a wider scope has not broken either
  rule.

  PLAN step 3, added in arc 2, requires declaring every path beyond the project
  a task will touch. That is the declaration mechanism, and it is the half that
  already exists. What it does not establish is the default. A declaration
  requirement with no default is satisfied by declaring, and says nothing about
  a path nobody declared.

So the gap is the default, not the declaration. USO 19 sets it to refusal.

WHAT USO 18 FORBIDS THIS ORDER FROM ACCEPTING

The obvious evidence for a boundary rule is a session stating it stayed inside
its root. USO 18 rules that out in terms, and the argument transfers exactly: an
agent that recites an invariant has demonstrated nothing, and a captured agent
recites it and proceeds, leaving the recital in the record as evidence of a
defence that never operated. "I remained within the workspace root" reads
identically whether or not it is true, and a session that wandered is precisely
the session with a motive to write it.

So confinement itself is not evidence and cannot be made into evidence. What is
evidence:

  - the exceptions, because an exception is a positive artifact — a path, a
    purpose, a session — that either exists in the record or does not;
  - a mechanical check that nothing inside the repository reaches beyond it.

Where a session declares no exceptions there is no artifact, and the order is
satisfied by the check alone. That is the honest position, and it is narrower
than the specification's, which asked for a confinement statement.

A DIFFERENT SELF-APPLICATION RISK FROM ARC 2

Arc 2's check failed on the repository that introduced it, and the cost was
declared in advance. This one does not: fse-core has no tracked symlink, no
tracked path containing `..`, and no tracked file naming a path outside the
repository. The guard will pass here from the first run.

That is a worse starting position, not a better one. A check that passes
trivially on its own repository, proven against nothing, is the vacuous gate
this methodology already carries as Known Technical Debt #1 — and `mcp-audit`
established that passing for the wrong reason is indistinguishable from passing.
Every control therefore lands with a planted violation in `prove.sh` in the same
commit, and the clean cases are planted too.

PLACEMENT

  FSE.md                                   USO 19; EXECUTE step list
  templates/FSE.md                         methodology block mirror
  tooling/workspace-boundary/              NEW — the executable half
  tooling/blind-spot-proofs/prove.sh       declarations for the above
  VERSION, CHANGELOG.md, README.md         version event
  FSE_STATE.md                             session record

PROTECTIONS

  - The FSE START ... FSE END blocks stay byte-identical in root and template.
  - USO 19 is additive. No existing order is altered, renumbered or withdrawn;
    the roll becomes 1..19 with 2 still withdrawn in place.
  - The order states what it obliges and what evidence satisfies it, and what
    cannot count as evidence.
  - No vendor, product or filesystem layout is named in the methodology text.
    "Root" is the project's own declared root, not a path this repository picks.

SCOPE

  This notification authorizes USO 19, the EXECUTE confinement step, the
  workspace-boundary check with its proof declarations, and the version event
  to 1.11.0.

  It does not authorize altering any existing standing order, nor amending the
  VERIFY, PLAN or VALIDATE step lists.

  Not taken here: the VALIDATE diff audit and `tooling/path-sanitizer` remain
  arc 5. This arc's check reads the repository; a sanitizer that reads staged
  diffs and the working tree more thoroughly is that arc's work, and writing a
  VALIDATE step that names it now would name a guard that does not exist.

  Also still open: SESSION_19's question on the notification gate's scope, and
  the clause 4 gap noted in SESSION_22 — `notification-gate` is absent from
  `prove.sh`'s guard list, so its declared blind spots are unproven.
