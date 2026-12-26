Follow-up to #2: two commits that reached its branch after the merge, fixes for the second review, and the new plan.

## Changes
- **Security**: in Claude Code, editing the Commands table or `verify.sh` now asks first. `verify.sh` is pre-approved and runs whatever the table says (DEC-027).
- **README**: quick start for new and existing repos: install, fill in, check and commit, daily use.
- **Simplicity cuts**: repeated docs removed. `scripts/scaffold.py` is deleted; use the command under "How to use" in `HARNESS-BOOTSTRAP.md` (DEC-025).
- **Tracking**: F005 is `COMPLETE`.
- **Plan**: next is F006, a root orchestrator for several git repos, then F004 (boundary check + CI). Monorepo areas are parked (DEC-026).

## Evidence
- Lint, 81 hook checks and 40 install checks pass on macOS.
- README step 3 run in a scratch repo: commits the harness files only, leaves an unrelated file alone.

## Look at
- The new prompt covers Claude's edit tools, not a shell command that writes those two files.
- The prompt itself wasn't tried in a live session; the rule syntax follows the Claude Code docs.
- Not reviewed yet: `/code-review` on this PR.
