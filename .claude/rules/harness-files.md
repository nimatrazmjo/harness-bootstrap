---
paths:
  - ".harness/**"
---

# Editing .harness/

- **Tracking** (`PROJECT_STATE`, `CURRENT_TASK`, `ROADMAP`, `phases/`, `CHANGELOG`, `DECISIONS`,
  `BLOCKERS`, `LANES`, `loops/loop-state.md`): keep it current as you work.
- **Machinery** (the contract, `REPOS.md`, loops, graph, verification, scripts, hooks): the rules. Never edit it
  to make a check pass. Change it on a `chore/harness-<slug>` branch, following
  `.harness/README.md` → Changing the harness. On feature and lane branches the PreToolUse hook
  blocks it and names the file.
