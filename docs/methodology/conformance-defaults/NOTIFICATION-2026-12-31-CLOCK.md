NOTIFICATION — Conformance defaults, twelfth addendum: the ceiling on the enforcement run follows what this release adds to the roster
Filed: 2026-12-31
Session: SESSION_28
Amends: docs/methodology/conformance-defaults/NOTIFICATION-2026-12-31.md

Filed before the change it describes is written.

WHAT WAS FOUND

The enforcement definition gives the roster 120 minutes on each system.
The seventh addendum of the Control Integrity arc set that figure for the
roster of 1.15.0, which took 34 minutes on the machine it was written on
while that machine was doing other work, and 17 with nothing else
running.

This release makes the roster cost more. The harness confirms 691
declarations where it confirmed 491, and the 200 it gains are among the
slowest in it: each of the doctor's runs the doctor on a project built
for it, and each of the rehearsal's builds a project and rehearses it.
The rehearsal then runs that harness again, inside the project it builds.

Measured in SESSION_28, on the same machine: the enforcement side of the
roster in two fresh clones that held the working tree as a commit, 6558
and 6548 seconds. A hundred and nine minutes each, against a ceiling of a
hundred and twenty. Inside them the harness took 3214 and 3212 seconds,
the rehearsal 3052 and 3046, and the ratchet, held against 1.13.1, 104
and 103.

The machine was doing more other work than it was for the figures of
1.15.0: twenty runs of the doctor's proofs at a time, and for part of the
time a reading of fifteen hundred ledgers. The roster has not yet been
timed with nothing else running. That figure is taken before the commit
and goes in the changelog and in the session's entry. It will be smaller,
and it does not change what follows.

The cost is still not fixed. The ratchet runs the proofs of the newest
release, twice. Asked ahead of time against the commit 1.15.0 is to be
cut from, 491 declarations, it took 1941 seconds under the same load.
Once this release is tagged it is 691, for every change that follows.

A run that is cut off at the ceiling fails, and the check is red, with
nothing in the change to repair. The seventh addendum of the Control
Integrity arc says why that is a fault and not a safeguard, and the
lesson that session recorded says to time a gate before publishing its
ceiling and to ask what makes the time grow. This session made it grow,
and timed it at the end.

WHAT CHANGES

  The ceiling in templates/ci/fse-gates.yml, and in the copy this
  repository runs, goes from 120 minutes to 300. The comment beside it
  says what the figure was set against.

  Nothing else in the definition changes.

WHAT THIS DOES NOT DO

It does not make the roster cheaper, and nothing bounds what the roster
costs. The harness grows with every guard, the rehearsal runs it a second
time, and the ratchet runs the proofs of the last release twice more. On
the slowest of the three systems the roster may come to need more than
any ceiling allows. Nothing has run on any of them. That is recorded as
debt, with the figures.

300 is not a measurement of the systems it applies to. The first run on
each is what the figure should be set from, as before.

It puts no ceiling on the session side. The pre-push hook runs the same
roster and one gate more, and a push waits for it.

WHAT IT DOES TO A PROJECT

A project that copied the enforcement definition at an earlier release
keeps the ceiling it copied. Its enforcement run costs more from this
release, because the published roster runs the harness there and the
project carries the harness. If its runs come near its ceiling, the
figure is its own to raise. The changelog says so, among what a project
moving its pin checks.

SCOPE

Modified, beyond the files the opening notification lists:
  templates/ci/fse-gates.yml
  .github/workflows/fse-gates.yml   the copy this repository runs, byte for byte

PROVENANCE

Inferred, all of it. The operator has seen none of it. Nothing here is
released, pushed or tagged.
