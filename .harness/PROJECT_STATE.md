# PROJECT STATE — MASTER FILE

> Read this first, every session. Rewrite it for a cold reader before you stop. The next step lives
> in `CURRENT_TASK.md`: point there, don't copy.

## Where we are
- **Phase**: Phase 03 — Gates that hold, in any agent
- **Active feature(s)**: F010 — a smaller default (IN REVIEW); F009 is BLOCKED
- **Overall progress**: 8 / 11 features COMPLETE (73%)
- **Mode**: ADOPTED (existing repo) — see `ADOPTION.md`. F001 / F002 adopted pre-harness.
- **Optional parts**: all here, as copies to test; none in use (`MAX_LANES=1`).

## Last verified
- **Date**: 2026-12-28
- **Checks**: ok Lint, Test (full suite), Check boundaries, E2E · skip Typecheck (`n/a`)
- **Git**: branch `chore/harness-f010-smaller-default`, from `main`. F008 is merged (PR #11, #12, #14), and the simpler install (PR #13, ef118d6). `main` requires the three CI checks; admins can bypass.

## Open blockers
See `BLOCKERS.md`. None blocking.

## Notes for the next agent
- The product is `HARNESS-BOOTSTRAP.md`; most of `.harness/` and `.claude/` are copies of its blocks.
  How to change both: `architecture/ARCHITECTURE.md` → What the tree doesn't show.
- The root harness (F006) hasn't been tried in a live session or on real repos yet.
- Still owed: `/code-review` on two squash commits on `main`: F003's (DEC-016) and F004's (9d522d7).
