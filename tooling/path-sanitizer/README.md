# path-sanitizer — what the change reaches (VALIDATE step 2)

```bash
bash tooling/path-sanitizer/check-path-sanitizer.sh [--root PATH] [--staged-only]
# 0 = nothing in the change reaches out | 1 = finding | 2 = cannot run
```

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
- **[B4]** binary files, and any file over the scan ceiling.
- **[B5]** a reach in a file that holds a standing exception. The exception is
  for the file, so a traversal added to it later is excused by a purpose written
  before the traversal existed.

**Known loud direction, not a blindness:** a traversal inside a comment or an
unexecuted string **is** reported. It was declared blind in the first draft and
found to fire when tested. The matcher reads text, not reachability, so it
over-reports; a false positive costs a declared exception, and the alternative is
parsing every language it scans.
