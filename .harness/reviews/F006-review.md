# F006 — PR review (`/code-review`, PR #4)

Round 1 (2026-12-27): 4 findings, 3 important and 1 nit, all fixed; a test for each.

| # | Finding | Fix |
|---|---|---|
| 1 | Starting a session in the root reset the Stop gate of a session open in a child | the root's record of a child is a separate one, `.git/harness/root/` |
| 2 | A mistake in `REPOS.md` hid red code: a lane of the root, or a child the list leaves out | a lane always answers for itself; the repo Claude is in is checked too |
| 3 | Deleting a row in `REPOS.md` on a feature branch took a repo out of every check | it is machinery now, and editing it asks first (DEC-029) |
| 4 | Infra deny rules missed options before the subcommand (`kubectl -n prod delete`) | rules for that form; the docs say what they can't stop |
