# CURRENT TASK

> Single lane (`MAX_LANES=1`), main tree.

**Lane**: single
**Feature**: F004 — runnable automation + CI
**Phase**: Phase 01 — The Harness
**Depends on**: F003 (COMPLETE, merged)
**Status**: NOT STARTED

## Exact next step
1. `/code-review` the F003 merge commit on `main` (skipped at merge — DEC-016).
2. Branch `feat/F004`; `/harness-feature` → sprint contract (plan mode).
3. Build `scripts/selfcheck.sh` (block counts + hook tests), `scripts/check-architecture.sh`
   (layer-boundaries rules 1–8), `scripts/e2e.sh` (wraps `scripts/scaffold.py` + the self-check
   in a scratch repo), and a CI workflow running them on every PR.

## Acceptance (summary)
See `phases/PHASE-01-FOUNDATION.md` → F004.
