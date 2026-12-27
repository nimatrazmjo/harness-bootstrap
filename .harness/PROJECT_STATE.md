# PROJECT STATE — MASTER FILE

> Read this first, every session. Rewrite it for a cold reader before you stop. The next step lives
> in `CURRENT_TASK.md` and lane detail in `LANES.md`: point there, don't copy.

## Where we are
- **Phase**: Phase 01 — The Harness
- **Active feature(s)**: F004 — runnable automation + CI (NOT STARTED)
- **Overall progress**: 5 / 6 features COMPLETE (83%)
- **Mode**: ADOPTED (existing repo) — see `ADOPTION.md`. F001 / F002 adopted pre-harness.
- **Parallel mode**: `MAX_LANES=1` (off). Set in `LANES.md`; keep this line in step with it.

## Last verified
- **Date**: 2026-12-27
- **Checks**: ok Lint, Test (full suite), E2E · skip Typecheck (`n/a`), Check boundaries (F004)
- **Git**: F006 is merged (PR #4, 3df75d1). This bookkeeping is on `chore/harness-f006-complete`.

## Open blockers
See `BLOCKERS.md`. None blocking.

## Notes for the next agent
- The product is `HARNESS-BOOTSTRAP.md`; most of `.harness/` and `.claude/` are copies of its blocks.
  How to change both: `architecture/ARCHITECTURE.md` → What the tree doesn't show.
- The root harness (F006) hasn't been tried in a live session or on real repos yet.
- Still owed from F003: `/code-review` on its squash commit on `main` (DEC-016).
