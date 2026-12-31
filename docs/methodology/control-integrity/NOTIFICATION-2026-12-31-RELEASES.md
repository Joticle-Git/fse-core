NOTIFICATION — Control Integrity, second addendum: a project that had releases before it had proofs
Filed: 2026-12-31
Session: SESSION_27
Amends: docs/methodology/control-integrity/NOTIFICATION-2026-12-31.md

Filed after the changes it describes were written into the working tree, where
writing down what an adopter does showed the need for them. None of them is
committed.

WHAT WAS FOUND

The opening notification says: a project with no release says so on its roster
line, and the guard refuses when the history holds no release. It took "no
release" to mean "no tag". The ratchet as first written also refused on a
release that holds neither a proof script nor a roster, with no way to say
otherwise.

Most projects that adopt the methodology are not new. They have tags, cut
before they held a proof or a roster. In such a project the published roster
line would have refused at the enforcement point from the first day, and gone
on refusing until the project cut its next release. An adopter would have had
a failing gate with nothing wrong and nothing to fix, and the cheapest way out
would have been to switch the ratchet off.

The rehearsal did not show it. The project it builds has one commit and no
tag, which is the one kind of project the first design handled.

WHAT CHANGES

  The ratchet. --until-first-release now means what its name says to an
  existing project: pass, saying that nothing is held, while no release in the
  history holds a proof script or a roster. That is a history with no tag, and
  a history whose tags were all cut before the proofs. It stops applying at
  the first release that holds either.

  It does not cover a release that dropped them. Where the newest release
  holds neither and an earlier one held them, the guard refuses whatever the
  roster line says, and asks for the release to be named. A project cannot
  reach "nothing is held" by releasing an empty tree.

  The rehearsal. The project it builds now has one release, a tag on the
  commit it held before it adopted, because that is the project most adopters
  are. And the rehearsal gains one finding: where the published roster carries
  the ratchet, the ratchet passes in that project and says that it holds
  nothing. A pass that did not say so would read as a release held. This is a
  new decision in an existing guard.

  What an adopter is told. The onboarding prompt says what the ratchet's line
  is, that it needs nothing filled, and what is still the operator's to do:
  restrict who may create the tags the project calls releases. The discovery
  template records which release the ratchet holds a change to, and who may
  create one.

WHAT THIS DOES NOT DO

The rehearsal does not cut a release in the adopted project and change it
afterward. That would run the whole proof harness twice inside every rehearsal,
on every run of this repository's roster. That the ratchet holds a change to a
release is shown by its own proofs, on small projects built for the purpose.
What the rehearsal shows is that the line this repository publishes behaves, in
a project built from what is published, on the day that project adopts.

No change to the methodology block. No historical entry is rewritten.

SCOPE

Modified, beyond what the opening notification and the first addendum list:
  templates/ONBOARDING_PROMPT.md
  templates/FSE_DISCOVERY.md
  tooling/adoption-rehearsal/check-adoption.sh    no longer conditional

PROVENANCE

Inferred. Listed in FSE_STATE.md for the operator to confirm or reject.
