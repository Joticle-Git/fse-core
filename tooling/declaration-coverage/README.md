# declaration-coverage — every declared blind form is accounted for

```bash
bash tooling/declaration-coverage/check-declaration-coverage.sh [--root PATH] [--guard NAME]
# 0 = every declared form proven or justified, and every guard carries a control
# 1 = finding | 2 = cannot run
```

USO 14 clause 4 obliges a guard that keys on a name, a spelling, or source text
to state the form it cannot see **and** to carry the known violation it is proven
against. Until SESSION_25 nothing checked the second half.

## The audit that produced this

**50 blind forms declared across the guard set. 21 with a planted proof.**
Twenty-nine untested claims. Two guards — `notification-gate` and
`path-sanitizer` — declared five each and proved none.

The count was not the real defect. Some declared forms genuinely **cannot** be
planted: *"the session itself"*, *"anything outside the working tree"*, *"a client
configured to ignore its own ignore files"*. Those are true blindnesses that no
fixture can reproduce, and deleting them would be worse than leaving them
unproven, because the blindness is real.

But **"unproven because untestable" and "unproven because nobody tried" read
identically in a file.** A reviewer cannot tell them apart. That
indistinguishability is what this removes.

## The scheme

Each declared form carries a tag, unique within its guard, and resolves exactly
one of two ways:

```
#   - [B1] a credential in a file not shaped like one. ...
```
→ **proven**: a proof script carries a declaration whose text begins with `[B1]`,
so the form has a fixture and the fixture is run. Which proof script is the next
section.

```
#   - [B4 unprovable: a write that left no artifact leaves nothing for a
#     fixture to contain] anything outside the working tree ...
```
→ **justified**: the tag states why no fixture can exist.

An untagged form is a finding. A tag that is neither proven nor justified is a
finding. `unprovable` with no reason after the colon is a finding — unprovability
asserted without argument is the same move as a restated invariant, and USO 18
already rules on that.

## Where a proof stands

Two places count, and each belongs to someone.

| The guard | Its proofs |
|-----------|------------|
| ships with fse-core, and a project carries it | the harness, `tooling/blind-spot-proofs/prove.sh`, under the section named for the guard's directory |
| is the project's own | a script named `prove.sh` in the guard's own directory |

The harness is a carried file. A project does not edit it, so a project's own
check cannot keep its proofs there. Until SESSION_26 it had nowhere else: a
project that put a check of its own under `tooling/`, named it the way the
guards are named, and declared one form, failed this guard and could answer
only by editing a carried file, by calling the form unprovable when it was not,
or by switching the guard off. A `prove.sh` beside the check is a script like
any other under `tooling/`. It goes on the roster, and the roster guard fails
when it is on no line. A proof beside one guard does not count for another.

`tooling/adoption-rehearsal/check-adoption.sh` writes such a check and its
proofs into the project it rehearses. They are a few dozen lines, and the
shortest working example there is.

The closing line says how many forms are planted beside their guard. It also
names every directory under `tooling/` that holds no script named `check-*.sh`
or `pre-push.sh`: those were not read.

That line is the last one of every run, whichever way the run ends: how many
guards were read and how many of them carry a control, how many forms are
declared, planted, justified and unaccounted for, and what was not read. On a
run with findings it follows them, on standard error. Until 1.15.0 a run with
findings ended on advice and counted nothing. The ratchet found that: two
proofs released with 1.14.0 read the last line, and the change that added the
control requirement had turned their fixtures into runs that fail.

## A control for every guard

The scheme accounts for what a guard cannot see. It does not show that the
guard sees anything. A blind form is proven by the guard staying silent, and a
guard replaced by a script that checks nothing stays silent on everything: every
blind form it declared is still confirmed.

So each guard read here also has at least one **control**: a `catch`, the guard
seen firing on a violation that was planted. It stands where the guard's other
proofs stand — in the harness, in the section named for the guard's directory
and under the label its declarations use there, or in the `prove.sh` beside it.
A guard with none is a finding. USO 14 says an enforcement artifact is observed
failing on a known violation before it is trusted to pass; until SESSION_27
nothing checked that it had been.

`tooling/control-ratchet` is why it matters past the day a guard is written. It
holds a later change to what a release proved, and a control is the one proof
that stops passing when a guard is weakened.

## What a proof script prints

One line for each declaration it confirms, beginning with two spaces and `ok`:

```
  ok    <label> control: <the violation that was planted>
  ok    <label> blind: <the form the guard is declared not to see>
  ok    <label> clean: <the correct input that passes>
  ok    <label> refuses: <the subject the guard could not read>
```

The harness prints this form, and a project's own `prove.sh` prints the same.
`tooling/control-ratchet` compares these lines between a release and a change,
as text. The text of a declaration is therefore fixed by the script — no path,
no count taken from the tree, no date — and what a proof plants and expects is
in the script, not in a file beside it.

## What it found on the way in

- Two declarations were **false**: `path-sanitizer` B5 and `counter-point` B3 were
  declared blind and *fire* when tested. Both are loud directions, now recorded
  as such.
- Four fixtures **failed for the wrong reason** — `notification-gate` needs a
  version tag to bound an arc and the fixtures had none; `mcp-audit`'s deleted its
  config so the guard refused to report green rather than passing; two used flags
  the guard does not accept. A fixture failing for the wrong reason is the same
  defect as a guard passing for the wrong reason, and `prove.sh` caught all four
  as contradicted declarations.
- Fixture **labels held the form id rather than the guard name** in two sections,
  which is why the original audit undercounted. One label per guard is what makes
  the audit possible at all.

## What this cannot see

- **[B1]** a tag proven by a fixture that does not actually exercise the declared
  form — *unprovable: judging faithfulness is semantic, and a fixture asserting
  faithfulness would beg the question.* This reads tags, not fixtures.
- **[B2]** a blind form nobody wrote down — *unprovable: planting it is writing it
  down.* The deepest limit, and the same shape as the thing it checks: it audits
  declarations against proofs and cannot audit a guard against reality. The two
  forms missing from `workspace-boundary` were found by **testing** that guard,
  not by reading it.
- **[B3 unprovable]** an `unprovable` reason that is simply wrong — a form someone
  thinking harder could plant. No check can referee that. A reviewer can.
- **[B4]** a guard whose header uses an unrecognised comment style, read as
  declaring nothing. Mitigated by failing when a guard declares no blind forms at
  all, which is itself suspicious for a guard that keys on text.
- **[B5]** a guard this check does not recognise as one. A guard is found by the
  name of its script, and a directory whose script is named anything else is not
  read. The closing line names the directory; it cannot say whether what stands
  there is a guard. `fse-doctor` is one, and states its blind forms in its own
  README.
- **[B6]** a proof that is written and never run: a proof script that exits
  before the declaration, or one switched off on the roster. This reads that a
  declaration stands in a proof script, never that the script reaches it.
  Whether a proof runs is the roster's matter, where a script that is off says
  why.
- **[B7]** a blind-spot block written below the header. Declarations are read
  from the comment block at the top of a guard's script, down to the first line
  that is not a comment. One written further down is not read. A script that
  writes another script holds the other's header as text, and until SESSION_26
  that text was counted as the writer's own declarations.
- **[B8]** a second guard in one directory. A guard's header is read from the
  first script its directory holds under a name this check knows, and proofs and
  controls are counted for the directory. A second guard beside a proven one is
  covered by its neighbour. No directory in fse-core holds two; a project that
  gives each check a directory of its own, as the published roster's text asks,
  has none either.
