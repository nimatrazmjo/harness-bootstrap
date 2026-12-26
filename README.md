# harness-bootstrap

A portable, **LLM-agnostic**, closed-loop build harness you can drop into **any** repository —
greenfield or one that already has code. One self-contained file —
[`HARNESS-BOOTSTRAP.md`](./HARNESS-BOOTSTRAP.md) — scaffolds a project-neutral `.harness/`: the
maker-checker, PR-review, timer and goal **loops**, the workflow **graph**, the roles + rubric +
evidence discipline (with a first-class **e2e + edge-case battery**), **failure-mode** handling,
the **tracking system** (state / roadmap / task / changelog / decisions / blockers), **runtime
continuity**, and an **opt-in parallel mode** — concurrent build **lanes** (git worktrees) with a
git-native **claim ledger** (no dropped or double-claimed feature) and an **integration queue**
(lanes merge to `main` one at a time with a full re-run, so no lane breaks another).

## Works with any coding agent

The canonical operating contract lives in one vendor-neutral file, `.harness/AGENTS.md`. The
bootstrap also writes thin **entry-point pointer files** at the repo root — `AGENTS.md`,
`CLAUDE.md`, `GEMINI.md`, `.github/copilot-instructions.md`, `.cursor/rules/harness.mdc`,
`.windsurf/rules/harness.md` — that each redirect to that one contract. So the same harness
drives **Claude, Gemini / Antigravity, GitHub Copilot, Cursor, Windsurf, Codex / ChatGPT, Grok**,
or any other agent, with no content duplication and no drift. Add a one-line pointer for any tool
not listed; the contract never changes.

## Two modes

- **Greenfield** (new/empty repo) — ships **no requirement**. Product vision, roadmap, phases and
  architecture are left as placeholders you fill after scaffolding. The same original behavior.
- **Adopt** (existing repo) — the agent **reads the codebase first**, then fills the harness from
  reality: detects the toolchain + commands, picks an architecture archetype, reverse-engineers
  the module map and import boundaries, reconstructs the roadmap from what already ships (marking
  it `COMPLETE` against the repo's own green test baseline), and sets the next real increment as
  the current task. It wraps the existing project instead of restarting it; `.harness/ADOPTION.md`
  records what was adopted vs. loop-verified.

## Simple by default

The harness pushes toward the smallest change that works and code that reads like its
neighbors. Rule 6 is a **rule of three** (use an existing extension point; otherwise write the
direct version and abstract on the third occurrence). The Evaluator rubric has a **simplicity**
criterion with veto power, and a two-sided modularity criterion that penalizes speculative seams
as hard as missing ones. Each sprint contract declares a **diff budget** and the neighboring files
it matched, and the PR loop adds a separate pass that asks only *what could be deleted or inlined
and still pass?*

## Small context by design

An agent follows a short list of instructions better than a long one, so the harness keeps out of the
way until it's needed:
- **The contract every session loads fits in 60 lines** (`.harness/AGENTS.md`). It holds only what
  applies to every task, and says when to read the rest.
- **Checks are quiet.** `.harness/scripts/verify.sh` prints one line per green check and the last lines
  of a red one. Every hook, loop and agent runs checks through it.
- **Style is the linter's job.** Typecheck and lint run before Claude stops, and it hears about them
  only when they're red.
- **It grows by failure, not by foresight.** `.harness/README.md` → *Changing the harness* says when
  something earns a place, and at which level.

This follows two HumanLayer posts:
[Writing a good CLAUDE.md](https://www.humanlayer.dev/blog/writing-a-good-claude-md) and
[Skill issue: harness engineering for coding agents](https://www.humanlayer.dev/blog/skill-issue-harness-engineering-for-coding-agents).

## Use it in any repo

**Claude Code** — install as a plugin, then ask it to set up the harness:

```
/plugin install harness --marketplace nimatrazmjo/harness-bootstrap
```

**Any agent** — pull the file into the target repo:

```bash
curl -fsSL https://raw.githubusercontent.com/nimatrazmjo/harness-bootstrap/main/HARNESS-BOOTSTRAP.md -o HARNESS-BOOTSTRAP.md
```

Then tell your coding agent, in that repo, to follow the **How to use** prompt at the top of
`HARNESS-BOOTSTRAP.md`. It reads only the part above the MACHINERY banner and runs the script embedded
there, which writes the files and never overwrites yours. The same part lists what you fill in
afterward, per mode.

## Parallel features (opt-in)

The harness ships single-feature-at-a-time (`MAX_LANES=1`). Turn on parallel work by setting
`MAX_LANES > 1` in `.harness/LANES.md`: mark each feature's `deps:` in `ROADMAP.md` and the
parallel plan, and the ready set + lane/integration loops do the rest. Two git-level guarantees
keep it safe: **claiming** a feature is a commit to `main` (a mutex — no feature dropped or
double-claimed); and the **integration queue** merges lanes one at a time with a full re-run on
the integrated `main` (cross-feature regressions caught before they land).

## What it produces

**51 files**: 45 under `.harness/` (incl. two git hooks and `verify.sh`) + 6 tool entry-point pointers
at the repo root, plus an **optional Claude Code layer** of 16 files under `.claude/` (67 total). The
full tree and a short self-check are at the top of `HARNESS-BOOTSTRAP.md`.

## Optional: Claude Code enforcement (`.claude/`)

Markdown stays the source of truth and works in any agent. In Claude Code, the optional layer
adds teeth to rules the markdown already states:
- **Permissions**: deny reading `.env`/secrets and force pushes; ask before destructive git;
  allow routine git/gh. This is the floor, not the rulebook.
- **Hooks**: SessionStart injects project state (also after compaction). PreToolUse blocks marking
  `COMPLETE` while boundaries fail, and machinery edits on feature branches. Stop runs typecheck and
  lint after code changed, and blocks ending a session with stale tracking files or a `COMPLETE` with
  no evidence. (Commits on a red suite and force pushes are blocked by git's own hooks, for every
  agent.)
- **Skills**: `/harness-start`, `/harness-feature`, `/harness-verify`, `/harness-record`,
  `/harness-lane`.
- **Subagents**: `evaluator`, `simplicity-reviewer`, `integrator`. The Checker runs in its own
  context window instead of the one that wrote the code.

Other agents ignore `.claude/` and still get the full harness. Measure the value with
`claude plugin eval .` (with vs. without the plugin; cases in `evals/`). `scripts/test-hooks.sh` tests
the hooks, `scripts/e2e.sh` the install; `sh .harness/scripts/verify.sh` runs both.

## This repo dogfoods itself

`harness-bootstrap` is itself an **adopted** repo: it carries its own `.harness/` (generated from
`HARNESS-BOOTSTRAP.md` and populated via Adopt mode — archetype **D, docs/tooling**). The product
is the single file `HARNESS-BOOTSTRAP.md`; the generated `.harness/` machinery mirrors it, while
the requirement/tracking files there are hand-maintained for this repo. See
[`.harness/PROJECT_STATE.md`](./.harness/PROJECT_STATE.md) and
[`.harness/ADOPTION.md`](./.harness/ADOPTION.md).
