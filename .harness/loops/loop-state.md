# Loop State

Live state for the maker-checker loop (single lane; `MAX_LANES=1`, main tree). Overwrite the
"Current" block each round; append finished features to History. Keep consistent with
`../CURRENT_TASK.md`.

## Parameters (current feature)
- Lane: single
- Feature: F003 — Adopt mode + LLM-agnostic entry points + simplicity fix + Claude layer
- REQUIRED_PASSES: 2
- MAX_ROUNDS: 6

## Current
- Round: 3
- consecutivePasses: 0
- Last Maker change: round 3 (2026-11-30) — fixed defects 1–8 + simplicity cuts from round 2.
  1 stop.sh parses wrapped ROADMAP items; 2–3 git_cmd: command position, env prefix, global
  options; 4 eval root cause verified (DEC-012), eval 1.00; 5 F003 sprint contract on disk +
  malformed-block rule + e2e edge cases; 6 timer-loop Native footer; 7 PROJECT_STATE /
  CHANGELOG refreshed; 8 layer rule 2 (48 / 64), tree "6-criterion", `git hash-object` not
  `shasum`, graph tiers top/mid/fast. Simplicity: pointer read-order copies, Adopt fill-in
  list, `HARNESS_HOOKS`, `command_for`, README prompt copy, `rubric-simplicity` grader,
  harness-start/-feature restatements, 3 "pointers → one contract" restatements removed.
  Not done: the vague "misc restated bullets" item (conventions, ADOPTION, SCRIPTS, ARCHETYPES).
- Last Checker verdict: round 2 **REVISE** (avg 3.5). Round 3 pending.
- Standing defects: none known; awaiting round-3 Checker.
- Next action: `/harness-verify` (round 3).

## History
```
(feature id | rounds used | final verdict | date)
F001 | adopted | COMPLETE (pre-harness) | 2026-11-02
F002 | adopted | COMPLETE (pre-harness) | 2026-11-02
```

## Escalations
```
(date | feature | reason | resolution)
--- none yet ---
```
