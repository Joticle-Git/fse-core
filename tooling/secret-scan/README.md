# FSE secret-scan

A dependency-free Bash scanner for Universal Standing Order 7 (*credentials are never
output, logged, or committed*). One set of detectors, four ways in:

| Form | Reads | Used as |
|------|-------|---------|
| `pre-push.sh --tracked` | every tracked file as it stands in the working tree | a gate |
| `pre-push.sh --history [BASE]` | every commit in `BASE..HEAD` — its message and the lines it adds — and the message of each annotated tag on those commits | a gate |
| `pre-push.sh <remote> <url>` | the same, for exactly the commits and tags a push would publish; git writes the ref updates to stdin | the `pre-push` hook |
| `pre-push.sh --scan-file F` | one file | the proofs |

History is read commit by commit. Through v1.13.1 the hook read the net difference of the
pushed range, so a secret added in one commit and removed in the next was pushed unseen, and
on a new branch it read only the newest commit. Both were observed against the v1.13.1 script
before they were fixed, and both are now planted in `tooling/blind-spot-proofs/prove.sh`.

The single file `pre-push.sh` needs `bash` 3.2 or later, `git`, `awk` and `grep`, and runs
unchanged on Linux, macOS and Git Bash. Matching runs in the C locale, so a pattern means the
same bytes on every machine.

## Where it runs

The two gate forms are on the project's gate roster, so they run wherever the roster runs: in
the session, and on the enforcement point the roster names (Universal Standing Order 20). The
hook form is mounted by the installer, from the repository root:

```bash
bash tooling/gates/install-hooks.sh            # mount it
bash tooling/gates/install-hooks.sh --check    # is it mounted, and is it the one this repository ships
```

A hook lives in the clone. `git push --no-verify` skips it and a session can remove it, so the
hook is the cheaper failure at the desk and nothing more. What binds is the gate run on the
enforcement point.

A scan that cannot see its subject does not report green. Nothing tracked, a `BASE` that names
no commit or is not an ancestor of `HEAD`, a shallow clone, or a git that cannot list the
commits is exit 2, and the message says which.

## Bounding the history scan

`--history` with no base reads everything reachable from `HEAD`. A repository whose past
already holds findings cannot make that green without rewriting history, so its roster line
names a base: the commit through which history was read once, by hand, with the result
written down.

fse-core's base is `38b18d5de7daa91ff710754af0f18a0653fad72a`, the commit released as v1.13.1.
All history was read on 2026-12-30 — 61 commits and 12 tag messages — and held five blocking
findings, every one of them this scanner's own documentation and fixtures:

| Commit | Line | Detector | What it is |
|--------|------|----------|------------|
| `848a1ba` | `tooling/secret-scan/pre-push.sh:27` | A3 | the all-zero object id git uses for "no commit" |
| `848a1ba` | `tooling/secret-scan/pre-push.sh:47` | B2 | a comment naming the B6 pattern |
| `848a1ba` | `tooling/secret-scan/README.md:46` | B2 | the table row naming the B6 pattern |
| `dacd6bf` | `tooling/secret-scan/README.md:80` | B2 | the worked example under [S5] |
| `998425d` | `tooling/blind-spot-proofs/prove.sh:320` | B2 | a planted fixture for `context-fence` |

None is a credential. Each line is annotated or gone in the tree since. They are listed
because a base is an exemption for everything behind it, and an exemption is stated with
what it covers.

The base bounds the gate, not the audit. When a detector is added or widened, read all
history again with no base and record what it finds.

## How it works

Two layers run against every line read.

**Layer 1 — deterministic → HARD BLOCK (exit 1).** A match aborts the push.

| ID | Detects |
|----|---------|
| B1 | AWS access key id (`AKIA…`, `ASIA…`, etc.) |
| B2 | Secret-like assignment: `password`/`secret`/`api_key`/`token`/… `=`/`:` a literal value |
| B3 | PEM private-key block (`-----BEGIN … PRIVATE KEY-----`) |
| B4 | GitHub token (`ghp_…`, `github_pat_…`) |
| B5 | Slack token (`xoxb-…`, etc.) |
| B6 | Connection-string password (`pwd=…` / `password=…`) <!-- # fse-allow: names the pattern, holds no value --> |
| A1 | JWT (`eyJ….….…`) |
| A2 | Hex secret ≥ 64 chars **in value position** (after `=`/`:`) |
| A3 | Base64 blob ≥ 40 chars **in value position** |
| A4/A5 | Project-local literals loaded from `.fse-secrets-patterns` (see below) |

A2/A3 are deliberately **context-bound** to a value position — a documented
deviation from a pure "shape" match so the hook does not hard-block on git SHAs,
lockfile hashes, and asset fingerprints that appear outside assignments.

**Layer 2 — entropy → WARN only.** High-Shannon-entropy tokens (base64
≥ 4.5 bits/char, hex ≥ 3.0 bits/char, length ≥ 20) are reported but do **not**
block a push on their own.

## What this cannot see

Every Layer 1 detector keys on a name, a spelling, or a literal shape, so each has a form
it is blind to. USO 14 requires those forms be stated rather than discovered:

- [S1] **B1 / B4 / B5 — provider prefixes.** Keyed to `AKIA|ASIA|AGPA|AIDA|AROA`, `ghp_` /
  `gho_` / `ghu_` / `ghs_` / `ghr_` / `github_pat_`, and `xox[baprs]-`. Blind to every
  credential from a provider not on that list, and to any of these three if its prefix
  scheme changes.
- [S2] **B2 / B6 — keyword-keyed assignment.** Keyed to the words `password`, `passwd`, `pwd`,
  `secret`, `api_key`, `apikey`, `access_key`, `client_secret`, `auth_token`, `token`,
  `credential`. Blind to a secret assigned to any other identifier — `conn`, `k`, `sig`, a
  non-English word — and to one passed positionally or held in a list or map element.
- [S3] **A2 / A3 — shape in value position.** Deliberately bound to a value position, and so
  blind to the same shape as a bare token, inside a heredoc, or split across a line break.
- [S4] **A4 / A5 — local literals.** Keyed to exact case-insensitive substrings from
  `.fse-secrets-patterns`. Blind to anything not enumerated there, and to a rotated or
  re-encoded form of an enumerated string.
- [S5] **Layer 2 entropy.** Keyed to length ≥ 20 and 4.5 / 3.0 bits per character, and it only
  ever warns. A short or low-entropy secret is still blocked when Layer 1 reaches it —
  `password = "Tr0ub4dor"` is caught by B2 on the keyword alone. The blind form is a short, <!-- # fse-allow: worked example of a B2 catch -->
  low-entropy secret on an identifier outside the B2 keyword list, which no layer blocks.
- [S6] **The carve-outs below** are by construction a list of forms Layer 1 will not report. A
  real secret written to look like a placeholder passes.

The forms above are about which strings a detector recognises. These are about which lines
reach a detector at all:

- [S7] **A file that is not tracked.** `--tracked` reads what git tracks. A file not yet added
  is read once it is tracked, and its lines by the other forms once they are committed.
- [S8] **Text that git treats as binary.** A file holding NUL bytes — UTF-16 text is the common
  case — shows no lines in the tree scan and none in a patch, so nothing in it reaches a
  detector in any form.
- [S9] **The tree is not the history.** `--tracked` reads files as they stand. A secret that was
  committed and has since been removed is in every clone and in no tree scan. `--history` and
  the hook exist for it.
- [S10] **Outside the range.** `--history BASE` reads nothing at or before `BASE` and nothing
  unreachable from `HEAD`; the hook reads nothing the remote already has. A secret published
  before a range starts is in none of them.
- [S11] **Commit identity and headers.** A commit's message and its patch are read. Its author
  and committer fields, and any other header, are not.

A known violation in each of these forms is planted and run by
`tooling/blind-spot-proofs/prove.sh`, which asserts each form stays unblocked and that its
paired control still blocks. Stating the form is the first half of USO 14's requirement; that
script is the second.

Deliberate evasion is outside all of it. A secret that someone splits, encodes or wraps to
get past a pattern gets past a pattern; this scanner is for the credential committed by
mistake.

## Carve-outs (never treated as a secret)

B2/B6 do not fire when the captured value is a non-secret, including:

- empty string `""`
- an env/config reference — `${VAR}`, `%VAR%`, `{{VAR}}`, `$(VAR)`, `#{VAR}`,
  `<PLACEHOLDER>`, or `process.env` / `os.environ` / `builder.Configuration` /
  `.GetConnectionString` / `ENV[…]` and similar
- obvious placeholders — `your_*`, `changeme`, `replace_me`, `placeholder`,
  `example`, `redacted`, `dummy`, `none`, `null`, `n/a`, `tbd`, `todo`
- all-`x` or all-`*` masks

## `.fse-secrets-patterns` (A4/A5)

Project-local literals — retired-credential strings and deploy-profile names —
live one-per-line in `<repo-root>/.fse-secrets-patterns`. Each non-blank,
non-comment line is matched as a **case-insensitive substring**. This file is
**gitignored and never committed** (it would itself be a secret inventory); it is
loaded at runtime. Blank lines and `#` comments are ignored.

## Escape hatch — `# fse-allow: <reason>`

Append `# fse-allow: <reason>` to a line to suppress a documented false positive.
**The reason is required** — a bare `# fse-allow:` with no reason is *not*
honored and is reported as an ignored advisory (`note:`).

## Exit codes

| Code | Meaning |
|------|---------|
| 0 | No blocking finding. Entropy warnings may print. The last line says what was read and how many lines an `fse-allow` suppressed. |
| 1 | One or more Layer 1 findings |
| 2 | Could not run: no subject to read, an unresolvable or non-ancestor base, a shallow clone, input that is not a ref update, an unknown option |

## Testing

Planted, obviously-fake secrets used to exercise the detectors use the `*.fse-test`
extension, which is gitignored by construction so a test fixture can never enter
a commit. Scan one directly with `--scan-file`. The fixtures for the tree, history
and push forms are throwaway repositories built by `tooling/blind-spot-proofs/prove.sh`
under a temporary directory and removed when it exits.
