# PROJECT STATE — MASTER FILE

> Read this first, every session. Rewrite it for a cold reader before you stop. The next step lives
> in `CURRENT_TASK.md` and lane detail in `LANES.md`: point there, don't copy.

## Where we are
- **Phase**: Phase 03 — Gates that hold, in any agent
- **Active feature(s)**: none; next is F010 (NOT STARTED, needs a plan); F009 is BLOCKED
- **Overall progress**: 8 / 11 features COMPLETE (73%)
- **Mode**: ADOPTED (existing repo) — see `ADOPTION.md`. F001 / F002 adopted pre-harness.
- **Parallel mode**: `MAX_LANES=1` (off). Set in `LANES.md`; keep this line in step with it.

## Last verified
- **Date**: 2026-12-28
- **Checks**: ok Lint, Test (full suite), Check boundaries, E2E · skip Typecheck (`n/a`)
- **Git**: F008 is merged (PR #11, eec530f; #12, 3d0a414). The simpler install and the context map are merged (PR #13, ef118d6). F004 is merged (PR #6, 9d522d7; #8). F007 is merged (PR #9, c49b611). `main` requires the three CI checks; admins can bypass.

## Open blockers
See `BLOCKERS.md`. None blocking.

## Notes for the next agent
- The product is `HARNESS-BOOTSTRAP.md`; most of `.harness/` and `.claude/` are copies of its blocks.
  How to change both: `architecture/ARCHITECTURE.md` → What the tree doesn't show.
- The root harness (F006) hasn't been tried in a live session or on real repos yet.
- Still owed: `/code-review` on two squash commits on `main`: F003's (DEC-016) and F004's (9d522d7).
