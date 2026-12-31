NOTIFICATION — Control Integrity, seventh addendum: the ceiling on the enforcement run follows what the roster costs, and a figure corrected
Filed: 2026-12-31
Session: SESSION_27
Amends: docs/methodology/control-integrity/NOTIFICATION-2026-12-31.md

Filed before the change it describes is written.

WHAT WAS FOUND

The enforcement definition gives the roster 45 minutes on each system. That
figure was set for 1.14.0, whose harness confirms 363 declarations and whose
roster holds no ratchet.

This release makes the roster cost more, three times over. The harness confirms
491. The rehearsal runs that harness again, inside the project it builds. And
the ratchet runs the proofs of the release it holds the change to, twice.

Measured in SESSION_27, on the machine this was written on, while that machine
was doing other work: the session side of the roster through its entry point,
2043 seconds; the enforcement side in two fresh clones, 2056 and 2061 seconds.
Thirty-four minutes each time, against a ceiling of forty-five.

Two things make that margin smaller than it looks.

The systems the definition names are not that machine, and nothing has run on
any of them. The roster is mostly process starts, which is what the slowest of
the three is slowest at.

And the cost is not fixed. The ratchet runs the proofs of whichever release is
newest. Against 1.13.1 that is 94 declarations and about a minute. Against the
commit 1.14.0 is to be cut from it is 363, and took between four and eight
minutes. Against 1.15.0 it will be 491. On the day a release is tagged, every
open change costs more to check, with nothing in it changed.

A run that is cut off at the ceiling fails, and the check is red. So this is
not a way past the gate. It is the fault the fourth addendum was about — a
refusal that no change can clear — arriving by the clock.

WHAT CHANGES

  The ceiling in templates/ci/fse-gates.yml, and in the copy this repository
  runs, goes from 45 minutes to 120. The comment beside it says what the
  figure was set against, and that a project sets its own from its own runs.

  Nothing else in the definition changes.

A FIGURE CORRECTED

The fifth addendum says that ten calls to git read a failed command as "nothing
there". That figure was written from the reading and was not counted. Counted
against the guard as it stood when that addendum was filed, it is sixteen. The
addendum stands as filed. The changelog and the session's entry say sixteen.

WHAT THIS DOES NOT DO

It does not make the roster cheaper. And 120 is not a measurement of the
systems it applies to: no enforcement point has run. The first run on each
system is what the figure should be set from.

It puts no ceiling on the session side. The pre-push hook runs the same roster
and one gate more, and takes what it takes.

SCOPE

Modified:
  templates/ci/fse-gates.yml
  .github/workflows/fse-gates.yml   the copy this repository runs, byte for byte
  CHANGELOG.md  FSE_STATE.md        named by the opening notification

PROVENANCE

Inferred. Listed in FSE_STATE.md for the operator to confirm or reject.
