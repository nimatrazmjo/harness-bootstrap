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
