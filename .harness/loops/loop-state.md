# Loop State

Live state for the maker-checker loop. Overwrite the "Current" block each round; append finished features to
History. Keep consistent with `../CURRENT_TASK.md`.

## Parameters (current feature)
- Feature: F012 — faster verification
- REQUIRED_PASSES: 1 (2 for user data, login or permissions, a public API)
- MAX_ROUNDS: 6

## Current
- Round: 2
- consecutivePasses: 1
- Last Maker change: R1's four findings (2026-12-28)
- Last Checker verdict: R2 PASS 4.67
- Standing defects: none
- Next action: CI, `/code-review`, simplicity pass, merge when the user says so

## History
```
(feature id | rounds used | final verdict | date)
F001 | adopted | COMPLETE (pre-harness) | 2026-11-02
F002 | adopted | COMPLETE (pre-harness) | 2026-11-02
F003 | 11 (round 11 stopped) | COMPLETE — PASS 1 of 2, merged on user call (DEC-016) | 2026-11-30
F005 | 4 | COMPLETE — PASS 2 of 2 (4.33, 4.50), PR #2 | 2026-12-26
F006 | 7 | COMPLETE — PASS 2 of 2 (4.50, 4.50), PR #4 | 2026-12-27
F004 | 5 | COMPLETE — PASS 2 of 2 (4.33, 4.33), PR #6 | 2026-12-27
F007 | 3 | COMPLETE — PASS 2 of 2 (4.67, 4.83), PR #9 | 2026-12-27
F008 | 9 | COMPLETE — PASS 1 of 1 (4.33, DEC-033), PR #11, #12 | 2026-12-28
```

## Escalations
```
(date | feature | reason | resolution)
2026-11-30 | F003 | MAX_ROUNDS (6) hit; hook command-text parsing keeps regressing | user: move commit/push gates to git hooks (DEC-015); merged after R10 PASS (DEC-016)
2026-12-27 | F006 | five REVISEs: two passes no longer fit in MAX_ROUNDS (6) | user: up to four more rounds; R6 and R7 passed
```
