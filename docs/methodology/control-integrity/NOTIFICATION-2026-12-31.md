NOTIFICATION — Control Integrity, first part: the last release, held against the change
Filed: 2026-12-31
Session: SESSION_27
Session shape: Medium (a new guard on both rosters + version event; no methodology block edit)

Filed before implementation. Arc 2 of eight in the Enterprise Assurance
programme, and the first of that arc's two parts. The second part needs a
decision that is the operator's and has not been made. This notification says
which part is which, and why the first can be built without the second.

THE FINDING, STATED AGAINST THIS REPOSITORY

Universal Standing Order 20 ends by saying what it does not do: independent
execution does not protect the checks themselves, because a change that weakens
a guard is run through the weakened guard. Release 1.14.0 says so in the order,
in this repository's Gates section and in its record of open items, and closes
it in none of them.

Read from the repository as of commit 05bc525:

  - A guard's proofs travel with the guard. tooling/blind-spot-proofs/prove.sh
    is run from the tree being checked, so a change that narrows a guard and
    edits its proofs to match is checked by the edited proofs. Nothing on the
    roster holds a guard to what it was shown to catch before the change.
  - The roster is read from the tree being checked. A change that removes a
    guard together with its roster line, or switches a gate off with a
    sentence, is held against the list it leaves behind.
    tooling/gates/check-gates.sh declares both as forms it cannot see.
  - SESSION_26 ran the proofs released with 1.13.1 against its changed guards
    by hand, once. 88 of their 94 declarations held, and the six that did not
    were each a guard that had become stricter. Nothing does that on every
    change.
  - SESSION_26 also weakened a guard without listing it. Its rewrite of the
    boundary guard passed over a script holding a NUL byte, which the released
    guard reported. Every proof passed and the change was committed, at
    a1de952. The session that weakened the guard was the one running it, and it
    found the fault later while reasoning about something else.

The fourth item is the case this arc exists for. It is also, stated plainly
below, a case this first part does not catch.

WHAT THE ARC IS, AND WHY IT HAS TWO PARTS

The programme describes arc 2 in two sentences: nobody approves their own
change to a guard, an exception or the methodology, and a session never does;
exceptions carry an owner, an approver and an expiry.

Both sentences are about approval, and approval means something only where the
approver is an identity the author cannot assume. Today a session acts as its
operator on every record the platform keeps: one account, one credential, one
name on the commit. Whether a session is given an identity of its own, or
approval is bound to something a session cannot hold, is the operator's to
decide. SESSION_26's record says so in these words: this arc needs a decision
before it has a plan. That is still true of the approval half, and nothing here
builds it.

There is a part that needs no such decision, because it involves nobody's
judgment. A release is a fixed thing: the guards as they stood, the proofs that
were confirmed against them, and the roster that listed them. A change either
still satisfies what the release proved and listed, or it does not, and a
machine can say which. That is this part.

THE DESIGN, AND THE REASON FOR EACH PART

  The release is the reference. The base is the newest tag in the change's
  history that does not sit on the change itself. It is taken from the history
  and not written on the roster, because a base written down is a floor
  somebody has to remember to move, and a control added after it would be held
  by nothing.

  The released proofs are run twice. Once against the guards released with
  them, and once against the guards as the change leaves them, in the same
  place, at the same time. The first run is the control: a released proof that
  no longer passes against its own release — a date that has moved on, a tool
  that behaves differently on this system — shows nothing about the change,
  and the guard refuses instead of reporting it. The proofs are taken from the
  release and from nowhere else, which is the point: the change cannot edit
  them.

  The two runs are compared declaration by declaration. A declaration the
  release confirmed and the change does not is a difference, and the
  declaration's own kind says which way it points. A blind form that is now
  caught, or a clean case that is now refused, is a guard that became
  stricter: it is listed and is not a finding. Anything else — a control that
  no longer fires, a refusal that no longer happens, proofs that can no longer
  be run at all — is a finding.

  The released roster is held the same way. Every line the release ran is
  still on the roster, running the same script with the same arguments on at
  least the same sides, and the entry point and the enforcement definition are
  the ones the release named. The guard cannot tell a floor raised from a
  check added, so it does not try: a released line that changed is a finding
  until someone says why.

  A waiver is a line with a reason, in a file the project owns. It names
  exactly one thing the release held, and it stops meaning anything at the
  next release, when the base moves and the thing it names is no longer there
  to be waived. A waiver that names nothing in force is a finding, so the file
  cannot accumulate. A waiver has no approver. Neither has any other exception
  this methodology grants today, and the second part of this arc is where all
  of them get one. Nothing weaker than what already exists is introduced.

  A project with no release says so on its roster line. The guard refuses when
  the history holds no release, as the notification gate does. A project that
  has not yet cut one writes --until-first-release on the line; the guard then
  passes, says in its closing line that nothing is held, and starts holding at
  the first tag without anyone having to remember to switch it on.

WHY NO CHANGE TO THE METHODOLOGY BLOCK

Universal Standing Order 14 already says an enforcement artifact is itself
verified, and is observed failing on a known violation before it is trusted to
pass. A changed guard is an enforcement artifact about to be trusted. The
released proofs are known violations it was observed failing on. This part
makes that observation happen again at every change, with proofs the change
does not hold.

An order named Control Integrity would say who may change a control and who
approves it. That wording belongs with the approval half, and every clause of
the methodology block so far has been approved by the operator before it was
written. This session was not given that approval and does not write the
clause.

WHAT THIS PART DOES NOT CLOSE, STATED RATHER THAN IMPLIED

  - It holds what the release proved, not everything the released guard did.
    The weakening committed at a1de952 is of exactly this form. No released
    proof planted a script holding a NUL byte, so the released proofs pass
    against the weakened guard and this check would not have reported it. A
    guard's unproven behaviour is protected by nothing but a reader.
  - It is a script in the tree it checks. A change that replaces the ratchet is
    run through the replacement, as with every other guard. What protects the
    definition of a control in the end is that somebody other than its author
    approves the change at a point the author cannot alter. That is the second
    part.
  - The base is a tag, and the tags are believed. Whoever can create a tag can
    move the base onto a commit that already carries the weakening; whoever can
    delete one can remove it. Restricting that is a platform rule today and a
    signature in arc 3.
  - A waiver is written by whoever makes the change. It is visible, it carries
    a reason, and it lapses. It is not approved.
  - A proof is taken at its word. One that passed for the wrong reason at the
    release passes for the same reason here.
  - Nothing in this part has run on Linux, on macOS or under bash 3.2, in
    common with everything in 1.14.0.

THE SECOND PART, SO A LATER SESSION CAN FIND ITS PLACE

Not built here, and not designed here beyond what follows from the programme:

  - which paths are controls, and a check that the platform's ownership file
    covers every one of them
  - one register for every exception a project grants — a boundary exception,
    a suppressed line, a gate switched off, a bound on a gate, a ratchet waiver
    — each with an owner, an approver who is not the owner, the date it was
    granted and the date it lapses
  - the evidence that an approval was given by the approver: a platform review
    by an identity that is not the author's, or a signature made with a key a
    session cannot use. Which, and under what identity sessions act, is the
    decision this part waits for.

The exceptions in force in this repository when that part begins, none of them
with a recorded approver: one entry in .fse-boundary, four in the list shipped
with the guards, twenty lines the secret scan counts as suppressed by an
fse-allow annotation, one gate switched off on the roster and four bounds on
it. Counted by SESSION_26 at 05bc525.

PLACEMENT

  - tooling/control-ratchet/check-control-ratchet.sh, with a README beside it.
    One guard, both halves: the released proofs and the released roster.
  - A gate line on this repository's roster, both sides, and on the roster
    published in templates/FSE.md, at the enforcement point and with
    --until-first-release.
  - A section of proofs in tooling/blind-spot-proofs/prove.sh: the guard is
    shown to fire on a guard weakened together with its proofs, on a guard
    removed, on a gate switched off, narrowed or re-argued, and each form it
    declares it cannot see is planted and run.
  - The project layer of FSE.md and of templates/FSE.md, below the methodology
    block: the Gates section says what the ratchet holds and what it does not.
  - .fse-ratchet at a project's root, where one is needed. This repository
    needs none: held against 1.13.1, nothing it proved has stopped firing.

PROTECTIONS

  - The methodology block is not edited. block-parity stays byte-identical.
  - No existing guard's decisions change. If writing this one shows that an
    existing guard must change, that is filed as an addendum before it is done.
  - The guard reads the repository and writes only beneath the system's
    temporary directory, where it builds two throwaway copies and removes them
    on exit. It reaches no network.
  - Nothing is pushed and no tag is cut by a session.

SCOPE

Created:
  docs/methodology/control-integrity/NOTIFICATION-2026-12-31.md (this file)
  tooling/control-ratchet/check-control-ratchet.sh
  tooling/control-ratchet/README.md

Modified:
  FSE.md                       project layer only: the roster, the Gates section
  templates/FSE.md             project layer only: the published roster, the Gates section
  tooling/blind-spot-proofs/prove.sh
  tooling/gates/README.md
  tooling/gates/check-gates.sh           the text of two declared forms, which
                                         now name the guard that holds them
  tooling/declaration-coverage/README.md what a proof script prints, since the
                                         ratchet reads it
  CONTRIBUTING.md  README.md  CHANGELOG.md  VERSION
  FSE_STATE.md  FSE_DISCOVERY.md

Version: 1.14.0 to 1.15.0. A guard added to the published roster is an additive
rule for a project that carries the guards.

PROVENANCE, AND WHAT WAS NOT APPROVED

Universal Standing Order 12. The arc's purpose is Directed: the operator
directed that every finding of the external review be amended into the
methodology, and accepted the programme that names this arc. Everything else in
this notification is Inferred — that the arc is taken in two parts, that this
part is a ratchet, and every element of the ratchet's design above.

PLAN step 7 asks for explicit approval of a plan before anything is built. This
plan has not had it. The operator's standing instruction, given when arc 1 was
approved, was to run without their assistance; the session reads that as leave
to build what does not depend on a decision of theirs, and that reading is the
session's own. What follows from it: nothing here is released; the branch is
not pushed; no tag is cut; each Inferred element is listed in FSE_STATE.md for
the operator to confirm or reject; and rejecting the whole of it costs one
branch.

No historical entry is rewritten.
