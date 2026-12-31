# path-sanitizer — what the change reaches (VALIDATE step 2)

```bash
bash tooling/path-sanitizer/check-path-sanitizer.sh [--root PATH] [--staged-only]
# 0 = nothing in the change reaches out | 1 = finding | 2 = cannot run
```

Its closing line says how many files it read, and how many it did not and why:
holding a declared exception, over the scan ceiling, or with nothing in them. A
working tree in which it read no file, and none was excepted, is exit 2. With
`--staged-only`, a change that stages no such file is a pass, and the line says
that nothing was read.

A file is read as bytes, the way the companion reads it: under the C locale
whatever locale the guard was started in, and with its NUL bytes taken out
first. A script holding one stray NUL byte is read, and so is one saved as
UTF-16; the closing line says how many files `grep` would have called binary.
Through 1.13.1 such a file was passed over, traversal and all.

## Why a second path guard is not a second copy

| | reads | when | catches |
|---|---|---|---|
| `workspace-boundary` | the **index** — tracked files | VERIFY | absolute out-of-root forms |
| `path-sanitizer` | the **working tree**, untracked included | VALIDATE | **relative traversal** that escapes, and **untracked** reaches |

Both of those forms were found missing from `workspace-boundary` *after it
shipped*, and missing from its declared blind spots too. `cp ../../sibling/.env .`
is tracked, committed, and exits 0 there, because that matcher keys on absolute
forms and a traversal lands only when its destination happens to be one of them.
`../../../etc/passwd` is caught there **for the wrong reason** — the `/etc/`
matched, not the `..`. Closing those two is most of why this exists.

Where the guards overlap, this one does not re-report: an absolute out-of-root
form in a tracked file is the companion's finding and stays there. Two outputs
naming the same defect teaches people to read one of them.

That division holds only if both guards read the same files, and through 1.13.1
they did not. This guard read source code; the companion read scripts and
configuration. An absolute path in a tracked source file was therefore this
guard's to leave and the companion's never to see. Both now read one list of
file names for one set of forms — the `SCANNABLE` and `OUT_RE` lines, written
identically in the two scripts and held identical by the proofs. The list and
the set are described in the companion's README.

## It read two files of twenty-seven

From 1.13.0 through 1.13.1 this guard walked its list of file names in a way
that had the shell expand each pattern against the directory the guard was
started in. From a project's top directory holding `run.sh`, the pattern for
shell scripts became `run.sh`, and no other script was read. Started from an
empty directory against the same project, it read them all.

The proof for it is built from the list. A project is given one file of every
listed name in its top directory, and one a directory down, under a different
name of the same kind, holding a traversal that leaves the root. Started inside
that project, the guard as released reported two of the twenty-seven — the two
names on the list that are not patterns. Started from elsewhere against the same
project it reported twenty-six, its list being one name shorter than today's.
It now reports every one from either place, and the proof fails if it does not.
Counted by SESSION_26, by running each.

No proof showed the fault for two releases, because every fixture was run from
the proof harness's own directory, and this repository's top directory holds no
file on the list. Most projects' top directories do.

## Traversal is resolved, not matched

A `../` sequence is a finding only when it actually leaves the root once
normalised against the file holding it. `src/../lib/x` stays inside and is not
reported. A gate that fires on paths which never leave is a gate people learn to
ignore, and that is a worse outcome than the one it was guarding.

## Declared exceptions

It reads the same two lists as its companion — the one shipped with the guards,
`tooling/workspace-boundary/EXCEPTIONS`, and the project's own, `.fse-boundary` at
the root — and honours an entry on the companion's terms and no others: a stated
purpose, a file the repository tracks, and, in the shipped list, a path under
`tooling/`. An entry that fails one of those is the companion's finding. Here it
excuses nothing, so the reach it was meant to cover is reported. One consequence
is deliberate: a reach in an untracked file can never be excused.

An earlier draft printed "declare it in EXCEPTIONS" and then never read the file.
The operator would have followed the instruction and watched nothing change. A
check whose stated remedy does not work is worse than one that offers no remedy,
because it spends the operator's trust as well as their time. Found by running
this guard against this repository after the settings template was added.

## What this does not close

USO 19's deepest blind spot is that its evidence reads the repository rather than
the process. This **narrows** it — untracked working-tree files are in scope, and
that is where such a write most often lands — and does not close it. A write to a
path entirely outside the working tree leaves nothing for any repository-scoped
guard to find, and no check shipped from inside a repository can change that.

## What this cannot see

Tagged for `tooling/declaration-coverage`; each is planted in
`tooling/blind-spot-proofs/prove.sh` or carries its reason for being unprovable.

- **[B1]** anything outside the working tree — *unprovable: a write that left no
  artifact leaves nothing for a fixture to contain.*
- **[B2]** a path assembled at runtime. `../../x` is read as source text; one
  built from variables is not.
- **[B3]** absolute out-of-root forms in tracked files — deliberately left to the
  companion guard.
- **[B4]** a file over the scan ceiling. Through 1.13.1 this read "binary files,
  and any file over the scan ceiling", and a script holding one NUL byte was a
  binary file.
- **[B5]** a reach in a file that holds a standing exception. The exception is
  for the file, so a traversal added to it later is excused by a purpose written
  before the traversal existed.
- **[B6]** a file named otherwise. Files are read by name, on the list the
  companion reads; a traversal in a `.java` or a `.tf` file, in a `Jenkinsfile`,
  in SQL, is read by neither guard.
- **[B7]** in an untracked file, an absolute path under a root the shared set of
  forms does not list — a program location, a network share. The companion
  declares the same form for tracked files.

**Known loud direction, not a blindness:** a traversal inside a comment or an
unexecuted string **is** reported. It was declared blind in the first draft and
found to fire when tested. The matcher reads text, not reachability, so it
over-reports; a false positive costs a declared exception, and the alternative is
parsing every language it scans.
