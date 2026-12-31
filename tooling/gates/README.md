# gates — one roster, one entry point, and where it binds

Universal Standing Order 20 says a gate binds only where the party it constrains
cannot alter it, and that a project's checks are one declared list with one
entry point, used unchanged by the session and by the enforcement point. These
three scripts are that list's machinery.

| Script | What it is |
|--------|------------|
| `check-gates.sh` | the roster guard: fails when a script under `tooling/` is on no line of the roster, when a line cannot be run as written, or when the enforcement definition does not call the entry point |
| `run-gates.sh` | the entry point: runs the roster, on the session's side or the enforcement point's |
| `install-hooks.sh` | mounts the pre-push hook in a clone, and says whether it is mounted as shipped |

## The roster

A fenced block tagged `gates` in the project's own part of `FSE.md`, below the
methodology block. One block, in one place, reviewed with the file it sits in.

```
entry        <path>
enforced-by  <path>                    or    enforced-by  none: <reason>
gate <all|session|ci> <path> [arguments]
off          <path>  <reason>
```

- **`entry`** names the entry point. One line.
- **`enforced-by`** names the file that defines the independent run, or declares
  that the project has none and why. One line. A declared absence passes this
  guard and prints, on every run, that the project is not independently
  enforced. The declaration is not compliance; it is the finding, stated.
- **`gate`** is a check and where it runs: `all` on both sides, `session` at the
  desk, `ci` at the enforcement point.
- **`off`** is a script that is deliberately not run here, with the reason.

What the guard holds the block to:

- every script git tracks under `tooling/` — by extension, or by a `#!` first
  line — is on a `gate` line or an `off` line, and not on both;
- a roster line is run as words, never through a shell. Arguments may hold
  letters, digits and `. _ / = : @ % + , -`. Nothing that could pipe, chain,
  redirect or discard a result fits in that set, so `|| true` cannot be written
  on a roster line;
- an argument that climbs out of the repository, or is an absolute or
  home-relative path, is refused;
- a reason — after `off`, after `none:` — is fifteen characters or more;
- a line still holding a bracketed slot is a decision nobody has made, and fails.
  The published template leaves two on purpose.

The same parser serves the entry point: `check-gates.sh --emit` prints the
validated roster, and `run-gates.sh` runs what that prints and nothing else. If
the roster does not validate, no gate is run.

## The entry point

```bash
bash tooling/gates/run-gates.sh                # the session's side
bash tooling/gates/run-gates.sh --where ci     # the enforcement point's
bash tooling/gates/run-gates.sh --list         # what would run, and what is off
```

With no `--where`, the side is `ci` when the environment says `CI=true` and
`session` otherwise. Every run opens by naming what it is: the side, the commit,
whether the tree is dirty, and the shell, git and awk it ran under — a result is
a statement about a commit on a machine, and says which.

It refuses a shallow clone, because two of the guards read history and would
read a truncated one as clean. It runs every gate even after one has failed, so
one run shows all of them.

**The locale.** A text tool reads a file as bytes or as characters by the locale
it is started in, and answers differently on a file that holds a byte which is
no character. So the entry point sets the C locale for its own reading, and
every guard carried under `tooling/` sets it for itself on the line after
`set -u` — a guard run by hand, by the hook or by anything else gives the answer
it gives here. Each gate is started under the locale the entry point was itself
given, not under the entry point's own: a project's own check on the roster may
need the one it has. The opening lines of a run say which that was.

Each gate closes as one of:

| Word | Meaning |
|------|---------|
| `pass` | exit 0 |
| `FAIL` | exit 1 — the gate found something |
| `BROKE` | any other exit — the gate could not run, which is not a pass |
| `skip` | the line belongs to the other side |
| `off` | switched off on the roster, with its reason printed |

The run exits 1 if any gate found something, otherwise 2 if any could not run,
otherwise 0.

## The hook

```bash
bash tooling/gates/install-hooks.sh            # mount it, once in each clone
bash tooling/gates/install-hooks.sh --check    # is it mounted, and is it the one shipped
```

The hook is a few fixed lines that call two tracked scripts: the secret scan
over what the push would publish, then the session side of the roster. It holds
no logic of its own, so an update to either script reaches every clone without
reinstalling. `--check` is itself on the roster's session side, and compares the
mounted file with the shipped one byte for byte. The installer replaces a hook
it wrote and refuses to touch one it did not.

What the hook is not:

- **It is not evidence.** It lives in the clone. `git push --no-verify` skips it
  and whoever holds the clone can remove it. It is a cheaper failure at the desk.
- **It reads the checkout, not the push.** The roster runs against the working
  tree as it stands. Pushing a branch other than the one checked out runs the
  gates over the wrong tree. The secret scan does not share this: it reads the
  pushed range itself.
- **It is per clone.** A colleague who never ran the installer has no hook, and
  nothing in the repository can show that they did.

## The enforcement point

The roster's `enforced-by` line names a file. `check-gates.sh` reads that file
as text and requires that it call the entry point plainly: as a list item or as
the whole value of a `run:`, `script:`, `command:` or `bash:` key, on one line —
or, for a Jenkinsfile, as the whole argument of `sh`. Any other line that
mentions the entry point is a finding, because a call inside a longer script can
have its result discarded on the next line. A `continue-on-error`,
`allow_failure` or `continueOnError` that is not `false` is a finding.

fse-core publishes one definition, for GitHub Actions, and runs the same file
itself; `check-gates.sh` holds the published copy and the running copy byte for
byte identical. It runs the entry point on Linux, macOS and Windows for every
push and every pull request, with a read-only token, full history, and the
checkout action pinned to a commit id. One job, `fse-gates`, reports the result
of all three.

### What makes it bind

A definition that runs and blocks nothing is a report. What makes a failure
block a change is a rule on the platform, which no file in the repository can
set or show:

- the default branch accepts a change only with the `fse-gates` check passing;
- the branch cannot be force-pushed or deleted;
- the people who can change or bypass that rule are named, and the sessions the
  rule constrains are not among them.

On GitHub this is a branch ruleset or branch protection. Record who set it and
when in the project's `FSE.md`, and until it is set, record that: the run
happens, its failures are reported, and the project does not yet meet Universal
Standing Order 20.

### What an independent run does not prove

- **It does not protect the checks.** A change that weakens a guard is run
  through the weakened guard. A pull request's run uses the pull request's own
  copy of the definition and of every script. `tooling/control-ratchet` holds a
  change to what the last release proved and listed, with proofs the change
  does not hold; what no released proof exercised, it does not see. Review of
  changes to `tooling/`, to the roster and to the definition by somebody other
  than their author is a separate control, and neither of these is it.
- **It reads the definition as text.** A file that looks right to this guard and
  is never triggered, or is disabled in the platform's settings, passes here.
- **It is the platform's record that is evidence**, not this repository's
  description of it. Read the run, against the commit.

## Carried and owned

A project that adopts the methodology carries these guards: all of `tooling/`,
taken whole at the fse-core release the project pins, and not edited. What a
project decides, it writes in files it owns:

| Owned by the project | What it holds |
|----------------------|---------------|
| the roster, in `FSE.md` | which gates run, where, and which are off and why |
| `.fse-boundary` | the project's declared reaches beyond its root |
| `.fse-ratchet` | what a change no longer keeps of the last release, each line with its reason |
| its ignore file | what a session must not read |
| `FSE_CONFORMANCE.md` | the release it pins, its bindings, its deviations |

A guard that is wrong for a project is switched off on the roster with the
reason, or fixed upstream. It is not edited in place: a carried file that has
been edited is no longer the release it was taken from, and nothing can then
show that the guards a project runs are the guards that were published. A
project's own checks live beside the carried ones, in directories of their own
under `tooling/`, and go on the roster like any other. A check of the project's
own that declares a form it cannot see keeps its proofs in a `prove.sh` beside
it, on the roster too: the proof harness is carried, and is not where a project
writes. `tooling/declaration-coverage` reads the proofs there, and requires at
least one of them to be a control: the check seen failing on a violation that
was planted.

A partial copy is not supported. The list shipped with the boundary guard names
guard files, and a copy missing one of them fails on the entry that names it.

`tooling/adoption-rehearsal` exists because none of this had been tried. It
builds a project from the published templates and these guards, clones it as a
colleague would receive it, and runs its roster — on every run of fse-core's own.

## fse-core's own roster: what its bounds leave out

A bound on a gate is an exemption for everything behind it, and is stated with
what it covers.

**The base.** The secret scan's history gate and the notification gate read
forward from `38b18d5de7daa91ff710754af0f18a0653fad72a`, the commit released as
v1.13.1. Both were run over all history when the base was set:

- *Secret scan.* What all history held is recorded beside the scanner, in
  [its README](../secret-scan/README.md), finding by finding.
- *Notification gate.* `check-notification-gate.sh --all`, run in SESSION_26,
  read 18 commits that change the methodology block before it stopped. Twelve
  have a notification committed ahead of them in their release's window. Six do
  not: `75367e3`, `768b26e`, `38c9b33`, `c8d5340`, `01e4ab4` and `c57ef17`, the
  newest of them in the window after v1.4.0. The gate then refused at `8cb2908`,
  the oldest commit to change the block, because no earlier tag bounds its
  window. Those seven are behind the base and are not rewritten.

**The floors.** `counter-point` reads from session 24 and `run-provenance` from
session 20, the sessions that introduced each rule. Earlier entries are left as
they were written. Both guards default to the first session; the floors are on
fse-core's roster lines, where they are an exemption someone can see.

The base bounds the gate, not the audit. When a detector is added or widened, or
a rule about notifications changes, read all history again with no base and
record what it finds here.
