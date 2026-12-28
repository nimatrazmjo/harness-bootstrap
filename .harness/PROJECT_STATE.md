# PROJECT STATE — MASTER FILE

> Read this first, every session. Rewrite it for a cold reader before you stop. The next step lives
> in `CURRENT_TASK.md` and lane detail in `LANES.md`: point there, don't copy.

## Where we are
- **Phase**: Phase 02 — Distribution
- **Active feature(s)**: F007 — install as a skill (IN REVIEW)
- **Overall progress**: 6 / 7 features COMPLETE (86%)
- **Mode**: ADOPTED (existing repo) — see `ADOPTION.md`. F001 / F002 adopted pre-harness.
- **Parallel mode**: `MAX_LANES=1` (off). Set in `LANES.md`; keep this line in step with it.

## Last verified
- **Date**: 2026-12-27
- **Checks**: ok Lint, Test (full suite), Check boundaries, E2E · skip Typecheck (`n/a`)
- **Git**: F004 is merged (PR #6, 9d522d7; #8). F007 is on `chore/harness-f007-skill-install`. `main` requires the three CI checks; admins can bypass.

## Open blockers
See `BLOCKERS.md`. None blocking.

## Notes for the next agent
- The product is `HARNESS-BOOTSTRAP.md`; most of `.harness/` and `.claude/` are copies of its blocks.
  How to change both: `architecture/ARCHITECTURE.md` → What the tree doesn't show.
- The root harness (F006) hasn't been tried in a live session or on real repos yet.
- Still owed: `/code-review` on two squash commits on `main`: F003's (DEC-016) and F004's (9d522d7).
