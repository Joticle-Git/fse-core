# workspace-boundary — nothing in the repository reaches outside it

Enforces **Universal Standing Order 19**. The order sets the default to refusal:
a session acts inside one declared root and reaches beyond it only where the plan
said it would, naming the path and what it is for.

```bash
bash tooling/workspace-boundary/check-workspace-boundary.sh [--root PATH]
# 0 = no file it read names a path outside the root
# 1 = finding
# 2 = cannot run — including a repository in which it finds no file to read
```

Its closing line says how many files it read. It reads files by name, and looks
for a set of forms; both are described below, with what falls outside each.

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

## What it reads, and what it reads for

**Files, by name.** The last component of a tracked path is matched against one
list: shell, PowerShell and batch scripts; JSON, YAML, TOML, INI and `.config`
files; `.env.example`; Python, JavaScript and TypeScript, C#, Ruby, Go, Rust,
PHP, Perl and Lua source; `Makefile`, `*.mk` and `Dockerfile`. The list is the
`SCANNABLE` line of the script.

**Forms, as a set.** A line is a finding when it holds one of these:

| Form | Examples |
|------|----------|
| a home directory, however it is spelled | `/home/…`, `/Users/…`, `/root/…`, `~/…`, `$HOME`, `${HOME}`, `C:\Users\…`, `%USERPROFILE%`, `$env:USERPROFILE`, `$USERPROFILE` |
| a per-user application or configuration directory | `%APPDATA%`, `%LOCALAPPDATA%`, `$env:APPDATA`, `$XDG_CONFIG_HOME` |
| the system's configuration | `/etc/…`, `/private/etc/…` |
| the system's data and mounted volumes | `/var/…`, `/opt/…`, `/srv/…`, `/mnt/…`, `/Volumes/…`, `/Library/…`, `/proc/…`, `/run/secrets/…`, `%ProgramData%` |
| a shared temporary directory | `/tmp/…`, `$TMPDIR`, `%TEMP%`, `$env:TEMP` |
| a drive, whatever its letter | `D:/…`, `E:\…` |
| a file URL | `file:///…` |

The first forms this guard shipped with — the home directories, `/etc/`, and
three Windows profile variables — match anywhere in a line, as they always have.
Everything added in 1.14.0 matches only where a path starts, so `$work/tmp/x`,
`src/opt/lib` and `https://host/var/x` are not findings. The set is the `OUT_RE`
line of the script.

**One list and one set, in two guards.** `tooling/path-sanitizer` reads the same
files for the same forms. Both lines are written identically in the two scripts,
and the proofs fail when they differ. Through 1.13.1 they were two lists: this
guard read scripts and configuration, the sanitizer read source code as well and
left an absolute path in a tracked file to this guard. A tracked source file
naming a home directory was read by neither, and each guard's text said the
other read it.

**Which copy.** Names are taken from the index, exactly as git holds them. The
copy read is the working tree's, so a reach added and not yet committed is
seen. Where the working tree holds no copy — a file removed and not staged — the
index's copy is read. A file with nothing in it is not read, and the closing
line counts it.

**As bytes.** A file is read as the bytes it holds, under the C locale whatever
locale the guard was started in, and with its NUL bytes taken out before the
forms are looked for. Three things follow. A script holding one stray NUL byte
is read: `grep` calls such a file binary, and the closing line says how many of
those there were. Text saved as UTF-16 or UTF-32, which is what some Windows
editors write, is read: with the NUL bytes out it is the bytes of its text, line
for line. And a line holding a byte that is no character in the locale is
quoted as the line it is; under a UTF-8 locale `grep` answers such a line with
a notice in place of it, and reads no further in the file. Nothing is decoded.
A character outside the ASCII range is left as its bytes, and in UTF-16 those
can spell a form the text does not hold; a finding of that kind is loud, and is
answered by a declared exception like any other.

**The same answer wherever it is started.** The verdict is a function of the
repository. It does not depend on the directory the guard is run from, on what
stands beside the checkout, or on whether a symlink's target has been created.
That had to be made true: see the note on proving this one, below.

**Loud, by design.** The matcher reads text, not behaviour, so it reports some
lines that reach nowhere: a path inside a container in a volume mapping
(`-v data:/var/lib/x`), a path on another host (`host:/etc/x`), a single letter
before `:/` that is not a drive (`sed 's:/a:/b:'`), a variable whose name merely
begins with one it knows. Each costs a declared exception. The alternative is to
parse every language it reads.

## How a symlink is judged

A tracked symlink is read from the index: its name, and its target from the
object the index holds for it. Where it leads is worked out as text — the link's
own directory, then each part of the target, with `/` and `\` both read as
separators.

| Target | Verdict |
|--------|---------|
| rooted — `/etc/passwd`, `C:\Users\…`, `\Windows\…`, `//server/share` | finding |
| climbs above the root — `../../outside/x` | finding |
| passes through another tracked symlink and then climbs | finding: where it lands cannot be read without following it |
| stays inside the root | passes, whether or not what it points at exists |
| cannot be read — the index names an object the repository does not hold | exit 2 |

A symlink finding cannot be excepted. An exception is for a file that is read
by name; a link that leaves the root is not one.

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
- **Prose.** A path in a markdown file is not matched, on the reasoning that a
  document mentioning a path does not reach it. A human who reads the document
  and follows the path is outside anything here.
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
  at the review that admits it and by nothing afterwards. The wider the set of
  forms, the more this matters: a false match costs a whole file's exception,
  and that file is then unread.
- **A file named otherwise.** The list of names is fixed. A reach in a `.java` or
  a `.tf` file, in a `Jenkinsfile`, in SQL, is not read — by this guard or by
  `tooling/path-sanitizer`, which reads the same list. The closing line says how
  many files were read. It cannot say which were not.
- **An absolute path under a root the set does not hold.** Program locations —
  `/usr/`, `/bin/`, `/dev/`, `/sys/` — are not matched, because nearly every
  script names one; `cp /usr/share/x .` is therefore not seen either. Nor is
  `/media/`, which is also the commonest address prefix in web code; a root with
  nothing after it, as in `tar cf x.tar /etc`; a network share; or an
  environment variable the set does not list.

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
literal outside its declared files. That is the condition under which a gate
is most likely to be vacuous — nothing it has ever been run against made it fire.
`mcp-audit` established that passing for the wrong reason is indistinguishable
from passing.

It was vacuous in ways that first run could not show, and each was found later
by running the guard somewhere else. Through 1.13.1 it listed files in the form
git prints them, so that a script with an accented name was looked for under an
escaped name, not found, and skipped. It decided where a symlink led by changing
directory along the target, so that a link to `../repo-secrets/key` passed
wherever a directory of that name stood beside a root named `repo`. And during
the work on 1.14.0 it briefly shared a way of walking the list of names that the
shell expanded against the directory the guard was started in; that copy was
never committed, but `tooling/path-sanitizer` had shipped with it. None of the
three is visible from the repository that wrote the guard. The proofs now
include a fixture run **from inside** a project whose top directory holds a file
of every name on the list, built from the list itself.

Two details worth keeping. The symlink controls are planted **through git's
index**, not the filesystem, because Windows refuses `ln -s` without privilege and
a control that silently skips on one platform is a control nobody has run; git
stores a symlink target as the blob of a mode-120000 entry, which is the form the
check actually reads. And the proofs include *clean* cases beside the controls
— the same out-of-root reach as a firing control but declared with a purpose,
and the name of a listed root where no path starts — the pairs that separate
"the guard works" from "the guard rejects everything".
