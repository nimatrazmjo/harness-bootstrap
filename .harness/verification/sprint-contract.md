# Sprint Contract — F012: faster verification, same score

Feature: F012 — faster verification without weaker proof
Phase: Phase 03 — Gates that hold, in any agent
Depends on: F010 (merged, PR #15)
Date: 2026-12-28. Asked for by the user the same day ("follow all of those options").

## 1. Scope & Acceptance Criteria
- [ ] A1. **Rows can run at once**, only when `Run in parallel` says `yes` in backticks. Same lines, in the order
      asked, same exit code, red output in the log. — `scripts/test-hooks.sh`
- [ ] A2. **Off by default**, also for existing installs, which have no such row. — `scripts/test-hooks.sh`
- [ ] A3. **Measured** here: one at a time against parallel, the same checks. — `CHANGELOG.md`
- [ ] A4. **Fail twice, simplify**: the loop says not to patch the same part a third time. — reading
- [ ] A5. **Don't repeat CI**: the loop says what CI runs on other systems is left to CI. — reading
- [ ] No regressions: full `verify.sh` green, CI green on all three systems.

## 2. Edge cases & failure paths
- one red row among green ones -> exit 1, all rows reported -> test-hooks
- a skipped row keeps its place -> test-hooks
- checks that share a database, port or file -> the row's text says to leave it off
- Ctrl-C doesn't stop parallel checks -> comment in verify.sh

## 3. E2E scenario
This repo with the row on: `sh .harness/scripts/verify.sh`.

## 4. Plan
1. Test. 2. `verify.sh` and the template row. 3. Two lines in the loop. 4. Turn it on here, measure. 5. Checker, PR.

## 5. Out of scope
- "Fast while editing, full before done": already the rule. Parallel tests inside one row: the project's test runner.
- Skipping the Checker's own run, or the commit gate: weaker proof.

## 6. Budget & fit
- About 40 lines in `verify.sh`, 3 in the loop, one template row, one test block. No new dependency; one new setting.

## 7. Risks
- Flaky red from shared state: opt-in.
