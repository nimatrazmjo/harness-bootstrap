# AGENTS.md — Operating Contract (canonical, vendor-neutral)

`HARNESS-BOOTSTRAP.md` is the product: one file that gives any repo a closed-loop build harness, for
any coding agent. This repo runs on its own harness, so most files under `.harness/` and `.claude/`
are copies of its blocks: edit the bootstrap, never only the copy (`architecture/ARCHITECTURE.md`).
**Stack**: Markdown, POSIX sh, `python3` stdlib. No other dependency.

The one contract for every agent and every task in this repo; root tool files only point here. If
a request conflicts with it, follow it and say so. Paths are relative to `.harness/`. What applies
only sometimes lives in the file named beside it: read that file when you get there, not before.

## Every session
1. **Start**: read `PROJECT_STATE.md`, `CURRENT_TASK.md` and the active feature's section of its
   `phases/` file, then follow `SESSION-CHECKLIST.md` → On session start.
2. **Work**: sprint contract → build → verify → Checker → record → PR → merge
   (`graph/workflow-graph.md`). A small change takes its short path: verify → PR → one independent review → merge.
3. **Verify**, from the repo root: `sh .harness/scripts/verify.sh Lint Typecheck` and the tests you
   touched while you work; `sh .harness/scripts/verify.sh` (every check) before you call it done.
4. **Stop**: `SESSION-CHECKLIST.md` → Session-completion protocol.

## The ten rules
1. **Tracking before memory.** These files are the project's state, not the conversation. The code is
   the truth for what exists: where a tracking file disagrees, fix the file.
2. **One feature at a time.** Only the one in `CURRENT_TASK.md`, until it is merged; a small change may
   go beside it.
3. **No victory without evidence.** `COMPLETE` means every item in
   `verification/acceptance-evidence.md` → Definition of done, with the proof in `CHANGELOG.md`.
4. **Respect layer boundaries** (`rules/layer-boundaries.md`). A violation blocks done.
5. **Stay in scope.** Build only the active phase (`rules/scope-guard.md`); park the rest in
   `BLOCKERS.md`.
6. **Rule of three.** Use an extension point that exists (`architecture/MODULES.md`). Otherwise
   write the direct version; abstract on the third real occurrence, recorded in `DECISIONS.md`.
7. **Separate maker from checker.** A fresh context scores the work against
   `verification/evaluator-rubric.md`. You may not approve your own work by assertion.
8. **Persist state before you stop.** A cold session must be able to continue from these files.
9. **Small, reversible steps.** The thinnest demonstrable slice, on `feat/<FID>` (small change:
   `fix/`, `docs/`, `chore/<slug>`; harness files: `chore/harness-<slug>`). No drive-by refactors.
10. **Make failures visible.** If you can't see why it failed, add a log before you add a fix.

Statuses, only these: `NOT STARTED` · `IN PROGRESS` · `BLOCKED` · `IN REVIEW` · `COMPLETE` ·
`DEPRECATED`.

## Read when
| When | Read |
|---|---|
| `LANES.md`, `REPOS.md` or `RUNTIME-CONTINUITY.md` exists | `README.md` → Optional parts, before anything else |
| dirty tree, red check, flaky test, conflict, same mistake twice | `loops/failure-modes.md` |
| picking the next feature | `ROADMAP.md` |
| planning a feature | `verification/sprint-contract.md`, `architecture/ARCHITECTURE.md` |
| changing a dependency, the architecture or a past choice | `DECISIONS.md` |
| writing code, tests or a commit | `rules/conventions.md` |
| the Checker passed the feature | `loops/pr-review-loop.md` |
| changing a feature marked "adopted" | `ADOPTION.md` |
| close to a usage or session limit | `SESSION-CHECKLIST.md` → Session-completion protocol |
| changing these rules | `README.md` → Changing the harness |

## Hard stops (ask a human)
- The change would delete user data or break a public API contract.
- Scope or acceptance is ambiguous and these files don't resolve it.
- A loop hit its limit (`MAX_ROUNDS`, `MAX_PR_ROUNDS`).
