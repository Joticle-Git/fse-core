NOTIFICATION — Control Integrity, sixth addendum: a release tag that is taken away
Filed: 2026-12-31
Session: SESSION_27
Amends: docs/methodology/control-integrity/NOTIFICATION-2026-12-31-EXITS.md

Filed before the changes it describes are written.

WHAT WAS FOUND

The fourth addendum made a release a tag on a commit that a named branch
holds, and said that what is then believed is the branch. That is half of it.
The ratchet holds a change to the newest release it can find. A release tag
that is deleted is a release it cannot find, and the change is held to the one
before: everything the newer release proved, and the older did not, is no
longer held. The same is true of a tag moved back to an older commit.

Naming the branch does not close this. The older release stands on the branch
too.

The text written for adopters says that who may create a tag has to be
restricted. Creating is not the whole of it.

WHAT CHANGES

  The declaration. [B5] says that a release tag deleted, or moved back, is
  believed as well: the ratchet cannot tell a release that was never cut from
  one whose tag has gone. It is planted in the harness and observed passing.

  What the operator is asked to protect. Where the published text says that
  who may create a release tag is restricted, it says create, move or delete.
  With a branch named, the branch has to be protected and so do the release
  tags: the first against a tag placed on a change, the second against a
  release taken away.

  One paragraph in the guard's README on which release an open branch is held
  to: the newest one that both it and the release branch hold. No behaviour
  changes.

WHAT THIS DOES NOT DO

It detects nothing. A guard that reads a clone has no record of the tags that
clone used to hold. Protecting release tags is a platform rule, as protecting
the branch is, and no file in a repository can set it or show it.

SCOPE

Modified, all named by earlier notifications in this set:
  tooling/control-ratchet/check-control-ratchet.sh   README.md
  tooling/blind-spot-proofs/prove.sh
  templates/FSE.md   templates/ONBOARDING_PROMPT.md   templates/FSE_DISCOVERY.md
  FSE.md   FSE_DISCOVERY.md

PROVENANCE

Inferred. Listed in FSE_STATE.md for the operator to confirm or reject.
