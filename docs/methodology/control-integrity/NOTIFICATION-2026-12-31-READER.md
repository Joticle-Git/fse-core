NOTIFICATION — Control Integrity, fifth addendum: what judges the change comes from the release, and a tool that fails is not a release that is absent
Filed: 2026-12-31
Session: SESSION_27
Amends: docs/methodology/control-integrity/NOTIFICATION-2026-12-31.md

Filed before the changes it describes are written.

WHAT WAS FOUND

The ratchet was read once more, this time call by call: for each thing it asks
of git, what it concludes when the call fails; and for each thing it reads,
whose code does the reading.

  1. A call that fails is read as an answer. The release is found with git
     describe, and when that command fails the guard takes it that the history
     holds no release. On a roster line that says --until-first-release, that
     is a pass. The command also fails when git is too old to know one of its
     options, when the repository cannot be read, and for any other reason git
     has to stop. The same shape stands at nine other calls: whether the tree
     has uncommitted work, which tags sit on the commit being checked, where
     two histories meet, what a release holds, which files differ from the
     commit. In each, a failure reads as "nothing there", and nothing there is
     the answer that holds least.

     SESSION_26 found this in the pre-push scan, which passed when git could
     not make the comparison. The ratchet was written afterwards, by the same
     session, with the same fault.

  2. The change's roster is read by the change's own reader. The opening
     notification says the released roster is read by the release's own
     check-gates.sh and this tree's by its own. A change that edits
     check-gates.sh so that it reports the released lines whatever the roster
     says has blinded the roster half, and no released proof need notice.
     Everything else that judges the change already comes from the release:
     its proofs do. Its reader did not.

  3. Laying out a tree can reach a network. In a repository that uses large
     file storage, checking files out starts a filter that fetches them. The
     guard's README says it reaches no network.

WHAT CHANGES

  A tool that fails is a refusal. Every question the guard asks of git has its
  exit read. Where git answers, an empty answer is an answer. Where git fails,
  the guard refuses and says which question it could not ask. "No release" is
  concluded from a list of tags that git produced and that is empty, never
  from a command that did not run.

  A floor on git. The guard uses an option git gained in 2.13. On an older
  one, or one whose version it cannot read, it refuses and says so.

  Both rosters are read by the release's check-gates.sh. The release's reader
  reads the released roster in the release's tree, as before, and reads this
  tree's roster in this tree. The change's own copy is not consulted, with one
  exception: where the release's reader cannot read this tree's roster and
  this tree's own can — a roster written in a form the release did not have,
  or a reader repaired since — that is a finding, and the whole-roster waiver
  the fourth addendum added answers it. The change's own reading is then used,
  every released line is still held, and the run says whose reading it used.

  A whole-roster waiver therefore has two cases, each observed by the run: the
  released roster does not validate against its own tree, and nothing is
  held; or the release's reader cannot read this tree's roster, and this
  tree's own reading is used.

  No filter that fetches. Trees are laid out with large-file fetching switched
  off, so such a file is laid out as its pointer, in both trees.

WHAT THIS DOES NOT DO

The ratchet itself is still the change's copy. That is declared, and is why
the definition of the enforcement run has to come, in the end, from a branch
the change cannot edit.

The entry point is not read by the release's code either. A change that makes
run-gates.sh skip a gate while the roster still lists it is held only by
whatever the released proofs exercise of the entry point.

SCOPE

Modified, all named by earlier notifications in this set:
  tooling/control-ratchet/check-control-ratchet.sh   README.md
  tooling/blind-spot-proofs/prove.sh

PROVENANCE

Inferred. Listed in FSE_STATE.md for the operator to confirm or reject.
