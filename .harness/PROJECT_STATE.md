# PROJECT STATE — MASTER FILE

> Read this first, every session. Rewrite it for a cold reader before you stop. The next step lives
> in `CURRENT_TASK.md`: point there, don't copy.

## Where we are
- **Phase**: Phase 03 — Gates that hold, in any agent
- **Active feature(s)**: F011 — evals (IN REVIEW: results published, not merged); F009 is BLOCKED
- **Overall progress**: 10 / 12 features COMPLETE (83%)
- **Mode**: ADOPTED (existing repo) — see `ADOPTION.md`. F001 / F002 adopted pre-harness.
- **Optional parts**: all here, as copies to test; none in use (`MAX_LANES=1`).

## Last verified
- **Date**: 2026-12-29
- **Checks**: ok Lint, Test (full suite), Check boundaries, E2E · skip Typecheck (`n/a`)
- **Git**: branch `feat/F011`, from `main` (7dda22c: PR #19).

## Open blockers
See `BLOCKERS.md`. None blocking.

## Notes for the next agent
- The product is `HARNESS-BOOTSTRAP.md`; most of `.harness/` and `.claude/` are copies of its blocks.
  How to change both: `architecture/ARCHITECTURE.md` → What the tree doesn't show.
- The root harness (F006) hasn't been tried in a live session or on real repos yet.
- Still owed: `/code-review` on two squash commits on `main`: F003's (DEC-016) and F004's (9d522d7).
