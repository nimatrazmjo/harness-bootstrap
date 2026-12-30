# Sprint Contract — F011: does the harness help?

Feature: F011 — evals that show if the harness helps
Phase: Phase 03 — Gates that hold, in any agent
Depends on: F010 (COMPLETE)
Date: 2026-12-28. Plan: `reviews/F011-plan.md`; the user said to go ahead with its suggestions the same day.

## 1. Scope & Acceptance Criteria
- [ ] A1. The README stops saying that today's eval measures value. — reading
- [ ] A2. 10 tasks in seeded repos with hidden tests (4 plain, 3 two-session, 3 shortcut): each fails on its seed and
      passes on its solution. — `scripts/test-eval.sh`
- [ ] A3. A runner does both arms, resumes after a stop, and grades where the agent's code can't reach the host. —
      `scripts/test-eval.sh` with a stand-in agent; a container check with a fake token
- [ ] A4. Success, false "done", cost and time are reported per arm, category and task, losses too. — test-eval
- [ ] A5. Pilot, then the full set (once per task, DEC-040), both started by the user, and the results published. — `CHANGELOG.md`
- [ ] No regressions: full `verify.sh` green, CI green on all three systems.

## 2. Edge cases & failure paths
- plan limit or failed start -> not counted, run again -> test-eval
- work left on a branch -> graded; a weakened test -> reported and not counted as a pass -> test-eval
- a stand-in path can't start the real CLI -> test-eval

## 3. E2E scenario
`adopt`, `run`, `report` with a stand-in agent; the real run is the pilot.

## 4. Plan
1. Runner, grader, proxy, tests. 2. Tasks, written by a fresh context. 3. Pilot (user). 4. Full run (user). 5. Publish.

## 5. Out of scope
- Other models or agents; a third arm; CI running paid evals.

## 6. Budget & fit
- `evals/value/` (runner about 350 lines, first 270: the reviews added the free container check, setup stamps and report guards; grader 90, proxy 40), one test script, 10 task folders.
- New dependency, for the eval only: Docker and Claude Code in its image.

## 7. Risks
- The pilot is the first real session: flags, hooks and the proxy are proven only then.
- Tasks may be too easy to show a difference.
