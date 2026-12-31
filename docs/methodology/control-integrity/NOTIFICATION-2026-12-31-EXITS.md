NOTIFICATION — Control Integrity, fourth addendum: a gate that can always be cleared, and a release that stands on a branch
Filed: 2026-12-31
Session: SESSION_27
Amends: docs/methodology/control-integrity/NOTIFICATION-2026-12-31.md

Filed before the changes it describes are written.

WHAT WAS FOUND

The ratchet was read as it would be used: each refusal and each finding in
turn, asking of each what change clears it. Four have no answer, and a fifth
question was open from the start.

  1. Released proofs that do not pass against their own release, on this
     system, now. The guard refuses, rightly: they show nothing. But a release
     cannot be edited, and a refusal that depends only on the release and the
     system is cleared by no change. A runner image moves, or a tool changes
     underneath a release cut months ago, and from that day every change is
     refused, the one that would repair the proofs among them. The only ways
     out are to delete a release tag or to switch the gate off.

  2. A released roster that does not validate against its own tree. The same.

  3. Released proofs that fail against the change and name no declaration: a
     check that prints nothing when it holds. This is a finding, and it has no
     name to be waived by. A change that means to give that check up cannot
     say so.

  4. Released proofs that pass and print no line beginning "  ok". The guard
     refuses, because there is no declaration to compare. A project whose own
     proofs are silent when they hold, which is how most test scripts behave,
     would cut its first release with the ratchet passing and find every
     change refused from the next commit on.

  5. The tags are believed. This was declared, and the answer offered was a
     platform rule on who may create a tag. Without that rule, anyone who can
     create a tag on the branch they are working in can move the base in the
     same change. A session can.

Each of the first four ends with a gate that is switched off, which is worse
than a gate that was never there.

WHAT CHANGES

  A whole-script waiver. The line that waives a released proof script whole,
  with * in place of a declaration, is honoured in three cases, each of them
  something the guard observed in the run and none of them something the
  waiver asserts:
    - the script does not pass against its own release on this system;
    - the script cannot be run against this tree at all, which is the case
      the opening notification already allowed;
    - the script fails against this tree and every line it confirmed at the
      release is confirmed here.
  In every other case a * waiver is a waiver that waives nothing, and is a
  finding, as before. A script waived whole is counted in those words.

  A whole-roster waiver. One line, the word roster and *, is honoured when the
  released roster does not validate against its own tree, and in no other
  case.

  Silent proofs are held by their exit. Released proofs that pass against
  their release and print no declaration must pass against the change. When
  they do not, that is a finding, waived whole or not at all. The guard says
  how many scripts it held that way.

  Every refusal that a waiver can clear says so, in the refusal.

  A release stands on a branch. --release-on REF: only a tag on a commit that
  REF holds is a release. A tag placed on a branch of one's own, on the change
  itself or beside it, is not one. This repository's roster line names
  origin/main. The published line does not name a branch, because the guard
  cannot know what an adopter's is called: the onboarding prompt asks, and
  the discovery record holds the answer.

  With --release-on, what is believed is the branch. Whoever can move it can
  move the base, and the rule that protects that branch is the one Universal
  Standing Order 20 already asks a project to set. The declared form narrows
  to that.

WHAT THIS DOES NOT DO

A waiver still has no approver. A whole-script waiver gives up more than a
named one, and what makes it visible is the count line and the file it is
written in. Who may approve either is the second part of this arc.

The guard does not check that REF is protected, or that it is the branch
releases are cut from. It reads what the clone holds. At the enforcement
point that is what the platform served. In a session's own clone it is
whatever the session left there, and the session's run is preparation.

SCOPE

Modified, all named by earlier notifications in this set:
  tooling/control-ratchet/check-control-ratchet.sh   README.md
  tooling/blind-spot-proofs/prove.sh
  FSE.md                       the ratchet's roster line and the Gates text
  templates/FSE.md             the Gates text
  templates/ONBOARDING_PROMPT.md   templates/FSE_DISCOVERY.md   FSE_DISCOVERY.md

PROVENANCE

Inferred. Listed in FSE_STATE.md for the operator to confirm or reject.
