# FSE_DISCOVERY.md — Initial Project Audit

A one-time snapshot taken when FSE is first adopted. It captures the project as it exists *before* FSE, so gaps can be named and tracked.

Update this file only when a gap is closed or a new structural fact is discovered. Day-to-day state lives in `FSE_STATE.md`, not here.

## Solution Overview

| Field | Value |
|-------|-------|
| Project name | [Name] |
| Primary purpose | [One-line description] |
| Production status | [Pre-production / Production / Maintenance] |
| Primary users | [Who uses this] |
| Primary stack | [Language / framework / DB, one line] |
| Repository | [URL] |
| Discovery date | [YYYY-MM-DD] |
| Discovered by | [Name / handle] |

## Build State at Discovery

| Check | Command | Result |
|-------|---------|--------|
| Install | [e.g. `npm install`] | [clean / errors] |
| Build | [e.g. `npm run build`] | [clean / N warnings / broken] |
| Tests | [e.g. `npm test`] | [passing / failing / none] |
| Lint | [e.g. `npm run lint`] | [clean / N warnings / broken] |
| Type check | [e.g. `npm run typecheck`] | [clean / N warnings / broken] |

## Infrastructure Checklist

Check every item. Unchecked items become entries in the Gaps table below.

- [ ] Version control in use (Git)
- [ ] `.gitignore` covers secrets, build artifacts, and local environment files
- [ ] `README.md` exists and describes how to run the project
- [ ] Dependency manifest is committed and reproducible (lockfile present)
- [ ] Environment variables are documented (`.env.example` or equivalent)
- [ ] Local dev environment can be stood up from a clean clone
- [ ] Build command is defined and works
- [ ] Test command is defined
- [ ] Lint command is defined
- [ ] Type check (if applicable) is defined
- [ ] CI runs on every push / PR
- [ ] Deployment path is documented
- [ ] Secrets are stored outside the repo (vault / platform secrets)
- [ ] Database migrations are versioned and committed
- [ ] Backups exist for production data
- [ ] Error monitoring is wired up (Sentry / equivalent)
- [ ] Logging destination is known (where do logs go in prod?)
- [ ] Access to production is limited and recorded

## Database Summary

| Field | Value |
|-------|-------|
| Engine | [e.g. PostgreSQL 16] |
| Hosting | [e.g. Supabase / RDS / self-hosted] |
| Migration tool | [e.g. Prisma Migrate] |
| Number of tables | [N] |
| Primary entities | [List the 3-5 most important entities] |
| Backup strategy | [Automated daily / manual / none] |
| Access control | [How credentials are managed] |

## Gaps to Fill

Every unchecked infrastructure item, plus any other structural gap discovered during onboarding.

| Gap | Impact | Priority | Owner |
|-----|--------|----------|-------|
| [e.g. No CI pipeline] | [e.g. Regressions can reach main undetected] | [High / Med / Low] | [Name] |

Close a gap by fixing it and removing the row. Large gaps graduate to `FSE_STATE.md` as priorities or to `Known Technical Debt`.

## FSE Compliance at Discovery

- [ ] `FSE.md` present at project root
- [ ] `FSE_STATE.md` present at project root, with its session log and this onboarding session claimed in it
- [ ] `FSE_DISCOVERY.md` present at project root (this file)
- [ ] `FSE_CONFORMANCE.md` present at project root, pinning the fse-core release this project follows
- [ ] AI tool configured to read foundation files at session start (the bridge file that tool reads — Claude Code's instructions file, Cursor's rules file, or the equivalent)
- [ ] Universal Standing Orders reviewed and acknowledged
- [ ] Project-Specific Standing Orders drafted in `FSE.md`
- [ ] Warning baseline recorded in `FSE_STATE.md` (`FSE.md` points at it rather than restating it)
- [ ] First session priorities recorded in `FSE_STATE.md`

## Enforcement at Discovery

How Universal Standing Order 20 stands in this project on the day it adopted FSE. Every row is a fact to record, not a goal. A project with no enforcement point says so here and in `FSE.md`, and that statement is a finding carried forward, not a box ticked.

| Field | Value |
|-------|-------|
| Guards carried from | [fse-core release tag, and the commit that tag resolved to on the day it was taken] |
| Entry point | `tooling/gates/run-gates.sh` |
| Gate roster | [filled in `FSE.md` — or which slots are still open, and whose decision each is] |
| First run through the entry point | [date · session side or enforcement point · commit · result] |
| Enforcement point | [the file that defines the independent run — or none, and why] |
| Rule that makes a failure block a change | [the platform rule, who set it and when — or not set: failures are reported and block nothing] |
| Who can change that rule | [roles or names. Not the sessions it constrains] |
| Release every change is held to | [the newest release that holds a proof script or a roster — or none yet: the ratchet's line says `--until-first-release` and holds nothing] |
| Branch a release stands on | [the branch named with `--release-on` on the ratchet's line — or none named: any tag in a change's history can be its release] |
| Who can move that branch, or create, move or delete a release tag | [roles or names, and the platform rule that restricts it — or not restricted: whoever can do it can move what every change is held to] |
| Pre-push hook | [mounted in this clone on YYYY-MM-DD — or not mounted] |
| Read surface | [the ignore file installed, and what `tooling/context-fence` reported] |
| Agent permission floor | [installed at the agent's settings path — or not applicable to this agent, and what stands in for it] |
| Boundary exceptions declared | [each path in `.fse-boundary` and what it is for — or none] |

- [ ] The guards are carried whole from one fse-core release, and nothing that came from it has been edited
- [ ] The entry point has been run, and its result is recorded above
- [ ] The enforcement point is named in `FSE.md`, or its absence is declared there with the reason
- [ ] The rule that makes it bind is set, or its absence is an open decision in `FSE.md`
- [ ] The branch a release stands on is named and protected, and who may create, move or delete a release tag is restricted — or what is missing is an open decision in `FSE.md`

When every box in both lists is checked, FSE onboarding is complete. A box that cannot be checked becomes a row in Gaps to Fill.
