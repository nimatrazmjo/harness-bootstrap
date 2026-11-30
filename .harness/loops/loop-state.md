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
- Round: 4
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
- Last Checker verdict: round 3 **REVISE** (2026-11-30, fresh-context evaluator) —
  acceptance=4 correctness=3 boundaries=5 modularity=5 evidence=3 simplicity=4 => avg 4.0;
  REVISE forced by edge-cases rule (plausible failing inputs). Simplicity pass: 4.
- Standing defects (round 4 fixes):
  1. [correctness] force-push misses `-fu` / `-uf`.
  2. [correctness] git_cmd misses quoted env values, `-C "my dir"`, sudo/time/if prefixes,
     `/usr/bin/git`.
  3. [correctness] false positive on quoted text after `;`/`&&`.
  4. [evidence] e2e extractor not in repo; e2e command not recorded.
  5. [evidence] eval graders file_exists only; line count off by one.
  6. [simplicity] unused `fast` graph tier.
  Simplicity (not rebutted): stale `HARNESS_HOOKS=off` doc line; harness-verify runs the
  simplicity pass twice; restated Adopt/pointer prose (ADOPTION, SCRIPTS, ARCHETYPES,
  How-to-use, Self-check 6, AGENTS pointer list, banner); stop.sh dirty hint; context.md
  skills bullet; harness-files.md machinery list; bootstrap skill steps 1–3.
- Round 4 Maker (2026-11-30): all 6 defects + simplicity findings 1–16 addressed (quoted text
  blanked before matching; command-position prefixes; `-[A-Za-z]*f` clusters; `scripts/scaffold.py`
  in repo + e2e commands in CHANGELOG; regex eval graders; `fast` tier dropped; prose cuts).
- Next action: `/harness-verify` (round 5).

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
