# Sprint Contract — F010: a smaller default

Feature: F010 — a smaller default install and a shorter path for small work
Phase: Phase 03 — Gates that hold, in any agent
Depends on: F008 (COMPLETE, merged)
Date: 2026-12-28. Plan approved by the user the same day.

## 1. Scope & Acceptance Criteria
- [ ] A1. **Fewer files.** A default install writes 58 files, not 68. `--full` adds 9 (67): parallel lanes with their
      skill and agent, `REPOS.md`, the timer loop, runtime failover. `--no-claude`: 44, or 51 with `--full`. — `scripts/e2e.sh`
- [ ] A2. **The default stands alone.** No default file sends an agent to an optional one, except the contract's one
      row and `README.md` → Optional parts. `verify.sh` and the hooks work without them. — boundary rule 6, `scripts/e2e.sh`
- [ ] A3. **Optional parts can come later.** Running the setup again with `--full` adds the 9 and changes nothing
      else; the result equals `--full` at once. — `scripts/e2e.sh`
- [ ] A4. **A short path for small changes**: checks, one independent review, PR. "Small" is defined: no new feature,
      no user data, login or permissions, no public API. Stop doesn't ask for the active feature's tracking files on
      such a branch. — reading, `scripts/test-hooks.sh`
- [ ] A5. **One Checker pass by default**, two for user data, login or permissions, a public API. The same rule in
      every file that names it. — reading, `grep`
- [ ] A6. **The workflow is one short page**; `graph.json` is gone. What a single lane needs to merge is in the PR loop. — reading
- [ ] A7. **Existing installs keep working**: nothing is removed from a repo, the guard still knows the optional
      files. — `scripts/e2e.sh`, `scripts/test-hooks.sh`
- [ ] No regressions: full `verify.sh` green, Debian and Alpine, CI green on all three systems.

## 2. Edge cases & failure paths
- `--full` after a default install, and `--no-claude --full` -> e2e
- a mistyped flag -> the script prints its usage and writes nothing -> e2e
- a root over several repos needs `--full` in the root only -> e2e (the children are default installs)
- a branch `chore/harness-*` is not a small change -> test-hooks
- N/A: removing files from an existing install: the user deletes what they don't use

## 3. E2E scenario
Default install, then `--full` later; `--full` at once; both without `.claude/`; the root scenario.

## 4. Plan
1. Script: `EXTRAS` and `--full`. 2. Move the lane parts out of the default files into the lane files. 3. The one-page
workflow, small changes, one pass. 4. Checker, tests, README, diagram. 5. Checker (fresh context), PR, review, merge.

## 5. Out of scope
- One flag per part: the user chose one flag. Codex (F009, parked). Evals (F011).

## 6. Budget & fit
- Expected diff: the bootstrap gets shorter by about 250 lines; about 25 files here change with it.
- Over budget: yes, about 50 files. Each changed block has its copy in this repo, and the skill's copy and the
  diagram follow. The bootstrap, which is the product, stays within the estimate (about 260 lines shorter).
- New dependency: none. New option: `--full` (A1).

## 7. Risks
- A rule that lived only in a lane file is lost for everybody else (the merge steps).
- A default file still names an optional one: rule 6 checks it.
