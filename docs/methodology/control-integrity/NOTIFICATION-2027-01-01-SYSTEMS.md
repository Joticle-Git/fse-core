NOTIFICATION — Control Integrity, ninth addendum: a release that one system cannot run, and a waiver written for that system alone
Filed: 2027-01-01
Session: SESSION_32
Amends: docs/methodology/control-integrity/NOTIFICATION-2026-12-31-EXITS.md

Filed before the change it describes is written. It is written after the run
it describes was read.

WHAT THE RUN SHOWED

This branch was pushed by the operator on 2027-01-01 and the enforcement
definition ran against 9200260: run 53167319322. It is the first run of the
ratchet anywhere but one Windows machine.

  Linux     19 gates on the enforcement side, each passed, 493 declarations.
            The ratchet held the change to 1.13.1: 94 declarations, 88
            confirmed, 6 stricter, none waived. The job took 98 seconds.

  Windows   the same, in 16 minutes.

  macOS     18 gates passed, with the same 493 declarations, and the ratchet
            refused, exit 2. The check is red.

WHAT WAS FOUND

The ratchet's first act is its control: it runs the proofs of the last release
against the guards of that release, on the system it is on. On macOS the proofs
released with 1.13.1 do not pass against 1.13.1: two of its controls do not
fire. The conformance checker released with 1.13.1 lists the tracked files with
a builtin that bash 3.2 does not have: that is read in its text, and what it
then does on macOS was not watched beyond those two controls. 1.14.0 rewrote
it for that shell. So the refusal is right. On macOS the last release shows
nothing about any change, and the ratchet said so in those words.

The fourth addendum gave that refusal a way on: the change says, in
.fse-ratchet, that the released proofs are waived whole. That way is shut here.
A whole waiver is a finding wherever the run does not itself observe the
refusal, and on Linux and on Windows the proofs of 1.13.1 pass. Tried on this
machine: with the waiver written, the ratchet exits 1.

So on an enforcement point with more than one system, a release that one of
them cannot run is a state no change can clear. Without the waiver one system
refuses. With it the others find. The check stays red until a release is cut
that every system can run, and where a platform rule requires the check, the
release cannot be cut. For this repository the next release is 1.14.0, which
is made on a branch that holds no ratchet, so it is not caught. A project that
adopts the ratchet with such a release behind it would be.

This is the fault the fourth addendum was about, a refusal nothing in the
change can answer, arriving by the matrix. That addendum read the guard one
system at a time.

WHAT CHANGES

A waiver may be written for one system.

  the form        <where><TAB>* on <system><TAB><why>

                  <where> is a released proof script, or the word roster, as
                  now. <system> is what uname -s prints on the system meant,
                  up to its first hyphen: Darwin, Linux, MINGW64_NT. The
                  refusal prints the line to write, with the name in it.

  where it is     only on the system it names, and only for what this run
  honoured        observes of the release against itself there: a released
                  proof script that does not pass against its own release, or
                  a released roster that does not validate against its own
                  tree. Those are the two refusals a change cannot cause and
                  cannot clear. What the script held is then not held on that
                  system, and the run says so, naming the system.

  where it is     for anything a change can cause. A released proof script
  not             that cannot be run against this tree, or fails against it,
                  or lost a declaration, is waived as it is now, by the whole
                  waiver or by name, on every system at once. A waiver for
                  one system that could excuse those would be a way to weaken
                  a guard on the system nobody is watching.

  on the system   and not needed there — the release's proofs pass against
  it names        the release — it is a finding, as a whole waiver is today.
                  So it is removed when that system can run a release again,
                  and it cannot be written ahead of need.

  on any other    it is not read, and it is not a finding. Everything it names
  system          is held there in full. The run counts such waivers and names
                  the systems they are for, on a passing run and on a failing
                  one.

  on every        a waiver for one system that names no proof script the
  system          release holds, or the roster of a release that holds none,
                  is a finding. So is one written in a form that is neither *
                  nor * on <system>.

  the system      is asked of uname once, when a waiver names one. Where uname
                  cannot answer, the guard refuses: which system this is was a
                  question it needed answered.

One form is declared blind: the name is uname's, as found on the path the
guard was given. Two systems that print the same name are one system to this
guard. Where one of them runs the release and the other cannot, the waiver is
a finding on the first, which is loud. A uname that gives another system's
name is believed.

Proofs in the harness for each line above, with a made-up system name so that
they run the same on all three. A control for each, and the cases that tell
this waiver from the whole one: the same change under the name it was written
for and under another.

tooling/control-ratchet/README.md says all of this. The release notes for
1.15.0 say what the run found, and what a project with several systems and a
release one of them cannot run should expect.

WHAT THIS DOES NOT DO

It does not write such a waiver for this repository. Whether the ratchet holds
nothing on macOS until 1.14.0 is tagged, or stays red there until then, is the
operator's to say: it is an exception to a control, and the session that would
write it is the one it would benefit.

It does not give a waiver an approver. None has one. That is the second part
of this arc.

It does not make a release run where it cannot. On the named system nothing
the release proved is held until the next release.

It does not change what a release is, how proofs are compared, the roster
lines, or the whole waiver.

No change to the methodology block. No historical entry is rewritten.

SCOPE

Modified:
  tooling/control-ratchet/check-control-ratchet.sh
  tooling/control-ratchet/README.md
  tooling/blind-spot-proofs/prove.sh
  CHANGELOG.md  FSE_STATE.md  FSE_DISCOVERY.md

PROVENANCE

Inferred, all of it. The operator asked for the runs to be read. Listed in
FSE_STATE.md for the operator to confirm or reject.
