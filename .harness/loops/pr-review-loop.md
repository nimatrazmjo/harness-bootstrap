# PR Review Loop

Runs after maker-checker passes and `record` writes evidence. Local checks + a self-scored
rubric are not the same as a diff a reviewer actually looked at. This loop closes that gap:
it gates moving to the next feature on a clean, merged PR, not just a clean local run. A small change
(`graph/workflow-graph.md`) gets the review, not the simplicity pass.

## Cycle
```
after record (feature passed maker-checker):
  push branch to origin
  open a PR if none exists for this branch (reuse if one does — never open a second)
  review the PR (an independent code-review pass over the diff, not self-grading)
  simplicity pass (a second, fresh-context pass — see Review)
    CLEAN (both) + CI green -> merge (see Merge)
    ISSUES -> fix (Maker) -> commit -> push (same branch/PR) -> review again
  if issues persist for MAX_PR_ROUNDS -> escalate to human with standing findings
```
## Components

`<branch>` is `feat/<FID>` for a ROADMAP feature, or `fix/<slug>`/`docs/<slug>`/`chore/<slug>` for
work without a feature id (`rules/conventions.md`'s branch-naming exception). `<name>` is
the FID, or else the branch's slug.

### Push
`git push -u origin <branch>` (plain `git push` once upstream is set). Never force-push a
shared branch.

### Open / reuse PR
`gh pr create --base main --head <branch> --title "<type>(<scope>): <desc>"` — title
follows the commit convention (`rules/conventions.md`). Body is the write-up at
`.harness/reviews/<name>-PR.md` — write that file first, pass it as `--body-file`. Check
`gh pr list --head <branch>` before creating; if one is open, push updates to it instead.

### Review
Run a Checker-style code-review pass against the branch/PR diff, in a fresh context: a dedicated
review command, a cold second agent, or a new session. Same principle as the Checker in `maker-checker-loop.md`: it must not just trust
the Maker's summary of its own diff. Record findings in `.harness/reviews/<name>-review.md`.

### Simplicity pass
A separate pass in a fresh context (not a bullet inside the review above) with one question:
**what could be deleted or inlined and still pass acceptance?** It checks the diff against
rubric criterion 6 and the sprint contract §6 budget. Findings go to
`.harness/reviews/<name>-simplicity.md`; each is fixed or rebutted in one line.

### Fix
Findings get addressed as the Maker, committed, and pushed to the same branch — never a new
PR, never a force-push. Then review again.

## Parameters
- `MAX_PR_ROUNDS = 4` (a round here is push+review+fix, not a full maker-checker cycle —
  keep it separate from `MAX_ROUNDS` in `maker-checker-loop.md`).

## Merge
1. The PR is clean and CI is green. CI is authoritative; local green but CI red: `failure-modes.md`.
2. `main` moved since? Merge it into the branch (a pushed branch is never rebased; pre-push blocks the force
   push) and run all of `verify.sh` on the result. Red or a conflict: fix it on the branch, as one more PR round.
3. Merge, never with a force push. Ask the user first, unless they already said yes to this PR.
4. CI on `main` turns red? Revert the merge with a new commit and go back to Fix.
5. `main` is green: one commit writes `COMPLETE` to `ROADMAP.md` and the `Proof:` line together
   (`verification/acceptance-evidence.md` → Definition of done).

The next feature starts after that: open findings, red CI or an unmerged PR mean this one isn't done.

## Why after record, not before
Maker-checker already proves correctness + evidence locally. Doing the PR after `record`
means every PR opened describes a feature already proven, not a WIP diff — the PR review is
one more independent pass (real CI checks, a fresh look at the diff), not a substitute for
the local one.

## Native (Claude Code)
Review = `/code-review` (standard) or `/code-review ultra` (deep, cloud). Simplicity pass =
the `simplicity-reviewer` subagent (`.claude/agents/`). Both read the rubric from
`.harness/verification/evaluator-rubric.md`; pass its path in the prompt.
