NOTIFICATION — Control Integrity, eighth addendum: the first branch's correction is carried into this one
Filed: 2027-01-01
Session: SESSION_31
Amends: docs/methodology/control-integrity/NOTIFICATION-2026-12-31.md

Filed before the change it describes is made.

WHAT HAPPENED ON THE FIRST BRANCH

This branch was made from 05bc525, the commit 1.14.0 was then to be cut from.
That commit has since run at the enforcement point, and was red: every gate
passed on Linux, macOS and Windows, and the macOS job was cancelled at its
ceiling, because two guards removed the whitespace from a methodology block to
ask whether it was blank, which under bash 3.2 ran for five minutes a time.

The first branch corrected that in 4f1d9b4 and recorded the run that followed in
1128544. The run against the correction was green on all three systems, macOS
in 2 minutes 13 seconds. The thirteenth addendum under
docs/methodology/independent-enforcement/ says what was changed and why.

This branch holds the same guards as 05bc525 did, and so the same construct, in
the same thirteen places. Read for it again here, what this branch added holds
none: the ratchet does not ask the question that way, and nothing else added
does.

WHAT CHANGES

The first branch is merged into this one, at 1128544. Nothing already committed
on either branch changes its name: the operator chose a merge over rebuilding
this branch for that reason.

What the merge brings, each as the thirteenth addendum there describes it:

  the guards      eight scripts ask whether a string is blank by looking for a
                  character that is not whitespace. No guard's verdict changes,
                  and no closing line.

  the harness     two declarations more, 491 to 493: no guard it proves, nor
                  the harness, removes a class of whitespace from a whole
                  string, with a control. The harness here proves 19 guards,
                  one more than on the first branch, and the ratchet is among
                  them.

  the rehearsal   asks whether a file holds a carriage return by counting its
                  bytes.

  the text        the rule in CONTRIBUTING.md.

  the record      the first branch's two sessions, 29 and 30, with their rows
                  and entries; its notification; what it wrote in the release
                  notes for 1.14.0, whose heading is now 2027-01-01.

What is changed here beyond the merge:

  the record      where the two branches wrote the same lines of FSE_STATE.md,
                  FSE_DISCOVERY.md and CHANGELOG.md, one text is written that
                  is true of this branch. The first branch's elements, lesson
                  and open decision keep their words and take the next numbers
                  here, and the entry for this session says which.

  the release     the heading for 1.15.0 takes the date of the commit the
  notes           release is now to be cut from. The notes say what has run at
                  an enforcement point and what has not, give the proof count
                  as it now is, and give what the first branch's roster took on
                  the three systems beside the ceiling this release publishes.

  the ratchet     is asked again, with --base, what it will say once 1.14.0 is
                  cut from the new commit, and the answer is recorded. The
                  record on this branch says that is done whenever that commit
                  moves.

WHAT THIS DOES NOT DO

It does not show that what this release adds runs anywhere but one Windows
machine. The ratchet, the control that declaration-coverage asks of every
guard, and what the rehearsal gained have not run on Linux, on macOS, or under
bash 3.2. The first branch's runs are evidence about the guards the two
branches share. The first run of this branch is the evidence about the rest,
and it follows the push.

It does not change the ceiling of 120 minutes. The first branch's roster took 40
seconds, 2 minutes and 11 minutes on the three systems. This one costs more,
and how much more on those systems is not known until it has run there.

It does not change the ratchet, its roster lines, or what a release is.

No change to the methodology block. No historical entry is rewritten.

SCOPE

Merged from enterprise/arc-1-independent-enforcement:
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
  CONTRIBUTING.md
  docs/methodology/independent-enforcement/NOTIFICATION-2027-01-01-RUN.md
  CHANGELOG.md  FSE_STATE.md  FSE_DISCOVERY.md

Modified here:
  CHANGELOG.md  FSE_STATE.md  FSE_DISCOVERY.md

PROVENANCE

Directed: that the first branch's correction reaches this one by a merge. The
operator chose that, from three ways of doing it, after the first run was read.
Inferred: the rest.
