# CURRENT TASK

> Single lane (`MAX_LANES=1`), main tree.

**Lane**: single
**Feature**: F003 — Adopt mode + LLM-agnostic entry points + simplicity fix + Claude layer
**Phase**: Phase 01 — The Harness
**Depends on**: F002 (COMPLETE)
**Status**: IN PROGRESS

## Exact next step
1. Round-11 Checker (2nd consecutive PASS needed) (user-authorized, DEC-015): `/harness-verify` on PR #1.
2. PASS ×2 → `/code-review` + simplicity pass, fix, merge PR #1.
3. Flip F003 → `COMPLETE` with the CHANGELOG evidence; restore the blank sprint-contract
   template; F004 becomes active.

## Budget & fit
See `verification/sprint-contract.md` §6 (bootstrap 2483 on main → 3480 lines, +39%).

## Acceptance (summary)
See `phases/PHASE-01-FOUNDATION.md` → F003 and the signed `verification/sprint-contract.md`.

## Definition of done
Every acceptance item met + evidence in `CHANGELOG.md` + self-check green + an independent
review pass + (dogfood) `.harness/` present and Adopt-populated + merged to `main`
(`AGENTS.md` → Definition of done).
