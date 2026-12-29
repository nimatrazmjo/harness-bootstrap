# SESSION-CHECKLIST — start, commands, stop

The steps behind `AGENTS.md` → Every session, and the one table of project commands.

## On session start
You have read the three files `AGENTS.md` names, and nothing else yet.
1. Get a green baseline: `init` (`scripts/SCRIPTS.md`), or `sh .harness/scripts/verify.sh` until
   `init` exists. Skip it if the tree is clean and no code changed since the commit in
   `PROJECT_STATE.md` → Last verified.
2. Read the code the task touches. Correct any tracking file that disagrees with it, and note that
   in `CHANGELOG.md`.
3. Dirty tree, red baseline or more than one active feature: follow `loops/failure-modes.md`
   before any feature work.

## Commands
`verify.sh`, the git hooks and the loops read this table, so a command lives here and nowhere else.
A command that starts with `n/a` or a <placeholder> skips the row, whatever follows; otherwise the
first backticked text runs. Write a pipe as `\|`. CI runs `verify.sh` on every PR and on `main`:
`.github/workflows/verify.yml`.

| Action | Command |
|---|---|
| Install | `n/a` — no dependencies |
| Dev server | `n/a` |
| Build | `n/a` — the artifact is the source |
| Typecheck | `n/a` — Markdown |
| Lint | `{ ! command -v shellcheck >/dev/null \|\| shellcheck .claude/hooks/*.sh scripts/*.sh .harness/githooks/* .harness/scripts/verify.sh; }` (shellcheck where installed) |
| Fix lint | `n/a` |
| Test (one file) | `bash scripts/test-hooks.sh .claude/hooks .harness/githooks` (or another script in `scripts/`) |
| Test (full suite) | `python3 -I scripts/check-refs.py . && bash scripts/test-architecture.sh && bash scripts/test-hooks.sh .claude/hooks .harness/githooks && bash scripts/test-eval.sh` (pointers, the boundary check's own tests, hook behavior, the eval runner and its tasks) |
| Check boundaries | `python3 -I scripts/check-architecture.py` (`rules/layer-boundaries.md`; rule 7 is in E2E) |
| E2E | `bash scripts/e2e.sh` (the documented install into scratch repos, and drift between the blocks and the copies here) |
| Verify baseline | `sh .harness/scripts/verify.sh` |
| Run in parallel | `yes` |
| Progress % | count the `ROADMAP.md` checkboxes |

## Session-completion protocol (before you stop)
For a small change (`graph/workflow-graph.md` → Small changes) only step 1 applies.

1. `sh .harness/scripts/verify.sh` is green, or `PROJECT_STATE.md` names the red row.
2. Phase file and `ROADMAP.md`: status, checkbox, counts.
3. `CHANGELOG.md`: an entry with evidence for anything that reached `COMPLETE`.
4. `CURRENT_TASK.md`: the exact next step (file, function, the check that proves it).
5. `PROJECT_STATE.md`: rewritten for a cold reader, with branch and commit, or
   `Working tree: DIRTY`.
6. `BLOCKERS.md` and `DECISIONS.md`, if anything changed.
7. The Checker passed the feature: `loops/pr-review-loop.md`. Take the next feature only
   after the merge.
8. `state/clean-state-checklist.md`.
