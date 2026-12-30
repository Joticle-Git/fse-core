# declaration-coverage — every declared blind form is accounted for

```bash
bash tooling/declaration-coverage/check-declaration-coverage.sh [--root PATH] [--guard NAME]
# 0 = every declared form proven or justified | 1 = finding | 2 = cannot run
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
→ **proven**: `prove.sh` carries a declaration whose text begins with `[B1]`, so
the form has a fixture and the fixture is run.

```
#   - [B4 unprovable: a write that left no artifact leaves nothing for a
#     fixture to contain] anything outside the working tree ...
```
→ **justified**: the tag states why no fixture can exist.

An untagged form is a finding. A tag that is neither proven nor justified is a
finding. `unprovable` with no reason after the colon is a finding — unprovability
asserted without argument is the same move as a restated invariant, and USO 18
already rules on that.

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
