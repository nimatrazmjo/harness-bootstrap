# CURRENT TASK

> Single lane (`MAX_LANES=1`), main tree.

**Lane**: single
**Feature**: F003 — Adopt mode + LLM-agnostic entry points + simplicity fix + Claude layer
**Phase**: Phase 01 — The Harness
**Depends on**: F002 (COMPLETE)
**Status**: IN PROGRESS

## Exact next step
1. Round-3 Checker: `/harness-verify` on the PR #1 diff (round-3 fixes are committed + pushed).
2. PASS ×2 → `/code-review`, fix findings, merge PR #1.
3. Flip F003 → `COMPLETE` with the CHANGELOG evidence; restore the blank sprint-contract
   template; F004 becomes active.

## Budget & fit
See `verification/sprint-contract.md` §6 (bootstrap 2483 on main → 3454 lines, +39%).

## Acceptance (summary)
See `phases/PHASE-01-FOUNDATION.md` → F003 and the signed `verification/sprint-contract.md`.

## Definition of done
Every acceptance item met + evidence in `CHANGELOG.md` + self-check green + an independent
review pass + (dogfood) `.harness/` present and Adopt-populated + merged to `main`
(`AGENTS.md` → Definition of done).
