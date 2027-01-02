# control-ratchet — the last release, held against the change

```bash
bash tooling/control-ratchet/check-control-ratchet.sh [--root DIR] [--base REF] \
     [--release-prefix TEXT] [--release-on BRANCH] [--until-first-release] [--keep]
# 0 = everything the release proved and listed still holds, or is waived
# 1 = finding | 2 = cannot run
```

Universal Standing Order 20 puts every check where the session cannot alter the
run. It says what that does not do: a change that weakens a guard is run through
the weakened guard. A guard's proofs travel with the guard, and the roster is
read from the tree being checked. So a change that narrows a guard and edits its
proofs to match, or removes a guard together with its roster line, passes every
other gate on the roster.

A release is a fixed thing: the guards as they stood, the proofs confirmed
against them, the roster that listed them. This guard holds a change to it.

## What it does

**It finds the release.** The base is the newest tag in the history of the
commit being checked. A tag on that commit itself is passed over when the
working tree is clean: the commit is then the change, and a release is held
against the one before it. `--release-prefix v` makes a release a tag whose name
begins with `v`, and every other tag is looked past. `--release-on origin/main`
makes a release a tag on a commit that branch holds, and a tag anywhere else is
looked past: see *A release stands on a branch*.

**It runs the released proofs twice.** The proof scripts are every
`tooling/*/prove.sh` the release holds. Two copies of the project are laid out
in a temporary directory: the tree as released, and the tree as it stands —
uncommitted work included — with the released proof scripts put in place of its
own. Each proof script is run in both, at the same time.

**It compares what was confirmed.** A proof script prints one line, beginning
`  ok`, for each declaration it confirms. Every such line in the first run is a
declaration the release confirmed. One that is missing from the second run is a
difference, and its own words say which way it points:

| The missing line is | It means | The ratchet |
|---------------------|----------|-------------|
| a `blind:` or a `clean:` | a form the guard could not see is now caught, or a case it passed is now refused | lists it, and passes |
| anything else — a `control:`, a `refuses:` | a violation the release showed the guard catching is no longer caught | finding |

Proofs that ran against the release and cannot be run against the change at all
are a finding. So is a proof script that fails against the change while
printing every line it printed before.

A proof script that prints no such line is held by its exit alone. It passes
against the release, and it is to pass against the change. The closing lines
say how many scripts were held that way.

The first run is the control for the comparison. Released proofs that do not
pass against their own release, here and now — a date that has moved on, a tool
that behaves differently on this system — show nothing about the change, and
the guard refuses, unless the change says that those proofs are no longer
held: see *Waiving a script, or the roster, whole*.

**It holds the released roster.** The release's own `check-gates.sh` reads both
rosters: the release's, in the release's tree, and this tree's. What judges the
change comes from the release, as its proofs do. The change's own copy of the
reader is not asked, because a change can edit it. Every line the release ran
is still run: the same script, the same arguments, on at least the same sides.
The entry point and the enforcement definition are the ones the release named.
A released line that changed in any way is a finding. A line added, or a gate
moved from one side to both, is not.

A roster written in a form the release did not have is one the release's
reader cannot read. Where it cannot, and this tree's own reader can, that is a
finding, and a whole-roster waiver answers it: this tree's own reading is then
used, every released line is still held, and the run says whose reading it
used.

## What a proof script has to print

The ratchet reads a proof script's output and nothing else about it. The
harness, `tooling/blind-spot-proofs/prove.sh`, prints this form, and a project's
own `prove.sh` prints the same:

```
  ok    <label> control: <the violation that was planted>
  ok    <label> blind: <the form the guard is declared not to see>
  ok    <label> clean: <the correct input that passes>
  ok    <label> refuses: <the subject the guard could not read>
```

Two things follow from being compared as text:

- **The text of a declaration is fixed by the script.** No path, no count taken
  from the tree, no date. A line that reads differently in the two runs is a
  line the change lost.
- **A proof script is whole.** What it plants and what it expects are in the
  script. Only `prove.sh` is taken from the release; a file it reads beside it
  comes from the change.

`tooling/adoption-rehearsal/check-adoption.sh` writes a check and its proofs
into the project it rehearses. They are the shortest working example.

## Waivers

A change sometimes has to give up something a release held: a check is renamed,
a rule is retired, a gate is replaced by something stronger somewhere else.
That is said in `.fse-ratchet` at the project's root, one line each, three
fields separated by tabs:

```
<where>	<what the release held>	<why it no longer does>
```

| `<where>` | `<what the release held>` |
|-----------|---------------------------|
| the released proof script, as a path | the declaration, as the finding quotes it |
| the word `roster` | the roster line, as the finding quotes it |
| either of those | `*` — the script, or the roster, whole. See below |
| either of those | `* on <system>` — whole, on one system. See *A waiver for one system* |

A waiver with no reason is a finding. A waiver that names nothing the change
lost is a finding, so the file cannot accumulate: at the next release the base
moves, nothing is lost against it, and every line in the file has to go. A
waiver file that git ignores is a finding.

A waiver has no approver. It is a stated reason, written by whoever makes the
change, as every exception this methodology grants is today. Approval by
somebody other than the author is the second part of this arc and is open.

### Waiving a script, or the roster, whole

`*` in place of a declaration waives a released proof script whole. The word
`roster` with `*` waives the released roster whole. Either is honoured only for
something the run itself observed, and never for something the waiver says:

| What the run observed | With no waiver |
|-----------------------|----------------|
| a released proof script does not pass against its own release on this system | refusal |
| a released proof script cannot be run against this tree at all | finding |
| a released proof script fails against this tree, and every line it confirmed at the release is confirmed here | finding |
| a released proof script that prints no declaration fails against this tree | finding |
| the released roster does not validate against its own tree | refusal |
| the release's `check-gates.sh` cannot read this tree's roster, and this tree's own can | finding |

Anywhere else a `*` waives nothing, and is a finding. A script that still runs
and has lost one named control is waived by that name or not at all. What was
waived whole is listed in the run, with what was observed.

The two roster rows are not the same waiver. A released roster that does not
validate is not held at all: nothing it listed is. A roster the release's
reader cannot read is still held, line by line, through this tree's own
reading of it.

The two refusals are in that table for one reason. A release cannot be edited,
so a refusal that depends only on the release and the system is cleared by no
change: a runner image moves underneath a release cut months ago, and every
change from that day is refused, the one that repairs the proofs among them.
The ways out would be to delete a release tag or to switch the gate off. A
waiver is a third: written in the change, with its reason, where it is read.
It is dead at the next release, when the base moves, and has to go.

The third row is there because a check that prints nothing when it holds has
no name to be waived by.

### A waiver for one system

An enforcement point runs on several systems, and a release does not always
run on all of them. One cut before its guards were made portable is the plain
case: its proofs pass against it on two systems and fail against it on the
third. On the third the ratchet refuses, which is right, since the release
shows nothing about any change there. A `*` written to answer that refusal is
a finding on the other two, where the run does not observe it. No change
clears both, and the check stays red until a release is cut that every system
can run. Where a platform rule requires the check, that release cannot be cut.

So a whole waiver may be written for one system:

```
<where>	* on <system>	<why>
```

`<system>` is what `uname -s` prints on the system meant, up to its first
hyphen: `Darwin`, `Linux`, `MINGW64_NT`. The refusal prints the line to write,
with the name in it.

| Where the run is | What the waiver does |
|------------------|----------------------|
| on the system it names, and the release does not pass against itself there | honoured: what the script held, or the roster listed, is not held on that system, and the run says so with the system named |
| on the system it names, and the release does pass against itself there | a finding: it is removed once that system can run a release again |
| on any other system | not read, and not a finding: everything it names is held there in full. The run counts such waivers and names the systems they are for |
| on every system, naming no proof script the release holds, or a roster the release does not hold | a finding |
| on every system, beside a `*` for the same script or the same roster | a finding: the `*` already covers the system it names |

It is honoured for the two refusals of the table above and for nothing else: a
released proof script that does not pass against its own release, and a
released roster that does not validate against its own tree. Those depend on
the release and the system. Everything else a whole waiver answers is
something a change can cause, and is waived on every system at once or not at
all. A waiver for one system that excused a broken proof would be a way to
weaken a guard on the system nobody is watching.

Nothing the release proved is held on the named system until the next release.
That is the cost, and the run says it each time. Which system this is comes
from `uname`. Where a waiver names a system and `uname` cannot answer, the
guard refuses.

## Before the first release

The guard refuses when the history holds no release, and when the newest one
holds neither a proof script nor a roster: there is nothing to hold a change to,
and it will not report green on nothing.

A project that has nothing released to be held to yet says so on its roster
line, with `--until-first-release`. That covers a project with no tag, and an
existing project whose tags were cut before it adopted the methodology. The
guard then passes and says that nothing is held. It stops applying by itself
at the first release that holds a proof script or a roster — nobody has to
remember to switch the ratchet on.

It does not cover a release that dropped them. Where the newest release holds
neither and an earlier one held them, the guard refuses whatever the line says.

## A release stands on a branch

Without `--release-on`, any tag in the history of the commit being checked can
be the release. Whoever can create a tag on the branch they are working in can
tag their own change and move the base in the same push.

`--release-on BRANCH` makes a release a tag on a commit that BRANCH holds. The
guard looks back from where the history of the commit being checked meets that
branch, so a tag placed on the change, or beside it on a branch of the
author's own, is not a release at all. Where the two histories meet in more
than one place, the newest release both hold is the base.

What is believed is then the branch. Whoever can move it can move the base,
and the rule that protects that branch — a change is merged only when the gate
passed — is the one Universal Standing Order 20 already asks for. The guard
reads the branch as the clone holds it: at the enforcement point that is what
the platform served, and in a session's own clone it is whatever is there.

The branch is not all that is believed. The guard holds a change to the newest
release it can find. A release tag that is deleted, or moved back, is a release
it cannot find, and the change is then held to the one before, which stands on
the branch too. So the release tags are protected as well as the branch: who
may create one, and who may move or delete one.

A branch the clone does not hold is a refusal. The published enforcement
definition fetches every branch.

## When carried guards are updated

A project carries `tooling/` whole. Updating it to a newer release of the
methodology is a change like any other, and the ratchet treats it as one: the
proofs the project released with the old guards are run against the new ones.
A blind form a newer guard has closed is listed. A control a newer guard no
longer has is a finding in the project that carries it — which is how a project
learns that something upstream stopped catching what it used to, and where it
decides, by name, whether that is acceptable.

## Where it runs

On fse-core's roster it runs on both sides, with `--release-prefix v` and
`--release-on origin/main`. On the roster published to adopters it runs at the
enforcement point, with `--until-first-release`: it lays the project out twice
and runs every released proof twice, which is minutes for a project that
carries the harness. The published line names no branch, because the guard
cannot know what a project's is called. The onboarding prompt asks.

It reads the repository and writes only beneath the system's temporary
directory. It reaches no network: the two trees are laid out from objects the
clone already holds, and a file kept in large-file storage is laid out as its
pointer in both, unless it is uncommitted work, which is copied as the working
tree holds it. Any other filter the repository configures for checkout runs as
a checkout would run it. A shallow clone is refused: the release a change
follows may not be in it. The published enforcement definition fetches full
history, tags included.

It needs git 2.13 or newer, and refuses an older one by its version. Every
question it puts to git has its exit read. Where git fails, the guard refuses
and names the question. That a history holds no release is concluded from a
list of tags which git produced and which is empty, never from a command that
did not run.

## What a release does to an open change

A release moves the base for every change that is open when it is cut. A
change that passed before the tag can fail after it, with nothing in it
changed: it is now held to what the new release proved. That is the design.
To ask ahead of time, name the commit the release will be cut from:

```
bash tooling/control-ratchet/check-control-ratchet.sh --base <commit>
```

Leave `--release-on` off when asking ahead. A commit no release has been cut
from yet is not on the release branch, and with the branch named the guard
refuses it as a base.

With `--release-on`, a change is held to the newest release that both it and
the release branch hold. A branch that left before a release was cut is held,
where it is checked as it stands, to the release it left from: a session's own
clone, a push of the branch. Where it is checked as merged with the release
branch, it is held to the newest: a platform that runs a pull request against
its merge with the branch it targets does that. The session's run is
preparation and the enforcement point's is the evidence, here as everywhere.

## What this cannot see

- **[B1]** a weakening the released proofs never exercised. A guard narrowed so
  that it still catches the violation the release planted, and misses the one
  beside it, satisfies every released proof. The ratchet holds what a release
  *proved*, not everything a released guard did.
- **[B2]** a guard the release held no control for. A proof that a guard is
  silent on a form it cannot see still passes when the guard is replaced by a
  script that checks nothing; only a control stops passing. From 1.15.0
  `tooling/declaration-coverage` requires a control of every guard it reads, so
  this is a guard it does not read, or a release cut before that.
- **[B3]** a proof script that takes what it expects from another file. Only
  `prove.sh` is taken from the release.
- **[B4]** a proof is taken at its word. A released proof that counts a guard
  which could not run as one that fired is confirmed by a guard that now refuses
  where it used to find. The harness counted that way through 1.13.1.
- **[B5]** the tags are believed. A tag placed on a commit that already carries
  the weakening makes that commit the release. With `--release-on` the tag has
  to stand on the named branch, and what is believed is the branch: whoever can
  move it can move the base. The guard cannot tell whether a platform protects
  it. Without `--release-on`, who may create a tag is a platform rule, and
  `--release-prefix` narrows what that rule has to cover. A release tag
  deleted, or moved back, is believed as well, with or without a branch named:
  the change is held to the release before, and the guard cannot tell a
  release that was never cut from one whose tag has gone.
- **[B6 unprovable]** a change that replaces this guard is run through the
  replacement. It is a script in the tree it checks, as every guard is. What
  protects the definition of a control in the end is approval by somebody other
  than its author, at a point the author cannot alter.
- **[B7]** a failure that names no declaration, beside one that does. Released
  proofs exit 1 for either. Where a named declaration is lost and waived, a
  check that prints nothing when it holds can fail and not be seen.
- **[B8]** the entry point is not read by the release's code. The rosters are,
  and the proofs are; `run-gates.sh` is the change's own. One changed to pass
  over a gate the roster still lists is held only by whatever the released
  proofs exercise of it. It is the same exposure as [B6]: the definition of
  the enforcement run has to come, in the end, from a branch the change cannot
  edit.

- **[B9]** the system is named by `uname`, as found on the path the guard was
  given. A `uname` that gives another system's name is believed, and two
  systems that print one name are one system to this guard: where one of them
  runs the release and the other cannot, a waiver for that name is a finding
  on the first.

Every one of these but [B6] is planted in the harness and observed passing.

## What it found on the way in

- **A guard proven only on what it cannot see is held by nothing.** Planting
  [B2] showed that a blind form survives its guard being replaced by `exit 0`.
  Nothing required a control. `tooling/declaration-coverage` now does.
- **The released proofs, by machine.** SESSION_26 ran the proofs released with
  1.13.1 against its changed guards by hand and reported that 88 of 94
  declarations held and six guards had become stricter. The first run of this
  guard against the same release printed the same six, by name.
- **Its first finding was its author's change.** The newest release when this
  guard was written was 1.13.1, and 1.14.0 was written and not yet cut. Held
  against the commit 1.14.0 was to be cut from, the change that added this
  guard failed it: two controls of `tooling/declaration-coverage` read the
  last line that guard prints, and the control requirement had turned their
  fixtures into runs that end on a finding, which printed no such line. The
  change's own proofs had been edited to fixtures that pass. The guard now
  ends every run by saying what it read.
- **The one weakening this repository has recorded would have passed.** In the
  arc before this one a rewrite of `tooling/workspace-boundary` stopped
  reading a script that holds a NUL byte, and no notification named it. Held
  against 1.13.1, the commit that carried it passes this guard: 89 of 94
  declarations confirmed, five stricter, none lost. The proofs released with
  1.13.1 never planted such a script. That is [B1], on this repository's own
  history, and it is why a change to a guard needs a reader who is not its
  author.
- **Four states no change could clear.** Read refusal by refusal, asking what
  change clears each, the first design had four with no answer: released
  proofs or a released roster that no longer pass against their own release
  on this system, a failure that names no declaration, and released proofs
  that print none. The last would have refused every change in any project
  whose own test script is silent when it passes, from the commit after its
  first release. Each ends with the gate switched off. Each now has a way on
  that is written in the change.
- **A command that failed was read as an answer.** Read call by call, asking
  of each thing the guard asks of git what it concludes when the call fails,
  sixteen calls concluded "nothing there": no release, no uncommitted work, no
  tag on the commit, no earlier release. On a line that says
  `--until-first-release`, the first of those is a pass. SESSION_26 had found
  the same fault in the pre-push scan, and this guard was written afterwards
  with it. In the same reading: the change's roster was read by the change's
  own `check-gates.sh`, the one reader in the comparison a change could edit.
- **An existing project has releases before it has proofs.** The first design
  refused on any release that held neither a proof script nor a roster. A
  project adopting the methodology with tags already in its history would have
  had a failing gate from its first day until its next release. Found while
  writing down what an adopter does.
- **A release that one system cannot run.** The first run of this guard at an
  enforcement point, on three systems, passed on two. On macOS it refused: the
  proofs released with 1.13.1 do not pass against 1.13.1 under bash 3.2, so
  they show nothing there. The whole waiver that answers that refusal was a
  finding on the two systems where those proofs pass. *Four states no change
  could clear*, above, had been read one system at a time, and this was a
  fifth, made by the matrix. A waiver may now be written for one system.
