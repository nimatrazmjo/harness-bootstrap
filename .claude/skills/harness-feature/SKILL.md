---
name: harness-feature
description: Use when starting, planning, or continuing the harness's active feature (the F0xx id in .harness/CURRENT_TASK.md) — sprint contract first, then implement, then harness-verify. Not for editing harness machinery.
allowed-tools: Read, Grep, Glob, Bash(git status *), Bash(git diff *), Bash(git switch *)
effort: high
metadata:
  internal: true
---

# Harness feature — contract → implement → verify

Work only the feature in `.harness/CURRENT_TASK.md` (rule 2), on `feat/<FID>`. A small change
(`graph/workflow-graph.md` → Small changes) needs no contract: skip this skill.

## 1. Contract (Planner), in plan mode
No signed contract for this FID yet: in plan mode, fill `.harness/verification/sprint-contract.md`
from the phase file (vague acceptance → the interview pattern it describes). The contract is the
plan; once approved, write it to disk.

## 2. Implement (Maker)
Follow AGENTS.md rules 6 + 9 and `rules/conventions.md` → Readability & fit. Find code through the
`Explore` subagent when it takes more than a couple of searches. Write the edge/error and e2e tests
the contract names. While iterating, run `sh .harness/scripts/verify.sh Lint Typecheck` and the
tests you touched ("Test (one file)" row); the full suite belongs to step 3. Over the §6 budget:
write the reason in §6 before continuing. Don't grade your own work.

## 3. Verify
Run `/harness-verify`. REVISE: fix the listed defects and repeat, up to MAX_ROUNDS
(`loops/loop-state.md`); the same part twice: `loops/maker-checker-loop.md` → Parameters. PASS: ask the user to run `/harness-record`.
