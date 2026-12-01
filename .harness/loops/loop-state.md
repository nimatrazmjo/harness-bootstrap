# Loop State

Live state for the maker-checker loop (single lane; `MAX_LANES=1`, main tree). Overwrite the
"Current" block each round; append finished features to History. Keep consistent with
`../CURRENT_TASK.md`.

## Parameters (current feature)
- Lane: single
- Feature: F004 — runnable automation + CI
- REQUIRED_PASSES: 2
- MAX_ROUNDS: 6

## Current
- Round: 0
- consecutivePasses: 0
- Last Maker change: —
- Last Checker verdict: —
- Standing defects: — (carry-over: `/code-review` on the F003 merge, DEC-016)
- Next action: sprint contract for F004 (`/harness-feature`).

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
