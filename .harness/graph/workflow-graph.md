# Workflow — one page

```mermaid
flowchart TD
    READ[read the state] -->|dirty tree, red baseline, 2 active features| REPAIR[repair: failure-modes]
    REPAIR --> READ
    READ -->|a feature| PLAN[plan: sprint contract]
    READ -->|a small change| SMALL[change it]
    PLAN --> BUILD[build]
    BUILD --> VERIFY[verify.sh: every check]
    VERIFY -->|red| BUILD
    VERIFY -->|green| CHECK{Checker, fresh context}
    CHECK -->|REVISE| BUILD
    CHECK -->|PASS| RECORD[record: evidence, tracking files]
    RECORD --> PR[push, open the PR]
    SMALL --> VERIFY2[verify.sh: every check]
    VERIFY2 -->|red| SMALL
    VERIFY2 -->|green| PR
    PR --> REVIEW{review}
    REVIEW -->|findings| FIX[fix, verify]
    FIX --> PR
    REVIEW -->|clean, CI green| MERGE[merge]
    MERGE -->|a feature| DONE[one commit: COMPLETE with its Proof line]
    DONE --> READ
    MERGE -->|a small change| READ
```

A limit reached, an unclear scope or a hard stop (`AGENTS.md`) ends the loop: stop and ask a human.

## The steps of a feature
| Step | Who | Details |
|---|---|---|
| read the state | any | `SESSION-CHECKLIST.md` → On session start; not normal: `loops/failure-modes.md` |
| plan | Planner | `verification/sprint-contract.md`; unclear scope goes to the user |
| build, verify | Maker | the thinnest step; `verify.sh` before handing over |
| check | Checker, never the Maker's context | `loops/maker-checker-loop.md`, `verification/evaluator-rubric.md` |
| record | Maker | evidence in `CHANGELOG.md`, tracking files; not `COMPLETE` yet |
| PR, review, merge | Maker fixes, fresh contexts review | `loops/pr-review-loop.md` |
| complete | Maker | after the merge: `verification/acceptance-evidence.md` → Definition of done |

A boundary violation goes back to the last clean commit, not on top of it.

## Small changes
For a fix, a dependency bump, docs or a refactor. Small means all of these:
- no new feature, and no acceptance item of an existing one changes;
- it touches no user data, login or permissions, and no public API.

Not sure? Then it isn't small.

1. Branch `fix/<slug>`, `chore/<slug>` or `docs/<slug>` from `main`. No feature id, sprint contract or rubric score.
2. Change it, with a test for what was wrong. `sh .harness/scripts/verify.sh` is green.
3. Open the PR. One independent review of the diff in a fresh context; fix what it finds.
4. CI green: merge as in `loops/pr-review-loop.md` → Merge. It gets no `COMPLETE` and no `Proof:` line.

An active feature stays active meanwhile; its tracking files don't change. In the session that made the small
change, the Claude Code Stop hook may still ask for them once it is merged: answer that it was a small change.
