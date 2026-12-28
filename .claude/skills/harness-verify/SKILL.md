---
name: harness-verify
description: Use after implementing a harness feature step, or when asked to verify, check, or score work against the harness rubric. Runs the full verify, then the evaluator subagent in a fresh context.
allowed-tools: Read, Grep, Glob, Bash(./scripts/*), Bash(sh .harness/scripts/verify.sh *), Bash(git diff *), Bash(git status *)
effort: high
metadata:
  internal: true
---

# Harness verify — the Checker pass (rule 7)

1. Run `sh .harness/scripts/verify.sh`: typecheck, lint, the FULL test suite, check-architecture,
   e2e. Its lines are the evidence. If one is red, go back to the Maker; don't call the evaluator
   on red.
2. Spawn the `evaluator` subagent. Give it the feature id and the sprint contract path. Don't
   explain why the code is right; it re-runs the checks and judges.
3. Update `loops/loop-state.md`: round, verdict, consecutivePasses, standing defects.
   (The separate simplicity pass runs once, in the PR loop — `/harness-record`.)
4. Print the evaluator's scored block verbatim, including its `Verdict:` line (a `/goal`
   condition reads it).

PASS needs avg ≥ 4.0, no criterion at 1, and REQUIRED_PASSES consecutive passes.
