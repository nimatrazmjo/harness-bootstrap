# .claude/ — optional Claude Code layer for the harness

This folder makes Claude Code enforce rules `.harness/AGENTS.md` already states. It adds no new
rules. Delete it and the harness still works: the markdown is the source of truth.

## The deny list is the floor, not the rulebook
`settings.json` → `permissions.deny` holds only what no rule should ever bend: reading `.env`,
secrets and keys, force pushes, and changing real infrastructure (`terraform apply`, `kubectl delete`, …). Most rules stay in markdown, where the model weighs them.
Deny rules match command text, so they are partial for Bash (`git -C . push --force`, a script
that opens `.env` or runs `terraform apply`). The hooks back them up; for OS-level enforcement, use
sandboxing. What really protects an environment is an agent without credentials for it.
`ask` covers destructive git. `allow` covers routine git/gh and `verify.sh`, so auto mode stops
prompting — **add the commands you run directly**, e.g. `"Bash(npm test *)"` for one test file.

## Hooks → rules
| Hook | Does | Rule |
|---|---|---|
| `session-start.sh` | prints PROJECT_STATE + CURRENT_TASK into context at startup/resume/clear/compact | 1 |
| `pre-tool.sh` | blocks edits to the harness's own files on every branch but `chore/harness-*`, once they are committed and filled in; there it asks before a change to filled-in commands | never edit rules to pass |
| `stop.sh` | after code changed: runs the Lint and Typecheck rows; says nothing when green, hands Claude the errors when red | 3 |
| `stop.sh` | blocks stopping when code changed but PROJECT_STATE / CURRENT_TASK didn't, or a feature is newly `COMPLETE` without a new `Proof: <FID> PASS` line in CHANGELOG | 3, 8 |

Commit-on-green, `COMPLETE` only with proof and no-force-push are not Claude hooks: git enforces them for every agent via
`.harness/githooks` (`session-start.sh` sets `core.hooksPath` when it's unset).
Every gate runs `.harness/scripts/verify.sh`, which reads `SESSION-CHECKLIST.md` → Commands. Keep Lint
and Typecheck to seconds, since they run at the end of each turn that changed code; a slow check
belongs in the full suite or CI. In a root over several repos the hooks cover the child repos too
(`.harness/REPOS.md`). The Stop hook nudges once per stop (`stop_hook_active`), then lets Claude stop. Needs `bash` + `jq`.

## Also here
- `skills/` — `/harness-start`, `/harness-feature`, `/harness-verify`, `/harness-record` and
  `/harness-lane` (the last two run only when you ask).
- `agents/` — `evaluator`, `simplicity-reviewer`, `integrator`: fresh contexts, per
  `.harness/verification/roles.md`.
- `rules/` — context discipline (always loaded); `.harness/` and test guidance (loaded by path).

Before you add to this layer, read `.harness/README.md` → Changing the harness. Here that means: a
rule with `paths:` over one without, and a skill for a procedure.

`verify.sh` runs without a prompt and executes whatever `SESSION-CHECKLIST.md` → Commands says. Once that
table is filled in and committed, `pre-tool.sh` guards it. Editing `verify.sh` or `REPOS.md`, which decides
which repos are checked, also asks first. That covers the edit tools, not a shell command that writes them.

Git-ignore `.claude/settings.local.json` and `.claude/worktrees/`.
