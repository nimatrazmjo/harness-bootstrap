# harness-bootstrap

A portable, **LLM-agnostic**, closed-loop build harness you can drop into **any** repository —
greenfield or one that already has code. One self-contained file —
[`HARNESS-BOOTSTRAP.md`](./HARNESS-BOOTSTRAP.md) — scaffolds a project-neutral `.harness/`:
the build and review **loops**, one page of **workflow**, roles + rubric + evidence discipline (with an **e2e +
edge-case battery**), **failure-mode** handling, and the **tracking system** (state / roadmap / task / changelog /
decisions / blockers) that lets any session or tool continue. Parallel features and a root over several repos
are optional.

## Quick start

You need `git`, `python3` and a POSIX shell (macOS, Linux, WSL), plus `bash` and `jq` for Claude Code. Step 1 also
uses Node.js; you can [install without it](#install-without-nodejs).

### 1. Add the skill

In the root of your repo (new project: `git init` first):

```bash
npx skills add nimatrazmjo/harness-bootstrap
```

This only gives your agent the skill. **Nothing is set up yet**: there is no `.harness/` until step 2.

### 2. Tell your agent

Open your agent in that folder and say:

| | Say | Then |
|---|---|---|
| **New repo** | "Set up the build harness for a new project. I want to build …. Ask me what you don't know." | answer its questions |
| **Existing repo** | "Set up the build harness around the code in this repo." | check what it wrote in `.harness/ADOPTION.md` and `.harness/SESSION-CHECKLIST.md` → Commands |

**Example.** An existing web shop, in Claude Code. Start `claude` in the repo's root (a session that was already open
doesn't know the new skill) and paste:

```text
/harness-bootstrap Set up the build harness around the code in this repo.
Tests: npm test. Lint already fails: don't fix it now, log it as debt and leave Lint off.
The next feature is a discount code at checkout.
Ask me when something is unclear.
```

In another agent, leave out `/harness-bootstrap` and start with "Use the harness-bootstrap skill."

What happens then:

1. **The agent finds the skill.** `npx skills add` put it in `.claude/skills/harness-bootstrap/` (Claude Code) or
   `.agents/skills/harness-bootstrap/` (other agents). An agent sees each skill's name and description at the start, and
   loads it when you name it or when your request matches. You don't copy or attach a file.
2. **It reads the instructions**: `SKILL.md`, then only the top of `HARNESS-BOOTSTRAP.md`, which comes with the skill.
3. **A script writes the files** from the rest of that file. It prints what it did, for example
   `created 57`, `appended 1 CLAUDE.md`, `skipped 0`, `refused 0`, `malformed 0`.
4. **It fills them in from your code**: commands, architecture, what is already built, the next feature. In a new repo
   the parts it can't know stay marked `<<FILL: …>>`.
5. **It reports, and you check**: step 3.

It never overwrites your files; to an `AGENTS.md`, `CLAUDE.md` or `GEMINI.md` you already have, it adds a pointer to
the harness. Afterwards you don't need the skill any more: `npx skills remove harness-bootstrap`,
and delete `skills-lock.json` if it lists no other skill.

<a id="install-without-nodejs"></a>
<details>
<summary>Install without Node.js</summary>

Claude Code plugin:

```bash
claude plugin install harness --marketplace nimatrazmjo/harness-bootstrap
claude "/harness:harness-bootstrap"
```

Any agent: download one file, then say *"Follow the 'How to use' prompt at the top of HARNESS-BOOTSTRAP.md."*

```bash
curl -fsSLO https://raw.githubusercontent.com/nimatrazmjo/harness-bootstrap/main/HARNESS-BOOTSTRAP.md
```

</details>

### 3. Check it, then commit

```bash
sh .harness/scripts/verify.sh   # each row says ok, skip or FAIL
rm -f HARNESS-BOOTSTRAP.md      # only there if you downloaded it
printf '\n.claude/settings.local.json\n.claude/worktrees/\n' >> .gitignore
git add .gitignore .harness AGENTS.md CLAUDE.md GEMINI.md
git add .github/copilot-instructions.md .cursor/rules/harness.mdc .windsurf/rules/harness.md
[ ! -f .claude/settings.json ] || (cd .claude && git add README.md settings.json hooks rules skills agents)
git status                      # anything staged that isn't the harness? git reset <file>
```

Only harness files staged? Then `git commit -m "chore: add build harness"`. Tests that were already red block
this commit: fix them, or set the *Test (full suite)* row in `.harness/SESSION-CHECKLIST.md` to `n/a` for now.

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

1. Every repo needs its own `git init` or clone first. Leave out repos without code, such as a profile README.
2. Add the skill in the parent folder (`my-product/`), not in the repos, and start your agent there.
3. Paste, with your own names:

   ```text
   /harness-bootstrap Set up the root harness in this folder, with --full. These repos belong together:
   - backend: existing API, adopt it. Tests: npm test
   - frontend: existing web app, adopt it. It uses the API, so it depends on backend
   - k8s: new, deployment files. It depends on both
   Set up the harness in each repo too, as its own commit. Ask me before you change a repo.
   ```

4. The agent proposes the list for `.harness/REPOS.md`, and asks how the API between the repos is checked. "Nothing yet, log
   it" is a fine answer.
5. Run `sh .harness/scripts/verify.sh` in the root. It checks every repo and prints one line for each:

   ```text
   ok    backend (main 2446553), skipped: Typecheck, E2E
   ok    frontend (main 1db6876), skipped: E2E
   ok    k8s (main 9c01f3e), skipped: Lint, Typecheck, Test (full suite), Check boundaries, E2E
   ```

6. Commit in the root and in each repo, as in step 3.

Afterwards, start your agent in the parent folder for a feature that spans repos, and in the repo itself for a feature
of that repo. The root keeps the list, the features that span repos, their merge order and the checks of all of them; it
doesn't start agents in the repos by itself. A repo still works the same when someone clones only that one.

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

![What loads into the agent's context, and when](./docs/context.svg)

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

## Small changes stay small

A feature gets the whole loop: contract, build, one independent Checker pass (two when it touches user data,
login or permissions, or a public API), PR review, merge. A small fix skips most of it: green checks, one independent review, PR.

Slow checks? In `.harness/SESSION-CHECKLIST.md` → Commands, put `yes`, with its backticks, in the `Run in parallel`
row to run Lint, tests and the rest at once. Only if they share no database, port or file, and none needs another's output
(a build the tests use, say). Set up before this existed? Copy this repo's `.harness/scripts/verify.sh` over yours and
add the row.
Ctrl-C then returns your prompt, but the checks run to their end.

## Optional parts (`--full`)

Not installed by default. Add `--full` to the setup command, or tell the agent you want one of these. You can add
them later the same way (keep `--no-claude` if you used it); nothing you have is overwritten.
- **Parallel features**: several agents, each in its own worktree. Claiming a feature is a commit to `main`, so
  none is built twice, and merges go one at a time with every check on the result.
- **Several git repos** under one root harness.
- **A scheduled health check**, and **switching to another agent CLI** at a usage limit.

## What it produces

**58 files**: 38 under `.harness/` (incl. two git hooks and `verify.sh`) + 6 tool entry-point pointers at the
repo root + 14 in an optional Claude Code layer under `.claude/` (44 with `--no-claude`). `--full` adds 9
(67 total). The full tree and a short self-check are at the top of `HARNESS-BOOTSTRAP.md`.

## Optional: Claude Code enforcement (`.claude/`)

Markdown stays the source of truth and works in any agent. In Claude Code, the optional layer
adds teeth to rules the markdown already states:
- **Permissions**: deny reading `.env`/secrets and force pushes; ask before destructive git;
  allow routine git/gh. This is the floor, not the rulebook.
- **Hooks**: SessionStart injects project state (also after compaction). PreToolUse blocks
  edits to the harness's own files, except on a `chore/harness-*` branch. Stop runs typecheck and
  lint after code changed, and blocks ending a session with stale tracking files or a `COMPLETE` with
  no evidence. (Commits on a red suite, a `COMPLETE` without proof and force pushes are blocked by
  git's own hooks, whichever agent you use. Git keeps that setting per clone: Claude Code turns it on at session start;
  with any other agent, run `git config core.hooksPath .harness/githooks` once in each new clone.)
- **Skills**: `/harness-start`, `/harness-feature`, `/harness-verify`, `/harness-record`.
- **Subagents**: `evaluator`, `simplicity-reviewer`. The Checker runs in its own
  context window instead of the one that wrote the code.

Other agents ignore `.claude/` and still get the full harness. On 10 small tasks, one run each, the
harness did not help: 10/10 passed with and without it, and with it a task cost ~18 times as much (~$1.89 against
~$0.10, the CLI's estimate) and took ~12 times as long; most of the extra cost is its reviewers, on Opus. Limits of that result: [`evals/value/RESULTS.md`](./evals/value/RESULTS.md). (`claude plugin eval .` only checks that setup writes files.) `scripts/test-hooks.sh` tests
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
