---
name: harness-bootstrap
description: Scaffold the portable build harness (.harness/ tracking + loops + rubric, root entry-point pointers, and the optional .claude/ enforcement layer) into the current repo, or adopt an existing codebase into it. Use when asked to install, set up, scaffold, or adopt the build harness.
license: MIT
compatibility: Needs git, python3 and a POSIX shell.
allowed-tools: Read, Write, Bash(git status *), Bash(git init *), Bash(jq *)
effort: medium
---

# Scaffold the harness

The whole product is one file, `assets/HARNESS-BOOTSTRAP.md` in this skill's folder.
Read the first 326 lines, down to the MACHINERY banner; below it are the files a script copies. Follow
its "How to use" prompt in the current repo.

**Before you run the script, tell the user** in a message of its own that it also writes permission rules and
hooks for Claude Code under `.claude/`, a protected path. Then run it from the repo's root:

```sh
f="${CLAUDE_SKILL_DIR}/assets/HARNESS-BOOTSTRAP.md"
[ -f "$f" ] || echo "not found, nothing written: $f"
[ -f "$f" ] && sed -n '/^# scaffold:begin/,/^# scaffold:end/p' "$f" | python3 -I - "$f" .
```

If you still see a variable in the first line, put the full path of the folder this skill is in there.

Don't copy `HARNESS-BOOTSTRAP.md` into the repo, and don't delete this skill's own copy.

In Claude Code, keep the `.claude/` layer and merge it into an existing `.claude/settings.json`.
The script lists what was refused. Don't work around a refusal: add `--no-claude` at the end, and give the
user the command above, with its path filled in, to run themselves.
