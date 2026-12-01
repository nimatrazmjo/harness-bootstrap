# PROJECT STATE — MASTER FILE

> Read this first, every session. Rewrite it for a cold reader before you stop.

## Where we are
- **Phase**: Phase 01 — The Harness
- **Active feature(s)**: F003 — Adopt mode + LLM-agnostic entry points + simplicity-bias fix +
  optional Claude Code layer (IN PROGRESS, DEC-011)
- **Overall progress**: 2 / 4 features COMPLETE (50%)
- **Mode**: ADOPTED (existing repo) — see `ADOPTION.md`. F001 / F002 adopted pre-harness.
- **Parallel mode**: `MAX_LANES=1` (off) — see `LANES.md`.

## Lanes (dashboard — authoritative detail in `LANES.md`)
| Lane | Feature | Status | Owned modules | Runtime | Queue |
|---|---|---|---|---|---|
| single | F003 | IN PROGRESS | HARNESS-BOOTSTRAP.md, .harness/, .claude/, root pointers, plugin files | Claude (Opus 5.5) | — |

## Last verified
- **Date**: 2026-11-30 (round 11 Maker; round 10 Checker PASS — 1 of 2)
- **init**: n/a yet (F004) — baseline = the self-check + `scripts/test-hooks.sh`
- **Full suite**: GREEN — 66/66/66 blocks, 43/43 hook tests (incl. real git commits/pushes), shellcheck clean, JSON parses.
  check-architecture still a placeholder (F004).
- **E2E**: GREEN — `scripts/scaffold.py` into a scratch repo (commands in `CHANGELOG.md`).
- **Git**: branch `chore/harness-f003-upgrade`, PR #1 open; last Checker-scored commit
  e2aee2a (round 10 PASS); round-11 commit on top (`git log -1`). `core.hooksPath=.harness/githooks`.

## Next step
1. Round-11 Checker (2nd consecutive PASS needed) (user-authorized after escalation): `/harness-verify` on PR #1.
2. PASS ×2 (REQUIRED_PASSES) → `/code-review` + simplicity pass, fix, merge; flip F003
   `COMPLETE`; restore the blank sprint-contract template. Then F004.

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
