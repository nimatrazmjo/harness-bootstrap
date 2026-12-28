# F010 — PR #15 review (`/code-review`, 494b38f)

1. important — a lane could merge without the queue -> fixed: Merge says a lane follows its own rule.
2. important — the contract had no exception for a small change -> fixed: rules 2 and 9, Session-completion.
3. important — adding `--full` later could install `.claude/` on a repo that left it out -> fixed: keep `--no-claude`.
4. nit — Stop may ask again after a small change is merged -> not fixed: known limit; guessing from history failed three times.
