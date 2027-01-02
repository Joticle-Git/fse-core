NOTIFICATION — Conformance defaults, fourteenth addendum: what the two branches beneath this one corrected is carried into it
Filed: 2027-01-01
Session: SESSION_33
Amends: docs/methodology/conformance-defaults/NOTIFICATION-2026-12-31.md

Filed before the change it describes is made.

WHAT HAPPENED ON THE BRANCHES BENEATH THIS ONE

This branch was made from 03e4460, the commit 1.15.0 was then to be cut
from. Neither branch beneath it had been pushed. Both have been since,
and the enforcement definition has run each.

The first, 1.14.0. Its first run was red: every gate passed on Linux,
macOS and Windows, and the macOS job was cancelled at its ceiling,
because two guards removed the whitespace from a methodology block to
ask whether it was blank, which under bash 3.2 ran for five minutes a
time. It corrected that in 4f1d9b4, in thirteen places in eight guards,
and its two runs since are green on all three systems. It stands at
1128544.

The second, 1.15.0. It took the first in by a merge, at 9200260. Its
first run was green on Linux and on Windows and red on macOS, where the
ratchet refused: the proofs released with 1.13.1 do not pass against
1.13.1 under bash 3.2, so on that system they show nothing, and no
change could clear it. In c54dda0 it gave the ratchet a waiver that can
be written for one system. None is written. Its second run, 53201419913
against c54dda0, is the same: green on Linux and on Windows, and on
macOS every gate but the ratchet passed and the ratchet refused. The
harness confirmed 530 declarations on each of the three. The refusal is
expected to clear when 1.14.0 is tagged, and that has not been observed.

This branch holds the guards as 03e4460 held them, and so the same
construct in the same thirteen places. Read for it here, what this
release added holds it twice more, both in fse-doctor: where the reader
of values outside the ledger passes over a blank line, and where the
value on the deviations line is compared with its whitespace removed.

WHAT CHANGES

The second branch is merged into this one, at c54dda0, which holds the
first at 1128544. Nothing already committed on any of the three changes
its name: the operator chose a merge, from three ways of doing it, for
that reason.

What the merge brings, each as the notifications of those branches
describe it:

  the guards      eight scripts ask whether a string is blank by looking
                  for a character that is not whitespace. No guard's
                  verdict changes, and no closing line.

  the ratchet     a waiver may be written for one system, named as uname
                  names it, and is honoured there alone, for a release
                  that does not pass against itself there.

  the harness     thirty-nine declarations more: two that no guard it
                  proves, nor the harness, removes a class of whitespace
                  from a whole string, and thirty-seven of the waiver.
                  It refuses a case name the ratchet's fixtures have
                  already built.

  the rehearsal   asks whether a file holds a carriage return by counting
                  its bytes.

  the text        the rule in CONTRIBUTING.md; the ratchet's README.

  the record      four sessions, 29 to 32, with their rows and entries;
                  three notifications; what those branches wrote in the
                  release notes for 1.14.0 and 1.15.0, whose headings
                  are now 2027-01-01.

What is changed here beyond the merge:

  fse-doctor      the construct goes from the three places the merge
                  leaves it in. Two ask whether a line is blank, in the
                  reader of the ledger, which git could not join because
                  this release rewrote the lines around it, and in the
                  reader of values outside it. Each looks for a
                  character that is not whitespace, as the others do.
                  The third compares the value on the deviations line
                  against the ways of writing none, and needs the value
                  with its whitespace gone: tr deletes it, once a run.
                  No verdict changes and no line the doctor prints. That
                  is held two ways. Each form is held against the one it
                  replaces on strings written for it. And the doctor as
                  changed reads the ledgers SESSION_28 wrote at random,
                  and what it says of each is held against what the
                  doctor as committed said.

  the record      where the branches wrote the same lines of
                  FSE_STATE.md, FSE_DISCOVERY.md and CHANGELOG.md, one
                  text is written that is true of this branch. The open
                  decisions, elements and lessons the other branches
                  added keep their words and take the next numbers here,
                  and the entry for this session says which.

  the release     the heading for 1.15.1 takes the date of the commit
  notes           the release is now to be cut from. The notes say what
                  has run at an enforcement point and what has not, give
                  the proof count as it now is, and give what the second
                  branch's roster took on the three systems beside the
                  ceiling this release publishes.

  the ratchet     is asked again, with --base, what it will say once
                  1.15.0 is cut from c54dda0, and the answer is
                  recorded.

WHAT THIS DOES NOT DO

It does not show that what this release adds runs anywhere but one
Windows machine. The reader of the ledger, what the doctor refuses as a
value nobody set, what the rehearsal gained, and the two hundred and
four declarations that prove them have not run on Linux, on macOS, or
under bash 3.2. The runs of the two branches beneath are evidence about
what the three share. The first run of this branch is the evidence
about the rest, and it follows the push.

It does not make this branch's check green on macOS. The ratchet there
refuses for the reason it refuses on the second branch, until 1.14.0 is
tagged. This repository writes no waiver, here as there: that is the
operator's.

It does not change the ceiling of 300 minutes, or make the roster
cheaper. The second branch's roster took 75 seconds on Linux and 27
minutes on Windows. This one costs more, and how much more on those
systems is not known until it has run there.

It does not look for what else the doctor costs under bash 3.2. The
reader this release built goes through a conformance block a line at a
time, and has never run there.

No change to the methodology block. No historical entry is rewritten.

SCOPE

Merged from enterprise/arc-2-control-integrity:
  tooling/block-parity/check-block-parity.sh
  tooling/notification-gate/check-notification-gate.sh
  tooling/stale-claim/check-stale-claim.sh
  tooling/mcp-audit/check-mcp-audit.sh
  tooling/secret-scan/pre-push.sh
  tooling/path-sanitizer/check-path-sanitizer.sh
  tooling/workspace-boundary/check-workspace-boundary.sh
  tooling/fse-doctor/fse-doctor.sh
  tooling/adoption-rehearsal/check-adoption.sh
  tooling/blind-spot-proofs/prove.sh
  tooling/control-ratchet/check-control-ratchet.sh
  tooling/control-ratchet/README.md
  CONTRIBUTING.md
  docs/methodology/independent-enforcement/NOTIFICATION-2027-01-01-RUN.md
  docs/methodology/control-integrity/NOTIFICATION-2027-01-01-CARRIED.md
  docs/methodology/control-integrity/NOTIFICATION-2027-01-01-SYSTEMS.md
  CHANGELOG.md  FSE_STATE.md  FSE_DISCOVERY.md

Modified here:
  tooling/fse-doctor/fse-doctor.sh
  CHANGELOG.md  FSE_STATE.md  FSE_DISCOVERY.md

PROVENANCE

Directed: that what the first branch corrected reaches the branches on
top of it by a merge. The operator chose that, from three ways of doing
it, after the first run was read.
Inferred: the rest.
