NOTIFICATION — Control Integrity, third addendum: the ratchet's first finding was its author's change
Filed: 2026-12-31
Session: SESSION_27
Amends: docs/methodology/control-integrity/NOTIFICATION-2026-12-31-CONTROL.md

Filed before the change it describes is written.

WHAT WAS FOUND

The newest release in this history is 1.13.1, and against it the working tree
passes the ratchet. 1.14.0 is written and not yet cut. Held by hand against the
commit 1.14.0 is to be cut from, the same working tree fails: two findings,
and four declarations listed as stricter.

The four are what the first addendum intended. Fixtures in the 1.14.0 harness
hold a guard with no control, and tooling/declaration-coverage now refuses
them.

The two findings are controls, and they are the session's own doing:

  doccov control: a directory holding no script it reads as a guard is named
  in the closing line

  doccov control: the closing line says how many forms are planted beside
  their guard

Both read the last line the guard prints. On the fixtures the release used,
the guard now ends with a finding, and a run that ends with a finding does not
print that line. It names the directories it did not read on its first line
and says nothing of what it counted.

So the control requirement, as written in the working tree, took something
away on exactly the runs where it matters most: a run with findings no longer
ended by saying what had been read. No proof in the change showed it, because
the change had edited those proofs to use fixtures that pass. That is the
defect the ratchet exists for, and the first change it stopped was the one
that added it.

Had this been left, the branch would have passed every gate until the day
1.14.0 was tagged and failed from that day, with nothing in it changed. And
every project that released with the 1.14.0 guards and then moved its pin
would have needed two waivers, copied from a changelog.

WHAT CHANGES

  tooling/declaration-coverage. The line that says what was read — guards,
  how many of them carry a control, forms declared, planted, planted beside
  their guard, justified, unaccounted, and the directories not read — is the
  last line of every run, whichever way the run ends. On a run with findings
  it goes to standard error, after the findings. On such a run it does not
  say "each with a control": it says how many do.

  The first line of a run with findings no longer names the directories not
  read. The last line does.

  No decision changes. What is a finding, and what is not, is as the first
  addendum left it.

  Proofs. One for the line on a run with findings. One for a released gate
  nobody had written a proof for, removed together with its script: the only
  thing that holds such a guard is the roster half, and no proof showed that
  half alone catching a removal. One that a repeated waiver is reported as a
  repeat: with the check for a repeat taken out, the second line was still a
  finding, for another reason, and the proof could not tell the two apart.

WHAT THIS SHOWS ABOUT THE RATCHET

A release moves the base for every change that is open when it is cut. A
change that passed before the tag can fail after it. That is the design, and
tooling/control-ratchet/README.md now says so. A session can ask ahead of
time, with --base and the commit the release will be cut from.

SCOPE

Modified, beyond what the earlier notifications list: nothing. The guard, its
README, the harness and the ratchet's README are already named.

PROVENANCE

Inferred. Listed in FSE_STATE.md for the operator to confirm or reject.
