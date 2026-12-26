# Loop State

Live state for the maker-checker loop (single lane; `MAX_LANES=1`, main tree). Overwrite the
"Current" block each round; append finished features to History. Keep consistent with
`../CURRENT_TASK.md`.

## Parameters (current feature)
- Lane: single
- Feature: F005 — context-efficient harness
- REQUIRED_PASSES: 2
- MAX_ROUNDS: 6

## Current
- Round: 4 (last)
- consecutivePasses: 2
- Last Maker change: R4's non-blocking findings, after the last round (2026-12-26)
- Last Checker verdict: R4 PASS 4.50 (R3 PASS 4.33, R2 REVISE 3.67, R1 REVISE 3.83) — details in
  `CHANGELOG.md`
- Standing defects: none blocking
- Next action: PR review (`pr-review-loop.md`)

## History
```
(feature id | rounds used | final verdict | date)
F001 | adopted | COMPLETE (pre-harness) | 2026-11-02
F002 | adopted | COMPLETE (pre-harness) | 2026-11-02
F003 | 11 (round 11 stopped) | COMPLETE — PASS 1 of 2, merged on user call (DEC-016) | 2026-11-30
```

## Escalations
```
(date | feature | reason | resolution)
2026-11-30 | F003 | MAX_ROUNDS (6) hit; hook command-text parsing keeps regressing | user: move commit/push gates to git hooks (DEC-015); merged after R10 PASS (DEC-016)
```
