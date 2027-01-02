# FSE_DISCOVERY.md — Initial Project Audit

A one-time snapshot taken when FSE is first adopted. It captures the project as it exists *before* FSE self-hosting, so gaps can be named and tracked.

Update this file only when a gap is closed or a new structural fact is discovered. Day-to-day state lives in `FSE_STATE.md`, not here.

## Solution Overview

| Field | Value |
|-------|-------|
| Project name | fse-core |
| Primary purpose | Open-source FlowState Engineering methodology repository — publishes templates, prompts, governance docs, and methodology extensions |
| Production status | Production — public and published |
| Primary users | Developers adopting FSE; AI coding assistants that read the templates |
| Primary stack | Markdown, and POSIX shell under `tooling/`. At discovery this row read "not applicable — documentation repository". The first guard landed in SESSION_05, and from 1.14.0 a project carries `tooling/` at a release, which makes it shipped code. Corrected in SESSION_26. |
| Repository | https://github.com/Joticle-Git/fse-core |
| Discovery date | 2026-06-08 |
| Discovered by | Scott Michael Wilson |

## Build State at Discovery

| Check | Command | Result |
|-------|---------|--------|
| Install | — | N/A — documentation repository, nothing to install |
| Build | — | N/A — no build |
| Tests | — | N/A — no tests |
| Lint | — | N/A — no lint configured |
| Type check | — | N/A — not applicable |

## Infrastructure Checklist

Items that do not apply to a documentation repository are marked **N/A** explicitly rather than left ambiguous.

- [x] Version control in use (Git)
- [x] `.gitignore` covers secrets, build artifacts, and local environment files — added SESSION_05 (ignores `.claude/settings.local.json`, the gitignored `.fse-secrets-patterns` local pattern file, and `*.fse-test` fixtures)
- [x] `README.md` exists and describes the methodology and how to adopt it
- [x] LICENSE present (Apache 2.0)
- [x] CONTRIBUTING.md present
- [x] CODE_OF_CONDUCT.md present
- [x] SECURITY.md present
- [x] `.github/` issue templates and PR template present
- [x] CI runs on every push / PR — at discovery, none configured, and recorded here as low priority for a documentation repository. SESSION_26 added a definition, `.github/workflows/fse-gates.yml`. It ran for the first time when the operator pushed the branch that adds it — run `53109526700`, against `05bc525`, created 2027-01-01 at 07:53 UTC, which was still 2026-12-31 where the push was made: every gate passed on Linux, on macOS and on Windows, and the macOS job was cancelled at its ceiling, so the check was red. Its second run, `53154095731` against `4f1d9b4`, was green on all three, and the box is ticked on that. It says that the definition runs on every push and every pull request. It does not say that a failure blocks anything: see *Enforcement*, below.
- N/A — Dependency manifest / lockfile (no dependencies)
- N/A — Environment variables documented (none)
- N/A — Local dev environment from clean clone (no build; clone-and-read)
- N/A — Build command (no build)
- N/A — Test command (no tests)
- N/A — Lint command (none configured)
- N/A — Type check (not applicable)
- N/A — Deployment path (not deployed; consumed by clone/download)
- N/A — Secrets stored outside the repo (no secrets)
- N/A — Database migrations (no database)
- N/A — Backups for production data (no data)
- N/A — Error monitoring (no runtime)
- N/A — Logging destination (no runtime)
- N/A — Production access limited and recorded (no production system; repo write access governed by GitHub permissions)

## Database Summary

**Not applicable — fse-core has no datastore.**

## Gaps to Fill

| Gap | Impact | Priority | Owner |
|-----|--------|----------|-------|
| fse-extensions content status not audited this session | DAOBoard aggregator and .NET extension state is unknown from within fse-core (separate repository) | Low | Scott Michael Wilson |
| No platform rule requires the gate | The enforcement point's run blocks nothing. fse-core does not meet Universal Standing Order 20, which it publishes | High | Scott Michael Wilson |
| The ratchet refuses on macOS while 1.13.1 is the newest release | Both enforcement runs of the branch 1.15.0 is cut from, `53167319322` against `9200260` and `53201419913` against `c54dda0`, on 2027-01-01: green on Linux and on Windows, red on macOS, where the proofs released with 1.13.1 do not pass against 1.13.1 under bash 3.2. No change clears it. A waiver for one system would, SESSION_32 built the form, and none is written: it is the operator's to grant. Without one it clears when 1.14.0 is tagged, which is expected and not observed. This branch's run is expected to be red there for the same reason | High | Scott Michael Wilson — tag 1.14.0, or grant the waiver |
| What 1.15.1 adds has not run at an enforcement point | The reader of the deviation ledger, what the doctor refuses as a value nobody set, what the rehearsal gained and the proofs of each have executed on one Windows machine and nowhere else. The guards the three releases share have run on Linux, on macOS under bash 3.2 and on Windows | High | Scott Michael Wilson — it runs when the branch is pushed |
| fse-core publishes a permission template and does not apply it to itself | Sessions in this repository run under whatever each clone's local settings hold | Medium | Scott Michael Wilson |

Close a gap by fixing it and removing the row. Large gaps graduate to `FSE_STATE.md` as priorities.

## FSE Compliance at Discovery

- [x] `FSE.md` present at project root
- [x] `FSE_STATE.md` present at project root
- [x] `FSE_DISCOVERY.md` present at project root (this file)
- [x] AI tool configured to read foundation files at session start (`.claude/instructions.md`)
- [x] Universal Standing Orders reviewed and acknowledged
- [x] Project-Specific Standing Orders drafted in `FSE.md`
- [x] Warning baseline recorded in `FSE_STATE.md` (N/A — no build); `FSE.md` points at it rather than restating it
- [x] First session priorities recorded in `FSE_STATE.md`

FSE self-hosting onboarding is complete.

## Enforcement

Added in SESSION_26, when Universal Standing Order 20 was inscribed. Discovery predates the order by six months, so this is not a record of the day of adoption: it is where the order stands in this repository on the date beside each row. `FSE_STATE.md` holds the current state and this section is not kept in step with it.

| Field | Value |
|-------|-------|
| Guards carried from | Not carried. This repository is their source |
| Entry point | `tooling/gates/run-gates.sh` |
| Gate roster | Filled, in `FSE.md` under *Gates*. No slot is open. One guard is switched off, with its reason on the line |
| First run through the entry point | 2026-12-31 · session side · by SESSION_26, on the working tree that session committed · every gate passed. Session-run |
| Enforcement point | `.github/workflows/fse-gates.yml`. First committed on 2026-12-31. Run three times on the branch 1.14.0 is cut from and twice on the branch 1.15.0 is cut from, all on 2027-01-01 UTC, and not on this one, which has not been pushed. Run `53109526700` against `05bc525`: red, with every gate passing on three systems and the macOS job cancelled at its ceiling. Run `53154095731` against `4f1d9b4`: green on three systems. Run `53167319647` against `1128544`: green on three systems. Run `53167319322` against `9200260`, the second branch: green on Linux and on Windows, red on macOS, where the ratchet refuses. Run `53201419913` against `c54dda0`, the same branch: the same on each system |
| Rule that makes a failure block a change | Not set: a failure would be reported and would block nothing. Open in `FSE.md` under OPEN DECISIONS |
| Who can change that rule | Whoever administers the repository on the platform that hosts it. Not recorded here by name: the rule does not exist yet, and the session that wrote this cannot see the platform's settings |
| Release every change is held to | v1.13.1, the newest tag named `v…` on a commit `origin/main` holds, read on 2026-12-31 by SESSION_27. It holds a proof script and no roster. On macOS that script does not pass against the release it was cut with, so nothing is held to it there: observed in runs `53167319322` and `53201419913`. Added with the ratchet in 1.15.0 |
| Branch a release stands on | `origin/main`, named on the ratchet's roster line |
| Who can move that branch, or create, move or delete a release tag | Not restricted by any rule a session can see from a clone: neither the branch nor the tags named `v…`. Open in `FSE.md` under OPEN DECISIONS |
| Pre-push hook | Mounted on 2026-12-31 in the clone SESSION_26 worked in. No other clone is known to have it |
| Read surface | `.claudeignore` at the root, and `templates/.claudeignore` for adopters. `tooling/context-fence` reported 2 ignore files, every required pattern declared, and no secret-shaped file exposed |
| Agent permission floor | Not installed. The template is published at `templates/.claude/settings.json` and is not applied here. A gap, above |
| Boundary exceptions declared | One, in `.fse-boundary`: `templates/.claude/settings.json`, the published permission floor, which holds the path shapes it denies and reaches nothing |

- [x] The entry point has been run, and its result is recorded above
- [x] The enforcement point is named in `FSE.md`
- [x] The absence of the rule that makes it bind is an open decision in `FSE.md`
- [ ] The enforcement point has run against a commit
- [ ] The rule is set, and who set it is recorded
- [x] The branch a release stands on is named
- [ ] That branch is protected by a rule, and who set it is recorded
- [ ] Who may create, move or delete a release tag is restricted by a rule, and who set it is recorded
