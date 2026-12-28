The fixes from the second `/code-review` of #11, which was merged just before they were pushed.

- **Roadmap status**: read from the status in backticks; sub-tasks never set it. A separate `COMPLETE` next to another status is refused as unclear. Before, some wordings let a feature complete without its `Proof:` line, and others blocked normal commits.
- **Commands table**: a table with only `n/a` filled in stays editable. On `chore/harness-*`, Claude Code asks before a change once the table has a command, because `verify.sh` runs those without asking.
- **Plugin version**: 0.7.0, so installed plugins update.

**Known limit**: `git commit --amend` is compared with the commit it replaces. The message says what to do.

**Tested**: full `verify.sh` on macOS; 373 hook checks and 59 install checks on Debian and Alpine. The prompt is tested at script level, not in a live session yet.
