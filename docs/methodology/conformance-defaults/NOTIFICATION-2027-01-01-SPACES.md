NOTIFICATION — Conformance defaults, fifteenth addendum: the space taken out of a string, in three places this release added, which the proof of spelling does not see
Filed: 2027-01-01
Session: SESSION_33
Amends: docs/methodology/conformance-defaults/NOTIFICATION-2026-12-31.md

Filed before the change it describes is committed, and on the commit the
fourteenth addendum was filed on. The merge that addendum describes was
begun. The doctor's three places were rewritten in the working tree, as
it says, and the merged tree was read again for the same question asked
in any other spelling. The merge was then undone, so that this stands
in the history before what it describes.

WHAT WAS FOUND

Three more places take whitespace out of a string and test what is
left. Each is in what this release added, and on neither branch
beneath:

  fse-doctor      asks whether the state file's version field states a
                  number by removing the spaces from the numbers it
                  found there.

  the rehearsal   asks, twice, whether a list in the published
                  conformance file is empty, by removing the spaces from
                  its value and comparing what is left with a pair of
                  brackets.

Each is written with the space itself, ${x// /}, and not with a class
in brackets. The proof in the harness that holds every guard to the
rule reads for a class: [[:space:]], [[:blank:]], or one written out
between brackets. It does not see a space alone. CONTRIBUTING.md says a
guard never asks by removing the whitespace, and that the harness
refuses it. In this spelling the harness did not.

Nothing was measured to cost anything here. Each string is a line's
worth at most, and what ran for minutes on macOS was a block of
thirty-eight thousand bytes. They are changed because the rule says
never, and the proof because it is what the rule says holds it.

WHAT CHANGES

  fse-doctor      looks for a character that is not a space.

  the rehearsal   holds the value against a pattern that is spaces, a
                  bracket, spaces, a bracket and spaces. Nothing is
                  removed.

  the harness     the proof of spelling also reads for a substitution
                  that begins with a space, and a control is added
                  beside the three it has: one declaration more.

No verdict of either guard changes, and no line either prints. Each new
form is held against the one it replaces on strings written for it, as
the fourteenth addendum says of the others.

WHAT THIS DOES NOT DO

It is still a proof of how a question is spelt and not of what a guard
costs. A substitution of another kind through a string a project
writes is not looked for: version-event takes the asterisks out of a
line, and secret-scan lowers a value a letter at a time.

It does not change the harness of the branches beneath this one. Each
holds the proof as 1.14.0 wrote it, and read at c54dda0 neither holds a
guard that takes the space out of a string.

No change to the methodology block. No historical entry is rewritten.

SCOPE

Modified, beyond what the fourteenth addendum lists:
  tooling/adoption-rehearsal/check-adoption.sh
  tooling/blind-spot-proofs/prove.sh

PROVENANCE

Inferred, all of it.
