# Loop State

Live state for the maker-checker loop (single lane; `MAX_LANES=1`, main tree). Overwrite the
"Current" block each round; append finished features to History. Keep consistent with
`../CURRENT_TASK.md`.

## Parameters (current feature)
- Lane: single
- Feature: F006 — root orchestrator for several git repos
- REQUIRED_PASSES: 2
- MAX_ROUNDS: 9 (default 6, see Escalations)

## Current
- Round: 7
- consecutivePasses: 2
- Last Maker change: R6's two non-blocking findings (2026-12-27)
- Last Checker verdict: R7 PASS 4.5, PASS 2 of 2 — details in `CHANGELOG.md`
- Standing defects: none blocking; two known limits in `CHANGELOG.md`
- Next action: the user merges PR #4

## History
```
(feature id | rounds used | final verdict | date)
F001 | adopted | COMPLETE (pre-harness) | 2026-11-02
F002 | adopted | COMPLETE (pre-harness) | 2026-11-02
F003 | 11 (round 11 stopped) | COMPLETE — PASS 1 of 2, merged on user call (DEC-016) | 2026-11-30
F005 | 4 | COMPLETE — PASS 2 of 2 (4.33, 4.50), PR #2 | 2026-12-26
```

## Escalations
```
(date | feature | reason | resolution)
2026-11-30 | F003 | MAX_ROUNDS (6) hit; hook command-text parsing keeps regressing | user: move commit/push gates to git hooks (DEC-015); merged after R10 PASS (DEC-016)
2026-12-27 | F006 | five REVISEs: two passes no longer fit in MAX_ROUNDS (6) | user: up to four more rounds; R6 and R7 passed
```
