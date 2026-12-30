# FSE secret-scan — pre-push hook

A dependency-free Bash `pre-push` hook that blocks commits containing secrets
from ever reaching a remote. It is the local enforcement of Universal Standing
Order 7 (*credentials are never output, logged, or committed*).

It scans only the lines a push would actually add — not the whole tree — so it
is fast and false-positive-light. The single file `pre-push.sh` has no
dependencies beyond `bash`, `git`, `awk`, `grep`, and `sed`.

## Install

Point this repo's `pre-push` hook at the script (run from the repo root):

```bash
cp tooling/secret-scan/pre-push.sh .git/hooks/pre-push
chmod +x .git/hooks/pre-push
```

Or symlink it so the hook tracks the committed script:

```bash
ln -sf ../../tooling/secret-scan/pre-push.sh .git/hooks/pre-push
```

On Windows use Git Bash for the same commands. To verify without pushing, scan a
file directly:

```bash
tooling/secret-scan/pre-push.sh --scan-file path/to/file
```

## How it works

Two layers run against every added line.

**Layer 1 — deterministic → HARD BLOCK (exit 1).** A match aborts the push.

| ID | Detects |
|----|---------|
| B1 | AWS access key id (`AKIA…`, `ASIA…`, etc.) |
| B2 | Secret-like assignment: `password`/`secret`/`api_key`/`token`/… `=`/`:` a literal value |
| B3 | PEM private-key block (`-----BEGIN … PRIVATE KEY-----`) |
| B4 | GitHub token (`ghp_…`, `github_pat_…`) |
| B5 | Slack token (`xoxb-…`, etc.) |
| B6 | Connection-string password (`pwd=…` / `password=…`) |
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
  `password = "Tr0ub4dor"` is caught by B2 on the keyword alone. The blind form is a short,
  low-entropy secret on an identifier outside the B2 keyword list, which no layer blocks.
- [S6] **The carve-outs below** are by construction a list of forms Layer 1 will not report. A
  real secret written to look like a placeholder passes.

A known violation in each of these forms is planted and run by
`tooling/blind-spot-proofs/prove.sh`, which asserts each form stays unblocked and that the
B2 control still blocks. Stating the form is the first half of USO 14's requirement; that
script is the second.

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
| 0 | No blocking findings (entropy warnings may print; push allowed) |
| 1 | One or more Layer 1 findings — push blocked |
| 2 | Usage error (`--scan-file` with a missing path) |

## Testing

Planted, obviously-fake secrets used to exercise the hook use the `*.fse-test`
extension, which is gitignored by construction so a test fixture can never enter
a commit. Scan one directly with `--scan-file`.
