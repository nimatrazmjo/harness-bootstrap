# F005 — PR review (`/code-review`, PR #2)

Round 1 (2026-12-26): 7 findings, all important, all fixed; a test for each.

| # | Finding | Fix |
|---|---|---|
| 1 | Stop hook ran an auto-fixing lint over edits made before the session | session start stores the tree; unchanged = no checks; Lint is check-only (DEC-023) |
| 2 | Lint fixed files first, later checks passed on code that wasn't committed | Lint is check-only; new `Fix lint` row that nothing runs by itself |
| 3 | An edit made while the checks ran was recorded as checked | fingerprint taken before the run |
| 4 | Interrupted install left a cut-off file that the next run skipped | write to `.partial`, then rename |
| 5 | `verify.sh` waited for a server a check left running | output goes to a file |
| 6 | Stop hook wanted a CHANGELOG entry for unfinished work | only at `COMPLETE`, as the checklist says |
| 7 | Pointer check read lane worktrees and broke every commit | reads what git lists |

Round 2 (2026-12-26, after PR #2 merged): 6 findings, all important, fixed in the follow-up PR.

| # | Finding | Fix |
|---|---|---|
| 1 | README: no way forward when the existing suite is red | says what to do |
| 2 | README: `git add -A` could commit unrelated files | stages the harness paths only |
| 3 | README: skills and hooks may not load in the installing session | start a new session first |
| 4 | CURRENT_TASK and the scope guard named the wrong next feature | F006 |
| 5 | Phase file without F006, and with old statuses | added and corrected |
| 6 | Pre-approved `verify.sh` runs whatever the Commands table says | editing either asks first (DEC-027); a shell command that writes them isn't covered |

Round 3 (2026-12-26, PR #3): 4 findings, all fixed; `scripts/e2e.sh` now runs the README's commands.

| # | Finding | Fix |
|---|---|---|
| 1 | README: appending to a `.gitignore` without a last newline broke its last rule, e.g. `.env` | starts on a new line |
| 2 | README: `git add` staged nothing after `--no-claude`; ignored paths left out silently | `.claude` only if there; says what to do when a path is ignored |
| 3 | Plugin version unchanged, so installed copies may not update | 0.4.1 |
| 4 | README: whole `.cursor` / `.windsurf` staged, private files included | exact files; commit is a separate step |
