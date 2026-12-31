# workspace-boundary — nothing in the repository reaches outside it

Enforces **Universal Standing Order 19**. The order sets the default to refusal:
a session acts inside one declared root and reaches beyond it only where the plan
said it would, naming the path and what it is for.

```bash
bash tooling/workspace-boundary/check-workspace-boundary.sh [--root PATH]
# 0 = nothing tracked reaches beyond the root
# 1 = finding
# 2 = cannot run
```

## What it refuses to ask for

The obvious check for a boundary rule is to have the session state that it
stayed inside its root. USO 19 forbids accepting that, and the reason is USO 18's
argument applied to a new target: a recited invariant demonstrates nothing,
because the recital reads identically whether or not it is true, and the session
that wandered is the one with a motive to write it.

So this check never asks for a confinement statement and never accepts one. It
asks two answerable questions instead:

| | question |
|---|---|
| **reach** | does anything *tracked* name or resolve to a path outside the root? |
| **exceptions** | where a reach is declared, does the declaration say what it is **for**? |

An exception without a purpose is rejected. That is deliberate — USO 19 makes the
exception the evidence, so an exception recording only a path has recorded the
half that was never in question.

## Declaring an exception

One per line, in one of two lists:

```
<repo-relative-path><TAB><what it is for>
```

| List | Whose it is | What it may name |
|------|-------------|------------------|
| `tooling/workspace-boundary/EXCEPTIONS` | the guards'. It ships with them and is the same in every project that carries them | paths under `tooling/` only |
| `.fse-boundary`, at the root | the project's | any file the project tracks |

The lists are divided so that a project never edits a file it carries in order to
pass its own gate. A project that adopts these guards takes the first list as
published and writes the second. An entry in the shipped list that names a path
outside `tooling/` is a finding, so the two cannot be mixed by accident.

Three things make an entry fail, and each is reported:

- **no purpose** — the path alone;
- **a project's file in the shipped list** — the wrong list;
- **a file the repository does not track** — an exception for something that is
  not there is leave granted in advance to whatever later appears at that path.
  Before this was checked, a list carried into another project kept excusing a
  path that project did not hold.

An entry that fails excuses nothing: the file it names is read as if undeclared.

The entries shipped here are all the same case: files whose *source text*
contains out-of-root path literals because matching those literals is their job.
None reaches such a path at runtime. That distinction is one the checker cannot
draw by itself, and recording it is exactly what a stated purpose is for.

## What this cannot see

Per Universal Standing Order 14, clause 4. Each form is planted and run by
`tooling/blind-spot-proofs/prove.sh`.

- **The session itself — and this is the large one.** The check reads the
  repository, not the process. A session that writes to a path outside the root
  and commits nothing leaves no trace here, and this reports green. That gap is
  not closeable from inside a repository, and it is precisely why the order's
  evidence is the declared exception rather than this check alone. A VALIDATE-time
  sanitizer reading the working tree and staged diffs narrows it further; this
  does not.
- **Prose.** Only scripts and configuration are scanned. A path in a markdown file
  is not matched, on the reasoning that a document mentioning a path does not
  reach it. A human who reads the document and follows the path is outside
  anything here.
- **Runtime assembly.** `$HOME/.ssh` is matched. A path built from a variable set
  elsewhere, concatenated piecewise, or read from input is not. The matcher reads
  source text, not behaviour.
- **Relative traversal that escapes the root.** The matcher keys on absolute
  forms. Covered at VALIDATE by `tooling/path-sanitizer`, which resolves the
  traversal instead of matching it.
- **Untracked files.** The index is what is enumerated. Also covered by
  `tooling/path-sanitizer`, which reads the working tree.
- **History, siblings, and anything outside `--root`.**
- **What an excepted file goes on to hold.** An exception is for a file, not for
  a line. Once declared, every out-of-root literal in that file passes, including
  one added long after the purpose was written. The purpose is read by a person
  at the review that admits it and by nothing afterwards.

## Not checked, because git prevents it

A tracked path containing a `..` segment. git refuses such a path at index time —
`error: Invalid path`, by `update-index --cacheinfo` as well as by `add` — so the
condition is unreachable rather than merely unobserved.

An early draft of this check carried a control for it. The control was removed on
finding it could never fire, because an unprovable control reads in the output
exactly like a proven one, and the whole value of `prove.sh` is that the two are
told apart.

## Note on proving this one

Unlike `context-fence`, this guard passed on the repository that introduced it
from its very first run: fse-core has no tracked symlink and no out-of-root
literal outside the three declared files. That is the condition under which a gate
is most likely to be vacuous — nothing it has ever been run against made it fire.
`mcp-audit` established that passing for the wrong reason is indistinguishable
from passing.

Two details worth keeping. The symlink controls are planted **through git's
index**, not the filesystem, because Windows refuses `ln -s` without privilege and
a control that silently skips on one platform is a control nobody has run; git
stores a symlink target as the blob of a mode-120000 entry, which is the form the
check actually reads. And three of the nine declarations are *clean* cases,
including the same out-of-root reach as a firing control but declared with a
purpose — the pair that separates "the guard works" from "the guard rejects
everything".
