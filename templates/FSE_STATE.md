# FSE_STATE.md — Living Project State

This file is written twice in every session: once at VERIFY, to claim the session identifier and mark the record held, and once at session end, to record what happened and release it. It is the single source of truth for where the project is right now — and for whether anyone is currently working on it.

## Identity

- **Project:** [Project name]
- **FSE Version:** [the fse-core version this project follows — read `VERSION` at the tag you adopted]
- **Last Updated:** [YYYY-MM-DD]
- **Last Session By:** [Name / handle]

## Build State

- **Build:** [clean / warnings / broken]
- **Tests:** [passing / failing / not yet implemented]
- **Lint:** [clean / N warnings / broken]
- **Type check:** [clean / N warnings / broken]
- **Last verified:** [YYYY-MM-DD]

Record the exact command used to verify, so the next session runs the same check:

```
[e.g. npm run build && npm run test && npm run lint]
```

## Current Blockers

List anything blocking forward progress. Remove items once resolved.

- [ ] [Blocker description — who/what is needed to unblock]

If there are no blockers, write: *None.*

## Open Decisions

Open decisions are recorded in `FSE.md`'s OPEN DECISIONS block; as each is cleared, the decision and the session that cleared it are noted here.

## Planning Provenance

Per Universal Standing Order 12, every element of a plan, discovery, or design is tagged by where it came from:

- **D (Directed)** — explicitly requested by the operator; traceable to a specific directive.
- **E (Extrapolated)** — logically required by a directed requirement; stated alongside the requirement it derives from so the logic can be checked.
- **I (Inferred)** — not directed; a best-practice or modeling judgment call nobody asked for.
- **S (Scaffold)** — generic platform, framework, or architectural convention (audit columns, CRUD plumbing, soft-delete patterns).

Before any build begins, list every **Inferred (I)** element below as a separate, explicit block for operator confirmation. Directed and Extrapolated elements reference their source; Scaffold is exempt from surfacing.

### Inferred elements awaiting confirmation

*None.*

## Run Provenance

Per Universal Standing Order 17, every session entry names the run it happened under, alongside the commit VERIFY named. One line per entry:

```
**Run:** model `<model-id>` · mode `<effort or mode>` · substitution: none observed
```

Where the platform may swap a model or change a mode mid-session, say which happened — `substitution: fell back to <model-id>` — and where the session has no way to tell, say that instead: `substitution: undetectable — nothing in this session reports one`. The third case is not a failure to comply. It is the honest answer when the runtime does not expose the fact, and writing it is what keeps a silence from reading like a clean result.

## Next Session Priorities

Ordered list. The next session starts at the top.

1. [Highest priority item]
2. [Next item]
3. [Next item]

## Warning Baseline

This file holds the baseline; `FSE.md` points here rather than repeating it. Record the current acceptable counts, and if this session changed one, record the change and the reason.

- **Build warnings:** [0]
- **Lint warnings:** [0]
- **Type warnings:** [0]

## Lessons Learned

Add an entry whenever a mistake is made that could be repeated in a future session. Format:

```
### [YYYY-MM-DD] — [Short title]
**What happened:** [One or two sentences.]
**Why it happened:** [Root cause.]
**Rule going forward:** [The new behavior that prevents a repeat.]
```

*No lessons recorded yet.*

## Known Technical Debt

Record debt that was knowingly accepted. Format:

```
### [Short title]
**Introduced:** [YYYY-MM-DD, session reference]
**What it is:** [The shortcut taken.]
**Why it was accepted:** [The tradeoff.]
**Cost of leaving it:** [What this will cost if not paid down.]
**Trigger to pay it down:** [The event that should force a fix.]
```

*No technical debt recorded yet.*

## Session Log

One row per session, in the order the sessions happened. This table is where custody is taken and released (Universal Standing Order 15).

- **At VERIFY** a session adds its row with the outcome `in progress`, before it changes anything else in the record. That row is the claim. While any row reads `in progress` the record is held, and the next session stops and names the holder.
- **At Session End** the session replaces `in progress` with what happened: `success`, `partial`, `reverted` or `stood down`. No other word is an outcome.

The first row below is the onboarding session's own claim. Fill its date when the row is taken; close it when onboarding ends.

| Session | Date | Scope | Outcome | Report |
|---------|------|-------|---------|--------|
| SESSION_01 | [YYYY-MM-DD] | FSE onboarding — foundation files, guards carried in, gate roster filled | in progress | (no separate report — recorded under Session History) |

## Session History

Most recent session first. Each entry is short — the diff tells the story of *what*; this log captures *why*.

An entry is headed by its session identifier, written as it is in the Session Log, and carries two lines every time: where the session was taken (**Verified at:**) and what it ran under (**Run:**, per Universal Standing Order 17). A session that did not close `success` adds a third, **Diverged:** — what was approved, what happened instead, and that the operator decided. The guards read these lines by their markers, so the markers are written exactly as shown.

---

### SESSION_01 — [YYYY-MM-DD] — FSE Onboarding
**Verified at:** commit `[the commit VERIFY named]`. [Whether the record was held, and by what.]
**Run:** model `[model id]` · mode `[effort or mode]` · substitution: [none observed — or what the model fell back to — or: undetectable, nothing in this session reports one]
**Goal:** Adopt FlowState Engineering for this project.
**Done:**
- Created `FSE.md`, `FSE_STATE.md`, `FSE_DISCOVERY.md` at project root.
- Ran initial infrastructure discovery — see `FSE_DISCOVERY.md`.
- Carried the guards in at the pinned release, filled the gate roster, and ran it through its entry point.
- Confirmed build state and recorded baseline.
**Next:** Begin first FSE session against the top priority in `FSE_STATE.md`.
**Notes:** [Anything worth flagging for the next session.]

---
