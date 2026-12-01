# PROJECT STATE — MASTER FILE

> Read this first, every session. Rewrite it for a cold reader before you stop.

## Where we are
- **Phase**: Phase 01 — The Harness
- **Active feature(s)**: F004 — runnable automation + CI (NOT STARTED — next)
- **Overall progress**: 3 / 4 features COMPLETE (75%)
- **Mode**: ADOPTED (existing repo) — see `ADOPTION.md`. F001 / F002 adopted pre-harness.
- **Parallel mode**: `MAX_LANES=1` (off) — see `LANES.md`.

## Lanes (dashboard — authoritative detail in `LANES.md`)
| Lane | Feature | Status | Owned modules | Runtime | Queue |
|---|---|---|---|---|---|
| single | F004 | NOT STARTED | scripts/, .github/workflows/ | — | — |

## Last verified
- **Date**: 2026-11-30 (round 11 Maker; round 10 Checker PASS — 1 of 2)
- **init**: n/a yet (F004) — baseline = the self-check + `scripts/test-hooks.sh`
- **Full suite**: GREEN — 66/66/66 blocks, 43/43 hook tests (incl. real git commits/pushes), shellcheck clean, JSON parses.
  check-architecture still a placeholder (F004).
- **E2E**: GREEN — `scripts/scaffold.py` into a scratch repo (commands in `CHANGELOG.md`).
- **Git**: F003 squash-merged to `main` via PR #1; `core.hooksPath=.harness/githooks`.

## Next step
1. `/code-review` the F003 squash commit on `main` (skipped at merge, DEC-016); fix any
   findings on a `fix/` branch.
2. F004: sprint contract → `scripts/selfcheck.sh`, `check-architecture.sh`, `e2e.sh` (wrap
   `scripts/scaffold.py`) + a CI workflow.

## Open blockers
See `BLOCKERS.md`. None blocking; F004 (runnable scripts + CI) is parked as the next feature.

## Notes for the next agent
This repo **is** the harness and now dogfoods itself. The product lives in
`HARNESS-BOOTSTRAP.md`; the generated `.harness/` machinery is extracted from it — don't
hand-edit machinery (it would drift from the distributable); edit the bootstrap, delete the stale mirror file, and re-run `scripts/scaffold.py` (it only
creates missing files).
The requirement + tracking files (this one, `ROADMAP`, `CURRENT_TASK`, `product/`,
`architecture/`, `rules/scope-guard` + `layer-boundaries`, `ADOPTION`, `CHANGELOG`, `DECISIONS`,
`BLOCKERS`, `loops/loop-state`) are this repo's own and hand-maintained — they are NOT in the
bootstrap, and `scripts/scaffold.py` skips existing files so re-running won't clobber them.
