# context-fence — the read surface

Enforces VERIFY step 6: *what the session must not read is excluded before the
reading starts.*

```bash
bash tooling/context-fence/check-context-fence.sh [--root PATH]
# 0 = the read surface excludes what it must
# 1 = finding
# 2 = cannot run
```

## Why this is a VERIFY step and not a VALIDATE one

Every other guard in `tooling/` asks whether something that was written is
correct. This one asks what the session is permitted to read, and it is the only
question in the protocol that cannot be answered late. Once a secret has entered
a context window it has left the file that was protecting it: it is in the
transcript, in the provider's logs, and in whatever the session writes next. No
VALIDATE step can put it back. VERIFY is the only phase that runs before the
reading starts, so that is where the question is asked.

## Two assertions, deliberately different in kind

| | what it asks | what it catches |
|---|---|---|
| **exposure** | is a secret-shaped file readable right now? | a `.env` committed to the repository; a `*.key` excluded by nothing |
| **coverage** | are the required patterns declared at all? | nothing yet — which is the point |

Coverage is the preventive half, and it is the half worth having before anything
has gone wrong. A repository with no `.env` today and no `.env` rule will index
one the day somebody creates it. Exposure alone would report green until then.

`.gitignore` does not substitute for this. `.gitignore` governs what is
committed; the read surface governs what is read. A file can be absent from
version control and still be pulled into a context window on the next broad
read. The two lists overlap because the same files are usually wrong on both
counts, not because either implies the other.

## Required patterns

`.env` · `*.pem` · `*.key` · `*.p12` · `*.pfx` · `id_rsa` · `*.keystore`

Declared by any of `.claudeignore`, `.cursorignore`, `.aiignore`, `.gitignore`.
Projects add their own; this is a floor, not a ceiling. Filenames vary by client
and by year, so they live here — where they can be corrected without a version
event — rather than in the methodology block.

## What this cannot see

Per Universal Standing Order 14, clause 4. Each form below is planted and run by
`tooling/blind-spot-proofs/prove.sh`.

- **A credential in a file not shaped like one.** The list above is a list of
  *names*. An API key pasted into `config.json`, `notes.md` or a test fixture is
  not matched and not found. This check narrows the read surface; it does not
  search it. `secret-scan` searches content, and the two are not substitutes.
- **The client itself.** It reads ignore *files*. A client configured to ignore
  them, or one that indexes a path regardless of what they say, is invisible
  here. What the fence proves is that the declaration is right — not that
  anything honoured it.
- **Ignore syntax it does not implement.** The matcher globs a pattern against a
  file's name and path. It does not implement negation (`!`), directory-anchored
  semantics, or `**` across segments. A file a real client excludes by one of
  those forms reads here as exposed: loud, and safe. The dangerous direction is
  the reverse — an over-broad declared pattern can mark a file covered when the
  client would not exclude it.
- **Anything but the working tree.** Not history, not a sibling checkout, not a
  path outside `--root`. A secret in an earlier commit is `secret-scan`'s
  question.

A secret-shaped file that is tracked or unignored is **not** a blind spot. That
is the finding, and it exits 1.

## Note on proving this one

The first green run of this check, in the repository that introduced it, found
zero secret-shaped files — so the branch that decides whether a protected secret
*reads* as protected never executed. A guard proven only against violations can
pass while its main path has never run; `mcp-audit` did exactly that, with two
faults masking each other and every control firing for the wrong reason. The
declarations in `prove.sh` therefore include three clean cases with real
secret-shaped files present, not only the four violations.
