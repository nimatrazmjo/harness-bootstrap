---
name: bootstrap
description: Scaffold the portable build harness (.harness/ tracking + loops + rubric, root entry-point pointers, and the optional .claude/ enforcement layer) into the current repo, or adopt an existing codebase into it. Use when asked to install, set up, scaffold, or adopt the build harness.
allowed-tools: Read, Write, Bash(git status *), Bash(git init *), Bash(jq *)
effort: medium
---

# Scaffold the harness

The whole product is one file, `${CLAUDE_PLUGIN_ROOT}/HARNESS-BOOTSTRAP.md`. Read the first 326 lines,
down to the MACHINERY banner; below it are the files a script copies. Follow its "How to use" prompt
in the current repo, with this as the scaffold command:

```sh
f="${CLAUDE_PLUGIN_ROOT}/HARNESS-BOOTSTRAP.md"
sed -n '/^# scaffold:begin/,/^# scaffold:end/p' "$f" | python3 -I - "$f" .
```

This is Claude Code, so keep the `.claude/` layer and merge it into an existing
`.claude/settings.json`. Don't copy `HARNESS-BOOTSTRAP.md` into the repo.

`.claude/` is a protected path, and the script writes permission rules and hooks there: say so before
you run it. It lists what was refused. Don't work around a refusal — add `--no-claude`, and give the
user the command above to run themselves.
