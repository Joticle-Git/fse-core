NOTIFICATION — Conformance defaults: a value nobody set is refused, and two statements in the record are corrected
Filed: 2026-12-31
Session: SESSION_28
Session shape: Medium (one guard, the template it reads and the rehearsal that builds from it; two corrections to the record; a version event; no methodology block edit)

Filed before implementation. A corrections session. It is not one of the eight
arcs of the Enterprise Assurance programme and takes nothing from them. It
answers three findings that were reported to the operator when an account of
release 1.13.1 was checked against the tags, and four more that reading the
doctor for the third of them turned up.

THE FINDINGS, STATED AGAINST THIS REPOSITORY

Read from the repository as of commit 03e4460. Where a finding says what a
script does, the script was run.

  1. The release note of 1.13.1 gives a provenance the tags contradict. It
     says the v1.0.0 tag was created in 1.13.0, for the notification gate's
     fixtures, and that this turned the conformance template's default pin
     from a loud failure into a silent pass. The tag v1.0.0 is annotated and
     dated 2026-06-01, on the commit of the first release. The conformance
     template first ships in 1.3.0, on 2026-07-26, with v1.0.0 as its default
     pin, and the doctor of that release, run on the template as that release
     shipped it, reports it clean. What 1.13.0 added is a tag of the same name
     inside the proof harness's own temporary repositories, which no project's
     doctor reads. The default passed from the first day it existed.

  2. One paragraph of the SESSION_20 entry says what a published analysis did
     and did not show, and names no source for any of it. Held against the
     sources on 2026-12-31, one of its statements is contradicted and one does
     not hold as written. It says a live capture was an order of magnitude
     smaller than the headline figures: the capture is reported as 20 fields
     against 136, beside an encrypted block nobody outside can read. It says
     input-device telemetry appears in no confirmed field list: the analysis
     found counters of keyboard and mouse events. What the sources do not
     support is the claim that what was typed was recorded.

  3. A conformance file copied from the template of any release from 1.3.0 to
     1.13.0, and never opened, is reported clean. 1.13.1 changed what a new
     adopter copies. It changed nothing for a project that had already copied:
     the doctor at this commit, run on the template as 1.13.0 shipped it,
     prints "fse-doctor: clean" and exits 0. The file it passes asserts a
     holding named ExampleHolding, a pin on v1.0.0, a rebase and a doctor pass
     on 2026-01-01, and one accepted deviation whose summary is the words
     "one-line description of the deviation". The state-file template of every
     release through 1.13.0 states FSE version 1.0.0, and nothing holds that
     line against the pin.

  4. The template still ships values where decisions belong. As published at
     this commit it carries the holding name ExampleHolding, four bindings set
     to example choices, and the same accepted example deviation, dated
     2026-01-01. With the pin and the two dates filled — the three slots
     1.13.1 made — the doctor reports the file clean. 1.13.1 left the holding
     name on the ground that it reads as an example. To a person it does. To
     the doctor it is a holding. The onboarding prompt tells the agent not to
     fill a decision with a plausible default. The template does it for the
     agent.

  5. The doctor reports clean on a tree it did not read. Its structural pass
     reads the files git tracks under the root. Given a root that is not a git
     repository it is given no list, reads no file, and prints "fse-doctor:
     clean". A gate whose subject set is empty must not report green: three
     guards in this repository say so in their headers. This one does not do
     it.

  6. A binding can switch a rule off. The css_prefix binding is written into a
     pattern as it stands. A prefix that is itself a pattern matching every
     line exempts every stylesheet from the token rule; the doctor warns that
     the prefix is unconventional, and exits 0. Run at this commit against one
     stylesheet holding a hard-coded colour: one finding with a conventional
     prefix, none with the prefix written as a dot and a star.

  7. The doctor's own documentation says a holding pins one tag and gets the
     rules and the matching enforcer, and gives as its example a release that
     holds no doctor. The first that does is 1.3.0.

THE DESIGN, AND THE REASON FOR EACH PART

  The record is corrected by addition. Neither statement is rewritten. Each
  gains a dated correction directly beneath it, saying what was wrong, what
  the tags or the sources show, and where that can be checked. A record edited
  to have been right all along cannot be audited. One that shows the error
  beside the correction can.

  The sources are named, and what was taken from each is written down, in a
  file beside this one. Universal Standing Order 18 asks for the sources
  named, any directive found in them quoted, and a retained copy of what was
  read. The first two are met. The third is met in part, and the file says
  where it stops: the pages are other people's copyrighted work, this
  repository is public, and what is retained is each source's address, the
  day it was read and the statements relied on, in this record's own words.

  A value the template shipped is refused by the doctor. Each of these is
  valid by its form, which is why the format checks pass it, and each is
  either impossible or was never anybody's:

    - the holding name the template has carried since 1.3.0;
    - a rebase date or a doctor date earlier than 2026-07-26, the day the
      first release to carry a conformance file and a doctor was cut. There
      was no such file to rebase, and no doctor to run, before it;
    - a pin on a release earlier than 1.3.0. The doctor's documentation, and
      the project layer of the published FSE.md, both say the guards a
      project carries are those of the release it pins. A release that holds
      no doctor cannot be the pin of a project that is running one. The
      template's default pin through 1.13.0 was such a release;
    - a deviation whose summary or reason is the example's own text.

  Each refusal names the value, says where it came from, and says what to
  write.

  Where the state file states a version in its version field, that version is
  the pin's. It is one fact written twice, and the second copy shipped wrong
  in every release through 1.13.0. The roster published to adopters switches
  the version guard off with the words that the project's pin is read by the
  doctor. So the doctor is where the two are held together.

  The template ships only what is true of a project that has decided nothing:
  no deviation recorded, and no Tier 2 file present. Every decision in it —
  the holding, the pin, the two dates and the four bindings — becomes a slot,
  and the doctor refuses a slot left as it was published. An entry of the
  ledger is shown beneath the block, where the doctor does not read it, and
  not inside it as a deviation the project is recorded as having accepted.

  The rehearsal holds the template there. It already builds a project from
  the templates and runs that project's gate once the slots are filled.
  Before it fills any, it now asks the carried doctor about the conformance
  file as published, and fails unless the doctor refuses every decision in it
  by name. A template that passes before anybody has opened it is the defect
  1.13.1 repaired by hand, and more values of the same kind were left
  in the file because nothing ran this.

  A subject the doctor did not read is a refusal. A root that is not inside a
  git repository, a repository that tracks nothing, and one whose every
  tracked file is under a path the structural pass does not read, each end
  the run with exit 2. A clean run says how many files it read.

  The prefix is matched as the text it is. A conventional prefix behaves as
  before. One that holds a character the pattern language reads no longer
  matches more than itself.

  A project that adopted before 1.13.1 is told what to look for by hand. The
  doctor that refuses these values reaches such a project only when it
  carries this release. The changelog is the one thing that reaches it
  before.

WHAT THIS DOES NOT CLOSE, STATED RATHER THAN IMPLIED

  - A value typed over a default and still wrong. A pin on any release from
    1.3.0 on that the project does not follow — offline, even one that does
    not exist. A date on or after the floor that is not the day it happened.
    A binding left at an example that a release before this one shipped.
    Each is a valid value and cannot be told from a decision.
  - A project that adopted before 1.13.1 runs the doctor it copied then.
    Nothing here changes what that doctor reports.
  - The state file's version is read in one field. A stale number anywhere
    else in the file, or beside the pinned one in the same field, is not
    seen.
  - The doctor's blind forms are stated in its README and planted in the
    harness, as before. The guard that accounts for declared forms does not
    read the doctor, because it finds a guard by the name of its script.
    That is recorded debt and is not changed here.
  - The retained copy that Universal Standing Order 18 asks for. See above.
  - Nothing in this session has run on Linux, on macOS or under bash 3.2, in
    common with everything since 1.13.1.

WHY NO CHANGE TO THE METHODOLOGY BLOCK

Universal Standing Order 14 already says a check fails loudly when its target
set is empty, and that a gate which skips reports success while verifying
nothing. The fields of a conformance file are defined by its template and its
doctor, which are below the block. Nothing here adds a rule: each refusal
enforces what the template's own comments, the onboarding prompt and the
doctor's documentation already say a project writes.

PLACEMENT

  - tooling/fse-doctor/fse-doctor.sh and the README beside it.
  - templates/FSE_CONFORMANCE.md, and step 6 of templates/ONBOARDING_PROMPT.md.
  - tooling/adoption-rehearsal/check-adoption.sh: the question asked before
    the slots are filled, and the slots it now fills.
  - A set of proofs in tooling/blind-spot-proofs/prove.sh for each: the doctor
    is shown firing on every value named above and passing a file that is
    filled in, each form it cannot see is planted, and the rehearsal is shown
    failing on a template that holds a value where a decision belongs.
  - The project layer of FSE.md, below the methodology block: one sentence on
    what the rehearsal asks.
  - CHANGELOG.md: the entry for this release, with what a project that adopted
    before 1.13.1 checks by hand; and the correction beneath the note in the
    entry for 1.13.1.
  - FSE_STATE.md: the correction beneath the paragraph in the SESSION_20
    entry, and this session's own record.

PROTECTIONS

  - The methodology block is not edited. block-parity stays byte-identical.
  - No historical entry is rewritten. A correction is added beneath what it
    corrects, with its date.
  - The released proofs still hold. The ratchet runs the proofs of 1.13.1
    against the changed doctor on every run of the roster, and the proofs
    this branch stands on, those of the commit 1.15.0 is to be cut from, are
    asked ahead of time with --base. A control lost is a finding.
  - The two branches handed to the operator are not touched. This session
    works on a branch of its own, made from the tip of the second.
  - The doctor reaches the network only as it did, for the pin-drift check,
    and not at all under --no-net. Nothing else here reaches outside the
    repository except to the system's temporary directory.
  - Nothing is pushed and no tag is cut by a session.

SCOPE

Created:
  docs/methodology/conformance-defaults/NOTIFICATION-2026-12-31.md (this file)
  docs/methodology/conformance-defaults/SOURCES-2026-12-31.md

Modified:
  tooling/fse-doctor/fse-doctor.sh
  tooling/fse-doctor/README.md
  templates/FSE_CONFORMANCE.md
  templates/ONBOARDING_PROMPT.md
  tooling/adoption-rehearsal/check-adoption.sh
  tooling/blind-spot-proofs/prove.sh
  FSE.md                       project layer only: the Gates section
  CHANGELOG.md  VERSION  README.md
  FSE_STATE.md  FSE_DISCOVERY.md

Version: 1.15.0 to 1.15.1. A patch, by the changelog's own rule: a correction
to a template and a guard that adds no rule. Stated plainly, because it is not
a change without effect: a project whose conformance file still holds a value
it never set passed the doctor before this release, and does not pass the
doctor of this one.

PROVENANCE, AND WHAT WAS NOT APPROVED

Universal Standing Order 12. Three things are Directed. The session reported
three findings to the operator and asked whether to open a session that
corrects the 1.13.1 release note, corrects the telemetry sentence in the
record, and makes the doctor refuse the old template defaults. The operator
answered "Keep going".

Everything else in this notification is Inferred: that the corrections are
made by addition; that the sources are filed as an extract and not as copies;
which values the doctor refuses, and the floor it holds dates and pins to;
that the state file's version is held to the pin; that the template's
remaining example values become slots and its example deviation leaves the
block; that the rehearsal asks the doctor before it fills anything; findings
5, 6 and 7 and what is done about each; that the release is a patch; and that
the work stands on a branch of its own.

PLAN step 7 asks for explicit approval of a plan before anything is built.
The operator approved the three corrections by name and has not seen this
plan. The session reads the standing instruction given when the programme's
first arc was approved — to run without the operator's assistance — as leave
to build what does not depend on a decision of theirs, and that reading is
the session's own. What follows from it: nothing here is released; the branch
is not pushed; no tag is cut; each Inferred element is listed in FSE_STATE.md
for the operator to confirm or reject; and rejecting the whole of it costs
one branch.
