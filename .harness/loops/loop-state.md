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
- Round: 7 (user-authorized after the MAX_ROUNDS escalation; DEC-015)
- consecutivePasses: 0
- Last Checker verdict: round 6 **REVISE** (avg 3.83) → escalated; user chose git hooks.
- Round-7 Maker (2026-11-30): `.harness/githooks/pre-commit` (full suite) + `pre-push` (no
  non-fast-forward) as machinery blocks; `pre-tool.sh` drops all Bash parsing (Edit/Write
  gates only, no cache); settings matcher `Edit|Write|MultiEdit`; `session-start.sh` sets
  `core.hooksPath` when unset; tests drive real commits/pushes against a bare remote;
  `scaffold.py` chmods githooks + rejects paths leaving dest; FILL-set wording includes
  RUNTIME-CONTINUITY; counts 50 / 66.
- Standing defects: none known.
- Next action: `/harness-verify` (round 7).

## History
```
(feature id | rounds used | final verdict | date)
F001 | adopted | COMPLETE (pre-harness) | 2026-11-02
F002 | adopted | COMPLETE (pre-harness) | 2026-11-02
```

## Escalations
```
(date | feature | reason | resolution)
2026-11-30 | F003 | MAX_ROUNDS (6) hit; hook command-text parsing keeps regressing | user: move commit/push gates to git hooks (DEC-015)
```
