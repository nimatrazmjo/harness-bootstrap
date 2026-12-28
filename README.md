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

## Quick start

Works the same in a new or an existing repo. You need `git`, `python3` and a POSIX shell (macOS, Linux,
WSL), plus `bash` and `jq` for the Claude Code hooks.

### Shortcuts: pick your case

Load the setup skill once in your terminal (needs Node.js), then copy the block that fits. For Codex, write
`codex` instead of `claude`.

```bash
harness=$(npx -y skills use nimatrazmjo/harness-bootstrap@bootstrap)
```

**One new repo**

```bash
mkdir my-app && cd my-app && git init
claude "$harness Set up the build harness. This is a new project."
```

**One existing repo**

```bash
cd my-app
claude "$harness Set up the build harness around the code in this repo."
```

**Several new repos, with an orchestrator** (a root harness above them)

```bash
mkdir my-product && cd my-product
for repo in backend frontend; do git init "$repo"; done
claude "$harness These new repos belong together. Set up the root harness here and a harness in each repo."
```

**Several existing repos, with an orchestrator**: put them side by side in one folder first

```bash
cd my-product      # holds backend/, frontend/, …
claude "$harness These repos belong together. Set up the root harness here and a harness in each repo that has none."
```

With an orchestrator, the agent shows you the list of repos and asks before it touches one. More:
[Several git repos that belong together](#several-git-repos-that-belong-together). Then go on with
[2. Fill it in](#2-fill-it-in).

### 1. Install it (other ways)

Run these in the root of your repo. In a new project, run `git init` first.

**Any agent, with `npx`** (needs Node.js; leaves no skill behind):

```bash
npx skills use nimatrazmjo/harness-bootstrap@bootstrap --agent claude-code   # or codex
```

If the agent asks what to do, say "set up the build harness".

For another agent, `npx skills add nimatrazmjo/harness-bootstrap` installs the setup skill in the repo. Then
say the same to the agent. You need the skill only once, so take it out again before you commit:
`npx skills remove bootstrap`, and delete `skills-lock.json` if it lists no other skills.

**Claude Code plugin** (once per machine):

```bash
claude plugin install harness --marketplace nimatrazmjo/harness-bootstrap
claude "/harness:bootstrap"
```

**One file, nothing to install** (any agent):

```bash
curl -fsSLO https://raw.githubusercontent.com/nimatrazmjo/harness-bootstrap/main/HARNESS-BOOTSTRAP.md
```

Then tell the agent:

> Follow the "How to use" prompt at the top of HARNESS-BOOTSTRAP.md.

In every case, a script writes the files and never overwrites yours. If you already have a `CLAUDE.md` or
`AGENTS.md`, it only adds a pointer at the end.

### 2. Fill it in

| | New repo | Existing repo |
|---|---|---|
| The agent | leaves placeholders | reads your code and fills in commands, architecture and roadmap |
| You | describe the product, the first features and the test commands | check what it wrote: `.harness/ADOPTION.md`, the top of `.harness/AGENTS.md`, and the Commands table in `.harness/SESSION-CHECKLIST.md` |

For a new repo you can say: *"Fill in the harness for this product: … Ask me what you don't know."*

### 3. Check it, then commit

```bash
sh .harness/scripts/verify.sh   # each row says ok, skip or FAIL
rm -f HARNESS-BOOTSTRAP.md      # if you downloaded it and it is still there
printf '\n.claude/settings.local.json\n.claude/worktrees/\n' >> .gitignore
git add .gitignore .harness AGENTS.md CLAUDE.md GEMINI.md
git add .github/copilot-instructions.md .cursor/rules/harness.mdc .windsurf/rules/harness.md
[ ! -f .claude/settings.json ] || (cd .claude && git add README.md settings.json hooks rules skills agents)
git status                      # anything staged that isn't the harness? git reset <file>
```

If git says a path is ignored, your `.gitignore` hides that file: `git add -f <file>` if you want it in the
repo. When only harness files are staged:

```bash
git commit -m "chore: add build harness"
```

**Tests already red before the harness?** Then every commit is blocked, this one too. Fix them first, or
set the *Test (full suite)* row in `.harness/SESSION-CHECKLIST.md` to `n/a`, write the reason in
`.harness/BLOCKERS.md`, and make fixing the suite your first task.

### 4. Work with it

Start a new agent session first, so it loads the new files.

| Step | Claude Code | Any other agent |
|---|---|---|
| Start a session | `/harness-start` | "Read `.harness/AGENTS.md` and start the session." |
| Build the current feature | `/harness-feature` | "Continue the feature in `.harness/CURRENT_TASK.md`." |
| Verify and score it | `/harness-verify` | "Run the maker-checker loop on it." |
| Commit and open the PR | `/harness-record` | "Record the feature and open the PR." |

### Several git repos that belong together

Put them side by side in one folder and install the harness in that folder too. It becomes a small git repo
of its own, the root:

```
my-product/     root: the list of repos, features that span them, checks of all of them together
├── backend/    its own git repo, with its own harness
├── frontend/   its own git repo, with its own harness
└── k8s/        its own git repo, with its own harness
```

Tell the agent: *"These repos belong together. Set up the root harness here."* It proposes the list for
`.harness/REPOS.md` and asks before it touches a repo. Then `sh .harness/scripts/verify.sh` in the root checks
every repo and prints one line for each. A repo still works the same when someone clones only that one.

**Monorepo?** It installs at the root, with one command per check for the whole repo.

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

## Parallel features (opt-in)

The harness ships single-feature-at-a-time (`MAX_LANES=1`). Turn on parallel work by setting
`MAX_LANES > 1` in `.harness/LANES.md`: mark each feature's `deps:` in `ROADMAP.md` and the
parallel plan, and the ready set + lane/integration loops do the rest. Two git-level guarantees
keep it safe: **claiming** a feature is a commit to `main` (a mutex — no feature dropped or
double-claimed); and the **integration queue** merges lanes one at a time with a full re-run on
the integrated `main` (cross-feature regressions caught before they land).

## What it produces

**52 files**: 46 under `.harness/` (incl. two git hooks and `verify.sh`) + 6 tool entry-point pointers
at the repo root, plus an **optional Claude Code layer** of 16 files under `.claude/` (68 total). The
full tree and a short self-check are at the top of `HARNESS-BOOTSTRAP.md`.

## Optional: Claude Code enforcement (`.claude/`)

Markdown stays the source of truth and works in any agent. In Claude Code, the optional layer
adds teeth to rules the markdown already states:
- **Permissions**: deny reading `.env`/secrets and force pushes; ask before destructive git;
  allow routine git/gh. This is the floor, not the rulebook.
- **Hooks**: SessionStart injects project state (also after compaction). PreToolUse blocks
  edits to the harness's own files, except on a `chore/harness-*` branch. Stop runs typecheck and
  lint after code changed, and blocks ending a session with stale tracking files or a `COMPLETE` with
  no evidence. (Commits on a red suite, a `COMPLETE` without proof and force pushes are blocked by
  git's own hooks, for every agent.)
- **Skills**: `/harness-start`, `/harness-feature`, `/harness-verify`, `/harness-record`,
  `/harness-lane`.
- **Subagents**: `evaluator`, `simplicity-reviewer`, `integrator`. The Checker runs in its own
  context window instead of the one that wrote the code.

Other agents ignore `.claude/` and still get the full harness. Measure the value with
`claude plugin eval .` (with vs. without the plugin; cases in `evals/`). `scripts/test-hooks.sh` tests
the hooks, `scripts/e2e.sh` the install; `sh .harness/scripts/verify.sh` runs every check, and so does CI on
each PR (Ubuntu, macOS, Alpine).

## This repo dogfoods itself

`harness-bootstrap` is itself an **adopted** repo: it carries its own `.harness/` (generated from
`HARNESS-BOOTSTRAP.md` and populated via Adopt mode — archetype **D, docs/tooling**). The product
is the single file `HARNESS-BOOTSTRAP.md`; the generated `.harness/` machinery mirrors it, while
the requirement/tracking files there are hand-maintained for this repo. See
[`.harness/PROJECT_STATE.md`](./.harness/PROJECT_STATE.md) and
[`.harness/ADOPTION.md`](./.harness/ADOPTION.md).

## License

[MIT](./LICENSE)
