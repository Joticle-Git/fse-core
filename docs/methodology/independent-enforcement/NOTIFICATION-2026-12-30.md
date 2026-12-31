NOTIFICATION — Independent Enforcement: Universal Standing Order 20, the gate roster, one entry point
Filed: 2026-12-30
Session: SESSION_26
Session shape: Heavy (methodology block edit + version event)

Filed before implementation. Arc 1 of eight in the Enterprise Assurance
programme. The programme exists because an external review of the published
Security & Isolation record graded its record-keeping high and the protection it
describes low, and was right on both counts.

THE FINDING, STATED AGAINST THIS REPOSITORY

Every guard fse-core ships is run by the session it constrains. The same session
can edit the guard, add itself to the exceptions file, and write the record that
says the run was green. That is diligence. It is not a control, because the
constrained party holds it.

Checked against the repository rather than conceded, as of commit 38b18d5:

  - No guard runs by itself. .git/hooks holds only samples and core.hooksPath is
    unset, so the secret scan the published record calls "the only hook-mounted
    guard" is not mounted in the clone releases are cut from.
  - There is no build server. The remote has no workflow.
  - The default branch is unprotected: no branch rule, no ruleset, no tag rule.
  - The platform's own secret scanning and push protection are switched off.
  - SESSION_26's own VERIFY ran eleven gates, typed from the previous session's
    list. The twelfth guard, secret-scan, was not among them and nothing noticed,
    because there is no list for a guard to be missing from.
  - The shipped onboarding prompt names no guard at all. An adopter's first
    session runs none of them.
  - Three guards and the prover use constructs stock macOS bash does not have
    (mapfile, GNU sed -i), and the secret scanner uses a fourth (lower-casing by
    parameter expansion). Whether they fail loudly there or pass on nothing has
    never been observed, because nothing has run them anywhere but one Windows
    machine.
  - The secret scanner needs roughly four minutes over this repository's tracked
    files on that machine — extrapolated in this session from three timed files,
    279 lines in 7.3 seconds, not measured end to end. It cannot be a gate as
    written, which is part of why it never became one.

The last three are the general case in miniature. A guard that has only ever run
on its author's machine has been shown to work there.

WHY A STANDING ORDER AND NOT AN AMENDMENT TO ORDER 14

USO 14 requires that a rule be an executable check and that the check be seen to
fail. It is silent on who runs the check, and deliberately leaves "gate wiring"
and "CI topology" to each project's binding layer. Both of those stay true. What
is missing is a different property: that the party a check constrains cannot be
the only party that runs it. That is a statement about where enforcement sits,
not about how a check is built, and folding it into order 14 would change the
meaning of an order adopters already conform to. A new order is additive; the
roll becomes 1..20 with 2 withdrawn in place.

Core still does not name a build system. The order states the property — outside
the session's reach, blocking integration — and the binding names the mechanism.

THE DESIGN, AND THE REASON FOR EACH PART

  One declared list. The project's checks are written down once, in a fenced
  `gates` block under a Gates section in the project layer of FSE.md. That is the
  binding layer order 14 already points at, so the foundation files stay three.
  The same list is read by the session and by the build server, because two lists
  drift and the one that drifts is never the one being watched.

  One entry point. tooling/gates/run-gates.sh runs the list. It validates the
  roster before it runs anything, so an unvalidated roster cannot be run, and it
  executes each command as words rather than through a shell — a roster line
  cannot be made to succeed by appending `|| true`, because no shell reads it.

  A guard for the list itself. tooling/gates/check-gates.sh fails when a script
  under tooling/ is on no line of the roster. This is the control that would have
  caught secret-scan's absence, and it is the root-cause repair for the phase 4
  gap: the onboarding prompt calls the entry point, so a guard added later cannot
  be left out of it by omission.

  A declared enforcement point. The roster names the file that defines the
  independent run. Where a project has none it says `none:` and why, in the same
  place — and every result is then reported as session-run. The declaration is
  not compliance. Undeclared absence fails; declared absence is loud. That is the
  same rule the methodology already applies to blind spots and to exceptions:
  what is forbidden is the unstated one.

  The build server, three ways. One workflow runs the entry point on Linux,
  macOS and Windows, with read-only permissions, full history, and every action
  pinned to a commit. A floating reference is not a pin; this repository already
  says so about connectors and should not make an exception for itself.

  The hook is preparation. An installer mounts a pre-push hook that calls the
  tracked scripts, and a check mode reports whether it is mounted. A hook lives
  in the clone, where the session can remove it, so it is cheaper failure at the
  desk and nothing more. It is rostered as a session-side gate and is not the
  evidence.

  The secret scan becomes a gate. It gains a mode that scans tracked content and
  a mode that scans history commit by commit. The second matters: the scanner
  reads the net difference of a pushed range today, so a secret added in one
  commit and removed in the next is in the pushed history and in no scan. That
  form is undeclared in its README, which makes it this arc's instance of the
  defect arc 5 found twice. It is fixed, not declared.

  Portability is in scope because the order makes it so. A check that binds only
  where it can run must run where the enforcement point is.

THE PHASE 4 WORK IS ABSORBED HERE

SESSION_26 was opened to finish phase 4 of the Security & Isolation
specification: wire the guards into the onboarding prompt, document the layer in
README.md, add security adoption fields to templates/FSE_DISCOVERY.md. All three
land in this arc, the first of them through the entry point rather than by naming
three guards by hand.

WHAT THIS ARC DOES NOT CLOSE, STATED RATHER THAN IMPLIED

  - A change that weakens a guard is run through the weakened guard. Independent
    execution does not protect the definition of a control. That is arc 2.
  - Whether the platform REQUIRES the run before a merge is a platform setting.
    No file in the repository can show it, and no fixture can plant it.
  - A session that holds its operator's credential is its operator, as far as
    every platform record can tell. Arc 2.
  - Nothing here bounds what a session does outside the repository. Arc 4.

THE PROGRAMME, SO A LATER SESSION CAN FIND ITS PLACE

  1. Independent Enforcement  — this arc.
  2. Control Integrity        — nobody approves their own change to a control,
                                and a session never does; exceptions carry an
                                owner, an approver and an expiry.
  3. Release Integrity        — immutable signed releases, pins that name a
                                commit, advisories for existing adopters.
  4. Containment and Audit    — limits enforced beneath the session, an activity
                                record it cannot rewrite.
  5. Read Surface and Data    — wider secret patterns backed by read-deny rules,
                                a connector audit that cannot report green on
                                what it did not read, data classification, an
                                exposure protocol.
  6. Accountability           — owned, rated, dated open items; a named release
                                approver; a mapping to recognised standards.
  7. Team Custody             — custody and the session record for concurrent
                                developers.
  8. Publication              — site, extension pins, and the security document
                                reissued with its errors corrected.

Each arc is its own version event, classified by the semver policy when it
lands. This notification authorizes arc 1 only.

PLACEMENT

  FSE.md                                   USO 20; VERIFY step 4; Session End
                                           step 1; fse-core's own Gates section
  templates/FSE.md                         methodology block mirror; Gates
                                           section in the project layer
  tooling/gates/                           NEW — check-gates.sh, run-gates.sh,
                                           install-hooks.sh
  tooling/secret-scan/pre-push.sh          tracked and history modes; per-commit
                                           range scan; portable
  tooling/*/ (fse-doctor, notification-    portability only: no change to what
    gate, run-provenance, counter-point)   any guard decides
  tooling/blind-spot-proofs/prove.sh       declarations for the new guard and
                                           the new scan forms; portable
  .github/workflows/fse-gates.yml          NEW — the independent run
  templates/ci/fse-gates.yml               NEW — the same, for adopters
  .gitattributes                           NEW — LF everywhere
  templates/ONBOARDING_PROMPT.md           runs the entry point; records the
                                           enforcement point or its absence
  templates/FSE_DISCOVERY.md               security adoption fields
  templates/.claude/settings.json          wording and one citation corrected
  README.md, CONTRIBUTING.md, SECURITY.md  the layer documented; statements that
                                           the repository ships no code corrected
  VERSION, CHANGELOG.md                    version event
  FSE_STATE.md                             session record

PROTECTIONS

  - The FSE START ... FSE END blocks stay byte-identical in root and template.
  - Additive. One order is added. None is altered, renumbered or withdrawn.
    VERIFY step 4 and Session End step 1 are reworded in place; no step is
    inserted and none renumbers.
  - The new guard lands with planted violations and clean cases in the same
    commit, and every blind form it declares is planted or marked unprovable
    with its reason.
  - Portability edits change no guard's decisions. Each edited guard is run
    before and after against the proofs, and the proofs must not move.
  - The secret scanner is compared before and after over the repository's
    tracked files, finding for finding. Any difference is reported, not absorbed.
  - No tag is cut by this session. Under the order this arc lands, a release is
    cut on a commit whose independent run is green, and that run cannot happen
    until the branch is pushed, which is the operator's act.
  - Platform settings are not changed by this session.

SCOPE

  This notification authorizes Universal Standing Order 20, the reworded VERIFY
  step 4 and Session End step 1, tooling/gates with its proof declarations, the
  secret-scan modes and its portability, portability edits to the other guards,
  the build-server workflow and its adopter template, the hook installer, the
  onboarding, discovery, README, CONTRIBUTING and SECURITY changes listed above,
  and the version event to 1.14.0.

  It does not authorize altering any existing standing order, adding a protocol
  step, changing what any existing guard decides, or changing a platform
  setting.

  Corrected in passing, because this arc edits the files they sit in and leaving
  a known false statement in a file being edited is a choice: the settings
  template and three other living documents call a deny list "deny-by-default",
  which it is not; and the template cites Universal Standing Order 1 for secret
  writes, where the credentials order is 7. Historical records that use either
  — changelog entries, filed notifications, session history — are not rewritten.
