# FSE Conformance

FSE_CONFORMANCE.md is the machine-readable single source of truth for one holding's relationship to fse-core. fse-doctor parses the fenced yaml block below; a human reads it directly during VERIFY. Universal FSE rules are NOT restated in holding bedrock — they are fetched from fse-core at the pinned tag. This file records only what is local to the holding: the pinned core version, bindings, and the deviation ledger.

One holding maintains exactly one FSE_CONFORMANCE.md at its bedrock root.

## Schema

```yaml
# fse-doctor parses this block. Human reads it directly. Universal rules are not duplicated here.
# A value in square brackets is a slot: a decision this holding has not recorded. fse-doctor refuses each one until it is written.
conformance_schema: 1              # format version of THIS file; lets fse-doctor parse safely as the schema evolves
holding: "[holding identifier]"    # local, never a public value
fse_core_pin: vX.Y.Z               # exact fse-core tag fetched during VERIFY — fse-doctor refuses this placeholder
last_rebase: YYYY-MM-DD            # UTC date this holding last adopted a core version
last_doctor: YYYY-MM-DD            # UTC date fse-doctor last ran a structural pass

bindings:
  sql_layout: "[A or B]"          # A = per-module db/{Module}/ | B = flat db/migrations/ applied ledger
  css_prefix: "[--prefix-]"       # project CSS custom-property token prefix, written like --ex-
  cross_module: "[raw-sql, contracts or both]"
  reference_seed_home: "[directory of the standing seeds]"   # a path from the root, written like src/Database/Seeds/
  tier2_present: []               # list of Tier 2 files present, e.g. [FSE_POLICE.md, FSE_SCHEMA.md]

deviations: []                    # no departure recorded; the shape of an entry is shown under A deviation entry, below
```

## A deviation entry

`deviations: []` says this holding has recorded no departure from a core rule. That is true of a project on the day it adopts, which is why the block ships it. When there is a departure to record, the list takes entries of this shape:

```text
deviations:
  - id: DEV-001
    rule: USO-06                  # USO id or named core rule this deviation is measured against
    summary: one-line description of the deviation
    reason: why the deviation exists and cannot be removed now
    status: accepted              # accepted | remediation-planned
    remediate_by:                 # optional UTC date; only meaningful when status is remediation-planned
    scope: "src/**/Example/*.cshtml"   # optional glob; if present, fse-doctor suppresses matches here
    date: YYYY-MM-DD              # UTC date
```

The words after `summary:` and `reason:` are instructions, not values. fse-doctor refuses an entry that still carries either, and refuses the placeholder date.

## Field reference

- conformance_schema — Format version of this file itself, independent of fse_core_pin. Lets fse-doctor evolve parsing without breaking older holdings.
- holding — Local holding identifier. Never a public value. Published as a slot; fse-doctor also refuses `ExampleHolding`, the value this template carried through 1.15.0.
- fse_core_pin — The exact fse-core tag this holding conforms to. Universal rules are fetched at this tag during VERIFY from the canonical raw source (raw.githubusercontent.com/Joticle-Git/fse-core at the pinned tag). fse-core must remain public: holdings fetch unauthenticated, so making it private breaks every holding's VERIFY. The gap between this pin and the latest fse-core tag is what fse-doctor reports.
- last_rebase — UTC date the holding last adopted a core version via the rebase ritual.
- last_doctor — UTC date of the last fse-doctor structural pass.
- Neither date can be earlier than 2026-07-26, the day the first release to carry this file and a doctor was cut, and the pin cannot name a release earlier than that one, v1.3.0. fse-doctor refuses both: `v1.0.0` and `2026-01-01` were this template's defaults through 1.13.0, and a file that still carries them was never filled in.
- bindings — The per-holding choices that universal rules leave open. Authoritative. This is where drift dies: a binding is a recorded choice a linter enforces, not a thing each holding reinvents.
- bindings.sql_layout — Exactly one layout per holding (A or B). A holding with an existing applied, checksummed migration ledger is B and stays B.
- deviations[] — The deviation ledger. Each entry is one accepted or planned departure from a core rule. Written one entry to a block, as shown above: each begins with a list mark and carries an id, its fields stand beneath at one column, indented with spaces, and each field is on a line of its own, with its value on that line, written once. fse-doctor reads the ledger a line at a time and is not a YAML parser: an entry with no id, a field written twice, a line that stands short of its entry's fields or is indented with a tab, a value that opens a quotation mark, a bracket or a brace and does not close it on its line, and a ledger written on the deviations line itself are each a finding, and a list or a longer value inside an entry is not read. A value that has to run over lines is written as a folded block.
- deviations[].scope — Optional glob. When present, fse-doctor treats matches under it as known and suppresses them. When absent, the deviation is advisory only and fse-doctor still flags matches.

## Rules

- This template ships only what is true of a project that has decided nothing: no deviation recorded, and no Tier 2 file present. Every decision is a slot or a placeholder, and fse-doctor refuses each until it is written. A file copied from here and never opened does not pass.
- Universal FSE rules are never restated in this file or in holding bedrock. They live once in fse-core at the pinned tag.
- Exactly one sql_layout per holding. The binding is authoritative; an applied checksummed ledger stays on B and is never broken into per-module folders.
- A deviation without a scope glob is advisory: fse-doctor still reports matches. A deviation with a scope glob suppresses matches under that glob. An empty or decorative ledger provides no suppression.
- warning_baseline is NOT recorded here. It lives in FSE_STATE.md as its single source of truth.
- This file is edited only during the rebase ritual or when a deviation is added, accepted, or resolved — never mid-build.
