# fse-doctor — conformance validator + structural pass

`fse-doctor` reads a holding's `FSE_CONFORMANCE.md`, validates it, reports how far
its pin has drifted from fse-core, and enforces the bindings the holding declared.

It is the enforcement half of the pin/conformance model. `FSE_CONFORMANCE.md`
records the choices; fse-doctor is what makes them cost something to ignore. A
binding nothing checks is a comment.

It lives in fse-core — not in a stack extension — because the parser and the
schema must stay version-locked. A holding pins one tag and gets the rules *and*
the matching enforcer: `fse_core_pin: v1.3.0` fetches both at `v1.3.0`. A parser
versioned separately from the schema it parses is the exact drift this model exists
to kill. `v1.3.0` is the first release that holds a doctor, and a pin on an earlier
one is refused: through 1.15.0 this paragraph gave `v1.2.1` as its example, a
release with no doctor in it to fetch.

Zero dependencies beyond `bash`, `awk`, `sed`, `grep`, `git`, `curl` — fse-core has
no build and takes no runtime dependencies.

## Usage

Run from a holding's bedrock root:

```bash
tooling/fse-doctor/fse-doctor.sh
```

| Flag | Effect |
|------|--------|
| `--file PATH` | Explicit conformance file (default `<root>/FSE_CONFORMANCE.md`) |
| `--root PATH` | Holding root to scan (default: git toplevel, else cwd) |
| `--no-net` | Skip the pin-drift fetch (offline / air-gapped CI) |
| `--quiet` | Findings only — no header or clean line |

As a gate (CI step, or a `pre-push` hook alongside `secret-scan`):

```bash
tooling/fse-doctor/fse-doctor.sh --quiet || exit 1
```

## The three layers

**Layer 1 — schema → FAIL.** The file must be parseable and complete:
`conformance_schema` supported; `holding` present; `fse_core_pin` an exact
`vN.N.N` tag; `last_rebase` / `last_doctor` UTC `YYYY-MM-DD`; `sql_layout` ∈ `A|B`;
`cross_module` ∈ `raw-sql|contracts|both`; `css_prefix` and `reference_seed_home`
present, and no field written twice. Ledger hygiene: every entry carries an id; ids
unique and `DEV-NNN`-shaped, `rule`/`summary`/`reason` present, `status` ∈
`accepted|remediation-planned`, and `remediate_by` required **iff** status is
`remediation-planned` (and meaningless when `accepted`). See
[How the ledger is read](#how-the-ledger-is-read).

It must also have been filled in. See [A value nobody set](#a-value-nobody-set).

What is read is the first fenced `yaml` block in the file. A second one beneath it is an
illustration, whatever it holds, and nothing is asked of it.

**Layer 2 — pin drift → WARN.** Fetches fse-core's tags and reports how many
releases behind `fse_core_pin` sits, so the rebase ritual has a trigger instead of
a vibe. A pin naming a tag that does not exist is a **FAIL**. Requires fse-core to
be reachable and **public** — holdings fetch unauthenticated.

**Layer 3 — structural → FAIL.** Enforces the declared bindings against tracked
files (build output and vendor trees are never scanned):

| Rule | Check | Blind spot |
|------|-------|------------|
| USO-01 | No `TODO` / `FIXME` / `NotImplementedException` markers | Keyed to those three spellings. Blind to any other marker (`HACK`, `XXX`, `NotSupportedException`), to a stub carrying no marker at all — an empty body, a bare `return null` — and to whole files: `.md`, `.txt`, and every path containing the substring `fse-doctor` or `secret-scan` are skipped before the scan |
| USO-08 | No hard-coded hex / `rgb()` / raw `px` in `.css/.scss/.cshtml/.razor`. The file that *defines* the `css_prefix` tokens is exempt automatically | Keyed to four extensions and to a value-position match after `:`. Blind to visual literals in `.js/.ts/.jsx/.tsx/.vue` or any unlisted template type, and — because the token exemption is whole-file, not line-scoped — to *every* literal in an in-scope file that declares one token anywhere |
| USO-13 | Layout **A**: `db/{Module}/{NNN}_{verb}_{object}.sql`, verb ∈ `create,alter,seed,drop,fix,verify`; a flat `db/migrations/` under layout A is a mixed-layout violation. Layout **B**: `db/migrations/{NNN}_{topic}.sql` (plus `db/_meta/`) | Keyed to filenames under `db/`. Blind to SQL held anywhere else, to file *contents* entirely, and to schema applied by an ORM or migration tool instead of a file — the case USO 13's first clause exists to forbid. Depth is **not** a blind spot: the collector's `case` globs match `/`, so scripts at any depth under `db/` are collected |
| claims | Every file listed in `tier2_present` must actually exist | Keyed to the literal path string. Blind to a file that exists but is empty, stale, or a stub |
| claims | Where `FSE_STATE.md` at the root states an FSE version in its version field, it is the pin's. The roster published to a project switches the version guard off there, with the words that the pin is read by fse-doctor; this is where the two copies of that one fact are held together | Keyed to one field: the first line that, past its list mark and emphasis, begins `FSE Version:`. Blind to a stale number anywhere else in the file, to one written beside the pinned number in the same field, to a second such field further down, to a field holding no number at all — the template's slot — and to a state file that is not at the root |
| bindings | `reference_seed_home` should resolve (**WARN** — a holding may have no standing seeds yet) | Keyed to directory existence. Blind to an empty or abandoned seed home |

Two bindings are held to their form and to nothing else. `cross_module` must be one of
its three values, and no check here reads a tree against the one chosen: a project that
declares `contracts` and reads another module's tables with raw SQL is not found.
`css_prefix` is matched as the text it is. Through 1.15.0 it was written into a pattern as
it stood, so a prefix of `.*` matched every line of every stylesheet, exempted each one
from USO-08 as a token file, and left the run clean under a warning.

The subject set is `git ls-files` minus build and vendor paths, so every layer above is
blind to untracked files by construction. A subject set that comes out empty is not a
clean one. A root that is not inside a git repository, a repository that tracks nothing,
and one whose every tracked file is under a build or vendor path each end the run with
exit 2, and a clean run says how many tracked files the pass read and how many it left
out. Through 1.15.0 each of the three was read as no files, and reported clean.

Names are taken exactly as git holds them.
Through 1.13.1 they were taken as git prints them, and it prints a name holding a
character outside ASCII quoted and escaped: a file so named was looked for under the
escaped name, not found, and skipped without a word.

The two rules that read a file's content — USO-01 and USO-08 — read it as bytes: under
the C locale whatever locale the doctor was started in, and with the NUL bytes taken out
first. A marker in a file holding a stray NUL byte, or in a source file saved as UTF-16,
is reported at its line. Through 1.13.1 the first was reported at no line, and under a
UTF-8 locale a marker on a line holding a byte that is no character was reported the
same way: `grep` answers such a line with a notice in place of it.

Blind spots are stated because USO 14 requires it: a guard that must key on a name, a
spelling, or source text states the form it cannot see, and ships with a known violation
written in that form. Those violations are planted and run by
`tooling/blind-spot-proofs/prove.sh`, which asserts that every form declared blind here
stays silent and that every paired control fires. A declaration contradicted by
observation fails that script.

## A value nobody set

Every value in a conformance file is a statement about the holding: who it is, which
release it follows, since when, and what it chose. A file copied from the template and
never opened makes those statements on nobody's behalf. From 1.3.0 to 1.13.0 the template
shipped a value in every field, each valid by its form, and the doctor reported the file
clean as it shipped. 1.13.1 turned the pin and the two dates into placeholders. The rest
stayed until 1.15.1, which is also where the doctor began to refuse what the earlier
templates carried:

| Refused | Because |
|---------|---------|
| `holding: ExampleHolding`, or the template's slot | The example name the template carried through 1.15.0. It is nobody's |
| `fse_core_pin` on a release earlier than `v1.3.0` | A release that holds no doctor cannot be the pin of a project that is running one. `v1.0.0` was the template's default through 1.13.0 |
| `last_rebase` or `last_doctor` earlier than `2026-07-26` | The day the first release to carry a conformance file and a doctor was cut. Nothing was rebased, and no doctor ran, before it. `2026-01-01` was the template's default through 1.13.0 |
| A deviation whose `summary` or `reason` is the example's own text | An instruction to the reader, recorded as a departure the holding accepted |
| A binding left as the template's slot | From 1.15.1 each of the four is published in square brackets, with no value to mistake for a choice |

The template now ships only what is true of a project that has decided nothing: no
deviation recorded, and no Tier 2 file present. `tooling/adoption-rehearsal` asks this
doctor about the template as published, before it fills a slot, and fails unless every
value the block states is refused by the name of its field.

**What this cannot see.** A refusal is keyed to the values the template shipped and to
two facts about the release history. Each form below is valid, cannot be told from a
decision, and is planted in `tooling/blind-spot-proofs/prove.sh`:

- a pin on any release from `v1.3.0` on that the project does not follow — and, under
  `--no-net`, one that does not exist;
- a date on or after `2026-07-26` that is not the day it happened, one that has not come
  yet included. The floor is the date the changelog gives 1.3.0, which is the date of its
  commit where the commit was made. By UTC, which the two fields are written in, that
  commit falls on `2026-07-27`. So the floor is a day lower than it could be: it lets
  that one day through, and refuses no day that was possible;
- a binding left at an example an earlier template shipped: `--ex-`,
  `src/Database/Seeds/`, layout `A`, `raw-sql`. A wrong prefix or layout is usually loud
  in the structural pass, a wrong seed home is a warning, and a wrong `cross_module` is
  nothing;
- the example holding name in another spelling;
- the example deviation with its two instructions reworded, or with a summary and a
  reason of its own under the example's `date`. An entry's date is held to its form only:
  what the date is the date of has never been defined, and a departure may be older than
  the file that records it.

A project that adopted before 1.13.1 runs the doctor it copied then, and nothing here
changes what that doctor reports. `CHANGELOG.md`, under 1.15.1, says what such a project
checks by hand.

## Deviations suppress findings — but only if scoped

A deviation with a `scope:` glob suppresses structural findings whose path matches,
**and only for the USO named in its `rule:`**. A deviation with no scope is
advisory: findings are still reported. An empty or decorative ledger suppresses
nothing. This is what stops the ledger from becoming a place to write "we know" and
move on.

```yaml
deviations:
  - id: DEV-001
    rule: USO-08
    summary: legacy hero styles predate tokens
    reason: shared with a vendor bundle; cannot retheme yet
    status: accepted
    scope: "wwwroot/css/legacy-*.css"   # USO-08 findings under here are suppressed
    date: 2026-08-14
```

Globs support `*` (within a path segment), `**` (across segments), and `?`.

### How the ledger is read

A line at a time, one entry to a block, as the example above is written. This is not a
YAML parser. It reads a ledger written one way, and what it cannot place it reports:

- **An entry opens at a list mark**, whatever key follows the mark, and its `id` is read
  wherever in the entry it is written. A list mark indented deeper than the first one in
  the ledger is inside an entry, and opens nothing. A list mark followed by nothing but
  a comment, a tag or an anchor is a mark alone. One followed by a second mark is not:
  the second mark is the entry's first line of content.
- **The fields of an entry are the lines at the column of its first line of content.**
  What is indented deeper is inside one of them, and is not read: a list, a field that
  holds fields of its own, or the later lines of a longer value. The first line of
  content fixes the column whatever it is. Where it is a list mark, a question mark or
  a colon, the entry is a list, or a key or a value written out under a mark of its
  own: what stands deeper is inside that and is not read, and an entry that holds
  nothing else is reported as one that states no `id`. **A line that stands short of
  that column is a finding**, and it ends the entry: nothing beneath it is read until a
  list mark opens the next.
- **The ledger is indented with spaces.** A line is placed by the column it stands at,
  and a tab is one character that an editor shows as several. A line indented with one,
  or a list mark followed by one, is a finding, said once for the ledger, and it ends
  the entry it stands in.
- **A value is written on one line.** One that opens a quotation mark, a bracket or a
  brace and does not close it on the same line is a finding. To a YAML parser such a
  value runs on to the line that closes it, wherever the lines between stand, and this
  reader cannot tell which of them are its text: a list mark among them can stand
  inside the value. The entry it stands in is not read, and neither is anything beneath
  it in the ledger. The entries above it stand as they were read. A value that has to
  run over lines is written as a folded or a literal block, `>` or `|`.
- **A line is read from its start as YAML reads it**, to find what it states: past a
  list mark, past the question mark and the colon with which YAML writes a key and its
  value out in full, past a tag or an anchor, and past a key, however the key is
  written. Whatever is left open there is the finding above: a value, an item of a
  list, or a key written after a question mark. Plain words end at a comment, and what
  a comment holds is neither a key nor a value: a mark written there opens nothing.
- **The text of a value is held to none of this.** Inside an entry, what stands deeper
  than the key a value is written after, or than a tag or an anchor before that key,
  is the rest of that value: a folded or a literal block, or a plain value written
  over lines. For an item written straight after its list mark, the text is what
  stands deeper than the mark. So an entry written as text, `- |` and the lines
  beneath it, has no fields: it is reported as an entry that states no `id`. What
  stands deeper than a line that states a key and no value is structure: it is not
  read, and the rules above hold for it.
- **A value ends where YAML ends it**: at the quotation mark that closes it, or at the
  first `#` that follows a space. Inside double marks a backslash and the character
  after it are read together, so a mark written after one does not end the value.
  Inside single marks a doubled mark does not. Nothing else a value writes with a
  backslash is interpreted.
- **An entry that states no `id` is a finding.** So is a field of an entry written with
  no entry open, and so is anything on the `deviations:` line itself that is not a way of
  writing none. Each of these records none: `deviations: []`, `deviations:` with nothing
  beneath it, and `deviations: ~` or `null`, which is how YAML writes no value. **A line
  that says none, with anything but comments beneath it, is a finding**: they are the
  brackets the template publishes, left in place above a first entry. The entries
  beneath are still read, so that the line is the one thing to repair.
- **A field written twice is a finding**, and the first is the one read: a key at the
  margin of the block, a key among the bindings, or a field of one entry. A block written
  twice at the margin is read once. A file with several authors comes to hold one when
  two changes to it are merged.
- **The ledger ends at the next key at the margin**, however that key is written, and
  so do the bindings.

Outside the ledger, a value opened and not closed on its line is a finding too, said
once. The values there are read as they were.

Through 1.15.0 an entry opened only at a line beginning `- id:`, every field line went to
whichever entry was open, and a line was a field wherever it stood. Each row below was
observed against the doctor of that tree, and each with nothing said:

| The ledger held | Through 1.15.0 | From 1.15.1 |
|-----------------|----------------|-------------|
| A second entry written with another key first, such as `- rule:` | Its fields went to the entry before it. A scope written for one rule was applied to another: a finding nobody had accepted was suppressed, and the accepted one was reported | Each entry keeps its own fields |
| A first or only entry written that way; one with no `id`; one written in braces on one line, or with each key in quotation marks; fields with no list mark; a ledger written in brackets on the `deviations:` line | Dropped. It suppressed nothing, and none of the hygiene above was asked of it | Read where it can be, and a finding where it cannot |
| A `scope` written inside a field of an entry, in a list or among fields of its own; or a second `scope` line | The last `scope` written was the entry's, wherever it stood. One naming every path suppressed every finding of the rule, and the run ended clean | What is inside a field is not read, and a second line is a finding |
| A `scope` a column short of its entry's fields; or indented with tabs, so that it reads as part of the field above it; or beneath a key at the margin written with a capital, after the ledger | It was the entry's scope | A finding in the first two. In the third the ledger has ended, and the line is no part of it |
| A value, or a key written after a question mark, that opens a quotation mark, a bracket or a brace and closes it on a later line | Each line between was read as a line of its own. One that reads `scope` and every path, inside a summary that ran over three lines, was the entry's scope, and the run ended clean. So was the scope of a whole entry written inside such a value | A finding. Neither the entry nor anything beneath it is read |
| The empty brackets, or a tilde, left on the `deviations:` line above the entries | The entries were read | A finding, and the entries are still read |
| A second `deviations:` block at the margin | Both were read as one ledger | A finding, and the first is the one read |
| A comment that holds a quotation mark, after a value | The comment stayed in the value. A date or a status followed by one was refused as malformed, and a rule or a scope followed by one matched nothing: the scope was dropped | The value ends before the comment |

A ledger written as the example above is — every entry beginning `- id:`, its fields
beneath at the column of `id`, each written once and on its own line, indented with
spaces — is read exactly as it was. Fields written deeper than the `id` were read
through 1.15.0. They are not fields of the entry, to this reader or to a YAML parser,
which refuses the file, and each is reported missing.

Some things a ledger may hold are valid YAML and are findings, by decision. These are
the ones known:

- an entry written in a way the reader does not take: in braces on one line, with
  each key in quotation marks, with each key written out in full after a question
  mark, or with a space before each colon. It is reported as one that states no `id`;
- a quoted value wrapped over lines, and one in brackets or braces written over lines;
- a plain value begun on the line after its key and written over several lines, where
  a later line stands no deeper than the first and begins with a quotation mark, a
  bracket or a brace it does not close.

After either of the last two, every finding that the entries beneath it scoped is
reported until the value is written on one line, or as a folded block.

**What this cannot see**, each planted in `tooling/blind-spot-proofs/prove.sh`:

- a field of an entry that the reader does not know is passed over, whether written
  once or twice. A known field misspelt is one of those, and so is one whose key is
  written in quotation marks, followed by a space before its colon, or written out in
  full with a question mark and a colon. It is loud only through what goes missing: a
  status, a reason, or a suppression, and an entry written so throughout is reported as
  one that states no `id`;
- a folded or a literal value, and a plain one written over lines, is read as its first
  line. A value written on the line after its key is not read at all, and its further
  lines are taken for its text only where they stand deeper than its first;
- what is inside a field of an entry is not read, and neither is what stands inside
  brackets or braces. A `scope` written as a list of globs, over lines or on one, scopes
  nothing, and the findings it was meant to cover are reported;
- a value written after a tag or an anchor is read with the tag or the anchor in it. A
  scope written so matches nothing;
- a ledger that no YAML reader accepts can still be read, and can still end clean. A
  second entry whose list mark stands a column short of the first's is read like any
  other. The text of a plain value is passed over whatever it holds, and a line there
  shaped like a key, which YAML does not allow in that place, draws no finding;
- the bindings are read a line at a time, at whatever depth and however indented. A
  binding written inside another key among them is read as the binding, and a tab
  there is not reported.

## Exit codes

| Code | Meaning |
|------|---------|
| 0 | Clean — warnings may still print (pin drift, missing seed home) |
| 1 | Findings — schema errors, or structural violations no deviation scopes |
| 2 | Cannot run — a usage error, no conformance file, no fenced `yaml` block in it, or no tracked file for the structural pass to read |

## Scope, honestly

Most Universal Standing Orders are not mechanically checkable. The ones that are appear
in the Layer 3 table above — USO-01, USO-08, USO-13 — and credentials (USO-07) are
covered by `tooling/secret-scan`. The full roll lives in fse-core's `FSE.md`; this file
names members rather than a total, so it cannot fall out of step with the roll as it
grows. The rest — "wait for explicit approval," provenance tagging, the Counter-Point
Protocol — are process rules no linter can audit. fse-doctor moves *some* conformance
auditing off human vigilance. It does not replace it, and a green run is not a claim
that the session followed the protocol.
