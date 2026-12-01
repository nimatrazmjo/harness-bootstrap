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
- Round: 11 (user-authorized after the MAX_ROUNDS escalation; DEC-015)
- consecutivePasses: 1
- Last Checker verdict: round 6 **REVISE** (avg 3.83) → escalated; user chose git hooks.
- Round-7 Maker (2026-11-30): `.harness/githooks/pre-commit` (full suite) + `pre-push` (no
  non-fast-forward) as machinery blocks; `pre-tool.sh` drops all Bash parsing (Edit/Write
  gates only, no cache); settings matcher `Edit|Write|MultiEdit`; `session-start.sh` sets
  `core.hooksPath` when unset; tests drive real commits/pushes against a bare remote;
  `scaffold.py` chmods githooks + rejects paths leaving dest; FILL-set wording includes
  RUNTIME-CONTINUITY; counts 50 / 66.
- Standing defects: none known.
- Round-7 Checker: REVISE (avg 4.0) — session-start displaced existing `.git/hooks`; merge /
  cherry-pick skip pre-commit; contract still said 64.
- Round-8 Maker: session-start + Preconditions never displace existing hooks (report "Git
  gates OFF" instead); pre-commit header + conventions say merges/cherry-picks aren't gated;
  pushed branches merge, never rebase (failure-modes, pr-review loop); pre-commit runs the
  suite with bash; contract counts 66; 4 new tests.
- Round-8 Checker: REVISE (avg 3.5) — pre-commit used bash (rule 8); foreign core.hooksPath
  unreported; integration/failure-modes still rebased pushed lanes; CHANGELOG counts.
- Round-9 Maker: pre-commit back to POSIX `sh -c`; session-start reports a foreign
  core.hooksPath; integrate = merge main into the lane; CHANGELOG corrected; +2 tests (39).
- Round-9 Checker: REVISE (avg 4.33) — 5 machinery files still rebased pushed lanes.
- Round-10 Maker: "merge main into the lane" in roles, SCRIPTS integrate, workflow graph +
  graph.json, LANES; `n/a` / no-backtick Commands rows skip the gates; absolute hooksPath to
  the gates counts as on; empty FILE path malformed; CHANGELOG evidence rewritten; 42 tests.
- Round-10 Checker: **PASS** (avg 4.5) — consecutivePasses 1 of 2.
- Round-11 Maker (non-blocking notes): `N/A` any case skips the gates; pre-tool n/a test;
  PROJECT_STATE / contract labels; CHANGELOG e2e command form. 43 tests.
- Next action: `/harness-verify` (round 11) for the 2nd consecutive PASS.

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
