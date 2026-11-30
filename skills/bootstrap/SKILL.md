---
name: bootstrap
description: Scaffold the portable build harness (.harness/ tracking + loops + rubric, root entry-point pointers, and the optional .claude/ enforcement layer) into the current repo, or adopt an existing codebase into it. Use when asked to install, set up, scaffold, or adopt the build harness.
allowed-tools: Read, Write, Bash(git status *), Bash(git init *), Bash(mkdir *), Bash(jq *), Bash(bash -n *)
effort: medium
---

# Scaffold the harness

The whole product is one file: `${CLAUDE_PLUGIN_ROOT}/HARNESS-BOOTSTRAP.md`. Read it in full.

Then follow its "How to use" prompt in the current repo. This is Claude Code, so include the
*Optional — Claude Code layer* section, and merge into an existing `.claude/settings.json`.
Don't copy `HARNESS-BOOTSTRAP.md` into the repo.

`.claude/` is a protected path: Claude Code asks before writing there, and a session that can't
ask refuses. Don't work around a refusal — list the `.claude/` files you skipped and tell the
user to approve them or re-run the skill interactively.
