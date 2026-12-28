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
Read the first 329 lines, down to the MACHINERY banner; below it are the files a script copies. Follow
its "How to use" prompt in the current repo.

Run the script from the repo's root. Its first line says what it adds under `.claude/`: repeat that to the user.

```sh
f="${CLAUDE_SKILL_DIR}/assets/HARNESS-BOOTSTRAP.md"
[ -f "$f" ] || echo "not found, nothing written: $f"
[ -f "$f" ] && sed -n '/^# scaffold:begin/,/^# scaffold:end/p' "$f" | python3 -I - "$f" .
```

If you still see a variable in the first line, put the full path of the folder this skill is in there.

Add `--full` at the end when the user wants parallel lanes, one root over several git repos, a scheduled health check
or a second agent CLI at usage limits. Otherwise leave it off: those 9 files can be added later the same way,
again with `--no-claude` if the repo was set up without `.claude/`.

Don't copy `HARNESS-BOOTSTRAP.md` into the repo, and don't delete this skill's own copy.

In Claude Code, keep the `.claude/` layer and merge it into an existing `.claude/settings.json`.
The script lists what was refused. Don't work around a refusal: add `--no-claude` at the end, and give the
user the command above, with its path filled in, to run themselves.
