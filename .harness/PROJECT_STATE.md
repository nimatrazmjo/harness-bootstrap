# PROJECT STATE — MASTER FILE

> Read this first, every session. Rewrite it for a cold reader before you stop. The next step lives
> in `CURRENT_TASK.md` and lane detail in `LANES.md`: point there, don't copy.

## Where we are
- **Phase**: Phase 01 — The Harness
- **Active feature(s)**: F006 — root orchestrator for several git repos (IN REVIEW)
- **Overall progress**: 4 / 6 features COMPLETE (67%)
- **Mode**: ADOPTED (existing repo) — see `ADOPTION.md`. F001 / F002 adopted pre-harness.
- **Parallel mode**: `MAX_LANES=1` (off). Set in `LANES.md`; keep this line in step with it.

## Last verified
- **Date**: 2026-12-27
- **Checks**: ok Lint, Test (full suite), E2E · skip Typecheck (`n/a`), Check boundaries (F004)
- **Git**: F005 and its follow-up are merged (515a57e). F006 is on `chore/harness-f006-orchestrator`, PR open
  against `main`.

## Open blockers
See `BLOCKERS.md`. None blocking.

## Notes for the next agent
- The product is `HARNESS-BOOTSTRAP.md`; most of `.harness/` and `.claude/` are copies of its blocks.
  How to change both: `architecture/ARCHITECTURE.md` → What the tree doesn't show.
- Still owed from F003: `/code-review` on its squash commit on `main` (DEC-016).
