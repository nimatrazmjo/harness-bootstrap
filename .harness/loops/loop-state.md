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
- Round: 6 (last before escalation — MAX_ROUNDS 6)
- consecutivePasses: 0
- Last Checker verdict: round 6 **REVISE** (avg 3.83: acceptance=4 correctness=2 boundaries=4
  modularity=5 evidence=4 simplicity=4). MAX_ROUNDS reached → escalated.
- Standing defects:
  1. [correctness] whole-command quote blanking pairs an apostrophe in a `#` comment / unquoted
     heredoc with a later `'`, hiding a real commit or force push (regression vs 8ff04d2).
  2. [correctness, minor] `nice -n N`, `env -i …`, `\git` not gated.
  3. [correctness, minor, pre-existing] heredoc doc line starting with a force push is blocked.
  4. [boundaries, minor] FILL-set text (layer-boundaries rule 3, ARCHITECTURE) omits
     RUNTIME-CONTINUITY.md.
  5. [evidence, minor] scripts/scaffold.py doesn't confine FILE paths to dest.
- Root cause across rounds 3–6: the Bash gates parse shell text with regexes; each fix opens a
  new hole. Needs a design decision, not round 7.
- Next action: human decision (see Escalations).

## History
```
(feature id | rounds used | final verdict | date)
F001 | adopted | COMPLETE (pre-harness) | 2026-11-02
F002 | adopted | COMPLETE (pre-harness) | 2026-11-02
```

## Escalations
```
(date | feature | reason | resolution)
2026-11-30 | F003 | MAX_ROUNDS (6) hit; hook command-text parsing keeps regressing | pending user decision
```
