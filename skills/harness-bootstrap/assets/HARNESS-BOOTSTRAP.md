# HARNESS-BOOTSTRAP — portable, LLM-agnostic closed-loop build harness

This one file scaffolds a complete, project-neutral `.harness/` into any repository: the build
**loops** (maker-checker, PR review, timer, goal) and their failure modes, the workflow **graph**,
the **roles + rubric + evidence** discipline with a first-class e2e requirement and edge-case
battery, the **rules and script contracts**, the **tracking system** that carries state across
sessions, and **runtime continuity**. An opt-in **parallel mode** adds worktree lanes, a git-native
claim ledger so no feature is dropped or claimed twice, and an integration queue that merges lanes
to `main` one at a time with a full re-run.

- **Two modes.** *Greenfield*: a new repo; the requirement files stay placeholders you fill in
  later. *Adopt*: a repo with code; the agent reads it first, fills the harness from what is there,
  and wraps the project instead of restarting it.
- **Any agent.** The contract is one vendor-neutral file, `.harness/AGENTS.md`. Thin files at the
  repo root send Claude, Gemini/Antigravity, GitHub Copilot, Cursor, Windsurf, Codex/ChatGPT, Grok
  and others to it. For a tool not listed, add a pointer; the contract doesn't change.
- **Small context.** The contract fits in 60 lines, holds only what applies to every session, and
  says when to read the rest. Checks print one line when green and the errors when red.
- **Optional Claude Code layer.** `.claude/` ships permissions, hooks, skills and subagents that
  enforce what the markdown states. Other agents skip it and still get the full harness.

## How to use

**Agent path.** Drop this file at the root of the target repo and tell your coding agent:

> Read the first 326 lines of `HARNESS-BOOTSTRAP.md`, down to the MACHINERY banner. Below it are file
> contents, which a script copies; don't read or retype them. Decide the **Mode** and go through
> **Preconditions**. Then run the script from the repo root. Its first line says what it adds under `.claude/`:
> repeat that in your report.
>
> **Greenfield:** leave every `<<FILL: …>>` placeholder as written. I'll bring the product, roadmap
> and architecture later.
>
> **Adopt:** follow the *Adopt procedure*. Don't invent features the code doesn't have.
>
> Then run the **Self-check** and report what it prints. Delete this file afterwards, unless it is
> itself a tracked deliverable of this repo.

```sh
sed -n '/^# scaffold:begin/,/^# scaffold:end/p' HARNESS-BOOTSTRAP.md | python3 -I - HARNESS-BOOTSTRAP.md .
```

Add `--no-claude` at the end if the repo doesn't use Claude Code. This is the script it runs:

```python
# scaffold:begin
"""Write each FILE: block of <bootstrap> under <dest>. Arguments: <bootstrap> <dest> [--no-claude]"""
import os
import sys

POINTERS = {"AGENTS.md", "CLAUDE.md", "GEMINI.md", ".github/copilot-instructions.md",
            ".cursor/rules/harness.mdc", ".windsurf/rules/harness.md"}


def blocks(lines):
    """Yield (path, body). Body is None for a malformed block or a path that leaves <dest>."""
    i = 0
    while i < len(lines):
        if lines[i].startswith("FILE: "):
            path, end = lines[i][6:].strip(), i + 2
            while end < len(lines) and lines[end] != "END>>>" and lines[end][:6] != "FILE: ":
                end += 1
            if (path and not os.path.isabs(path) and ".." not in path.split("/")
                    and lines[i + 1:i + 2] == ["<<<BEGIN"] and lines[end:end + 1] == ["END>>>"]):
                yield path, "\n".join(lines[i + 2:end]) + "\n"
                i = end
            else:
                yield path, None
        i += 1


def write(path, body, dest):
    """Create the file, or append the pointer to an existing root entry file. Never overwrite."""
    target = os.path.join(dest, path)
    if not os.path.lexists(target):
        os.makedirs(os.path.dirname(target) or ".", exist_ok=True)
        partial = target + ".partial"  # cut short, it must not pass for the finished file next time
        with open(partial, "w", encoding="utf-8", newline="\n") as f:
            f.write(body)
        if path.startswith(".harness/githooks/"):
            os.chmod(partial, 0o755)
        os.replace(partial, target)
        return "created"
    if path in POINTERS:
        with open(target, encoding="utf-8", errors="replace") as f:
            wired = ".harness/AGENTS.md" in f.read()
        if not wired:
            with open(target, "a", encoding="utf-8") as f:
                f.write("\n" + body)
            return "appended"
    return "skipped"


def main(bootstrap, dest, claude):
    report = {k: [] for k in ("created", "appended", "skipped", "refused", "malformed")}
    with open(bootstrap, encoding="utf-8") as f:
        lines = f.read().split("\n")
    if claude:
        print("Note: this also writes permission rules and hooks for Claude Code into .claude/."
              " To leave them out, add --no-claude.", flush=True)
    for path, body in blocks(lines):
        if body is None:
            report["malformed"].append(path)
        elif claude or not path.startswith(".claude/"):
            try:
                report[write(path, body, dest)].append(path)
            except OSError as e:
                report["refused"].append(f"{path} ({e.strerror})")
    for outcome, paths in report.items():
        print(outcome, len(paths), *(paths if outcome != "created" else []))
    return 1 if report["refused"] or report["malformed"] or not any(report.values()) else 0


args = [a for a in sys.argv[1:] if a != "--no-claude"]
sys.exit(main(*args, claude="--no-claude" not in sys.argv) if len(args) == 2 else __doc__)
# scaffold:end
```

It never overwrites, so running it again is safe. It lists by path what it `appended` (the pointer,
added to a root entry file you already had), `skipped` (already there), was `refused` (no permission
to write) or found `malformed`.

**Manual path (no python3).** Each block below is a complete file. Copy the text between `<<<BEGIN`
and `END>>>` to the path in its `FILE:` header; don't touch files that exist, except to append the
pointer to a root entry file. Then `chmod +x .harness/githooks/* .claude/hooks/*.sh`.

## Mode — greenfield vs. adopt (existing repo)

Decide this first. It changes only how the requirement files are filled; the machinery is identical.

**Is there application code here already** (source beyond config, docs and this file)? A dependency
manifest with real source dirs, a test suite or a build says yes.
- **No** → **Greenfield.** Scaffold with placeholders; fill the requirement later.
- **Yes** → **Adopt.** Scaffold, then run the *Adopt procedure* before you stop.

If it's ambiguous (a stub or README-only repo), treat it as greenfield and say so in `ADOPTION.md`.

## Preconditions & safety

A failed precondition degrades gracefully; it doesn't abort the scaffold.

- **Git repo**: if there is none, `git init` first; the loop needs commits. With no `origin` remote
  or no `gh`/forge CLI, scaffold anyway and note that the PR-review loop is inert until both exist.
- **Git gates**: after scaffolding, `git config core.hooksPath .harness/githooks` (pre-commit: full
  suite green; pre-push: no history rewrite). If the repo already has hooks — `core.hooksPath` set
  (husky, …) or any non-`.sample` file in `.git/hooks` (pre-commit framework, lefthook, secret
  scanners) — don't override them: call the two scripts from the existing hooks and report that.
- **Default branch**: detect it (`git symbolic-ref --short HEAD`) and use its name wherever the docs
  say `main`.
- **Several git repos in one folder** (`ls -d */.git`)? Ask whether they belong together. If so, the
  folder becomes the root, its own git repo (greenfield, unless it has code outside the children):
  1. Propose the table for `.harness/REPOS.md` (path, remote, depends on) and let the user correct it. Put
     each path in the root's `.gitignore` before you `git add`.
  2. Ask how the API contract between the repos is protected: a generated client, contract tests, an e2e
     run. Point the root's `E2E` row at it. Nothing protects it? Log that in `BLOCKERS.md`; for new repos
     suggest a client generated from the API's schema.
  3. Each child needs its own harness. Ask per child, then scaffold and adopt it there, as its own commit.
- **Toolchain**: never guess a command into the docs. In Greenfield, leave the Commands table as
  placeholders unless a manifest makes the real ones obvious.
- **Claude layer**: needs `bash` and `jq`. If `.claude/settings.json` was skipped because you have
  one, merge the harness `permissions` and `hooks` into it by hand. Git-ignore
  `.claude/settings.local.json` and `.claude/worktrees/`. If writing under `.claude/` is refused,
  don't work around it: scaffold with `--no-claude` and give the user the full command, to run
  themselves if they want the layer.

## Adopt procedure (existing repo) — read first, then fill from reality

Run this after scaffolding and before the self-check. Write down only what the code and the user
support, and only what the code doesn't already show: why it is shaped this way, the boundaries, the
command nobody would guess, the trap. Skip directory listings and overviews; an agent finds those by
looking, and they go stale. Point to `file:line` instead of pasting.

1. **Survey the repo**: manifests, entry points, test setup, CI config, existing docs. Record
   findings in `.harness/ADOPTION.md`.
2. **Commands.** Fill `.harness/SESSION-CHECKLIST.md` → Commands from the manifest and scripts,
   including how to run a single test file. Use what the repo uses; don't impose a new package
   manager. You aren't done while Test (full suite) has no command, unless the repo has no tests.
3. **Baseline.** Run `sh .harness/scripts/verify.sh`. A **green existing suite is the adoption
   evidence** for already-shipped work. A red or missing suite goes in `ADOPTION.md` and
   `BLOCKERS.md`, and standing it up is the first task. **Lint or typecheck already red?** Point the
   row at a form that is green today (changed files only, a baseline file) or set it to `n/a`, and
   log the debt in `BLOCKERS.md`. A check that is always red teaches the agent to ignore it, or to
   fix a thousand warnings nobody asked about.
4. **Archetype + architecture.** Match the closest shape in `architecture/ARCHETYPES.md`, then fill
   `ARCHITECTURE.md` + `MODULES.md` (+ `DATA_MODEL.md` / `API_SURFACE.md` where they apply). **Write
   real `rules/layer-boundaries.md` from the imports the code already follows**; this turns
   `check-architecture` from a no-op into an enforcing gate. Log boundaries the code violates today
   as debt in `BLOCKERS.md`; don't silently bless them.
5. **Roadmap from what ships.** List the built capabilities as features with permanent ids
   (`F001`…), status `COMPLETE`, real `deps:`, and evidence "adopted (pre-harness); baseline suite
   green" and a line `Proof: <FID> ADOPTED` each in `CHANGELOG.md`. Add the **next** increment(s) as `NOT STARTED`. Reverse-engineer
   `product/PRODUCT.md` + `PERSONAS.md` from what the project clearly does.
6. **Live state.** Point `PROJECT_STATE.md`, `CURRENT_TASK.md` and `loops/loop-state.md` at the next
   real feature. `rules/scope-guard.md` lists the current phase's in/off-limits. Name the failover
   CLIs in `RUNTIME-CONTINUITY.md`, or say there are none.
7. **The top of `.harness/AGENTS.md`**: draft the project and stack lines, then show them to the user
   and ask. Every session reads them, so a wrong line there costs more than anywhere else.

Adopted features didn't pass the maker-checker loop. `ADOPTION.md` states how far to trust them and
that changing one puts it through the whole loop; keep that text.

## Self-check (prove the scaffold end-to-end)

The scaffold passed if it printed `refused 0` and `malformed 0`, and created + appended + skipped is
**68** (46 under `.harness/`, 6 root entry points, 16 under `.claude/`), or **52** with
`--no-claude`. Then, from the repo root:

```sh
grep -rl '<<FILL:' .harness | wc -l       # greenfield: 16 · adopt: 0
wc -l < .harness/AGENTS.md                # 60 or less
git config core.hooksPath                 # .harness/githooks, or your own hooks call them
sh .harness/scripts/verify.sh             # ok or skip on every row · adopt: ok on Test · do what a note says
command -v jq                             # Claude layer only
```

By hand instead of by script? Also check that every `FILE:` path exists, that no generated file has
a line that is exactly `<<<BEGIN` or `END>>>`, that `graph/graph.json` parses, and that every root
entry file names `.harness/AGENTS.md`.

Report the output. Then delete this file unless it is a tracked deliverable of the repo.

## What you fill in, in order

Everything else is machinery and stays as it is. In Adopt mode the *Adopt procedure* fills the same
files now, from the code; reuse the repo's own install/test/build and add only the missing wrappers
(`check-architecture`, an e2e runner).

1. `product/PRODUCT.md` + `product/PERSONAS.md`, then the project and stack lines at the top of
   `AGENTS.md`: the why. Write those lines yourself; every session reads them.
2. `SESSION-CHECKLIST.md` → Commands. `verify.sh`, the git gates and the Claude hooks all read this
   table. Put style rules in the linter behind the `Lint` row, not in a document.
3. `ROADMAP.md`: phases and features (permanent F-ids) with `deps:` and the parallel plan. Then one
   `phases/PHASE-XX-*.md` per phase with acceptance criteria.
4. `rules/scope-guard.md`: in scope and off-limits, from the ROADMAP phases.
5. `PROJECT_STATE.md`, `CURRENT_TASK.md`, `loops/loop-state.md`: point at F001. Also the failover
   CLIs in `RUNTIME-CONTINUITY.md`, if you use two runtimes.
6. Build `scripts/init.sh` as part of F001 (`scripts/SCRIPTS.md`), and an e2e runner + CI with the
   first user-facing feature. CI runs the same `verify.sh`.
7. **Architecture, only once you know the requirement.** Start from the closest shape in
   `architecture/ARCHETYPES.md`; fill `ARCHITECTURE.md` + `MODULES.md`, and `DATA_MODEL.md` /
   `API_SURFACE.md` only if that shape has them. Then write the import rules in
   `rules/layer-boundaries.md`. Until you do, `check-architecture` is a no-op and the loop still
   runs.
8. **Parallel mode (optional)**, once ROADMAP deps are accurate and you have independent features
   ready: set `MAX_LANES > 1` in `LANES.md` and follow `loops/parallel-loop.md`.

## Tree this produces

```
# Repo root: pointers to .harness/AGENTS.md
AGENTS.md  CLAUDE.md  GEMINI.md
.github/copilot-instructions.md  .cursor/rules/harness.mdc  .windsurf/rules/harness.md

.harness/                     # FILL = you fill it (or Adopt mode does, from the code)
├── README.md                 # what the harness is, how to change it
├── AGENTS.md                 # the contract, 60 lines at most (FILL: project + stack)
├── SESSION-CHECKLIST.md      # session start, Commands table (FILL), session-completion protocol
├── ADOPTION.md               # existing-repo discovery: stack, archetype, baseline
├── RUNTIME-CONTINUITY.md     # failover between runtimes on limits (FILL: the CLIs)
├── RUNTIME-SWITCHES.md       # runtime switch ledger
├── PROJECT_STATE.md          # MASTER: where we are (FILL)
├── ROADMAP.md                # features × phases (FILL)
├── CURRENT_TASK.md           # the one active feature + exact next step (FILL)
├── CHANGELOG.md              # completed work, with evidence
├── DECISIONS.md              # decision log
├── BLOCKERS.md               # known blockers
├── LANES.md                  # parallel mode: claim ledger + integration queue
├── REPOS.md                  # root over several git repos: the list + how a feature spans them
├── phases/PHASE-01-FOUNDATION.md   # acceptance criteria per feature (FILL)
├── loops/
│   ├── goal.md               # single-goal iterate-to-done loop
│   ├── maker-checker-loop.md # build/verify cycle, no human
│   ├── pr-review-loop.md     # gate the next feature on a clean PR
│   ├── parallel-loop.md      # spawn/claim/run concurrent lanes
│   ├── integration-loop.md   # merge queue: lanes -> main one at a time
│   ├── timer-loop.md         # scheduled health heartbeat
│   ├── failure-modes.md      # how the loop handles abnormal states
│   └── loop-state.md         # live loop state, per lane (FILL)
├── graph/
│   ├── workflow-graph.md     # the loop drawn: nodes/edges/routing
│   └── graph.json            # machine-readable twin
├── verification/
│   ├── roles.md              # planner / maker / checker separation
│   ├── evaluator-rubric.md   # the 6-criterion score gate
│   ├── acceptance-evidence.md# definition of done + what counts as evidence
│   ├── edge-cases.md         # the standard edge-case battery
│   └── sprint-contract.md    # per-feature contract (blank template)
├── rules/
│   ├── conventions.md        # ids/git/tests/readability; style lives in the linter
│   ├── scope-guard.md        # phase leash (FILL)
│   └── layer-boundaries.md   # import rules (FILL)
├── scripts/
│   ├── verify.sh             # the one check command: quiet when green, errors when red
│   └── SCRIPTS.md            # contracts for init/check-architecture/e2e/logger/…
├── githooks/
│   ├── pre-commit            # commit only on a green full suite
│   └── pre-push              # no force push / history rewrite
├── state/
│   └── clean-state-checklist.md
├── product/
│   ├── PRODUCT.md            # (FILL)
│   └── PERSONAS.md           # (FILL)
└── architecture/
    ├── ARCHETYPES.md         # 4 project shapes to fill from
    ├── ARCHITECTURE.md       # (FILL, once the requirement is known)
    ├── DATA_MODEL.md         # (FILL, optional by archetype)
    ├── API_SURFACE.md        # (FILL, optional by archetype)
    ├── MODULES.md            # (FILL)
    └── decisions/ADR-template.md

.claude/                      # OPTIONAL — Claude Code layer
├── settings.json             # deny/ask/allow floor + hook wiring
├── README.md                 # what each piece enforces
├── hooks/                    # session-start.sh · stop.sh · pre-tool.sh
├── rules/                    # context.md (always) · harness-files.md · tests.md (by path)
├── skills/                   # harness-start · -feature · -verify · -record · -lane
└── agents/                   # evaluator · simplicity-reviewer · integrator
```

Statuses used everywhere: `NOT STARTED` · `IN PROGRESS` · `BLOCKED` · `IN REVIEW` · `COMPLETE` ·
`DEPRECATED`. Feature ids are `F001`, `F002`, … Branches are `feat/<FID>`, or `docs/<slug>` /
`chore/<slug>` for work without a feature id. The harness's own files change on `chore/harness-<slug>` only.

═══════════════════════════════════════════════════════════════════════════════════════
                                    MACHINERY
═══════════════════════════════════════════════════════════════════════════════════════

FILE: .harness/README.md
<<<BEGIN
# Project Harness

This is the **harness** for building this project. A harness gives the model a closed-loop
working system so it builds the right thing, verifies its own work, and — through the
persistent tracking system below — survives across sessions without relying on
conversation history.

**The `.harness/` folder is a persistent tracking system + rules + specs — not application
code.** In a greenfield repo it is all there is at first; in an **adopted** repo it sits
alongside the existing codebase and describes it (see `ADOPTION.md`). Either way, a coding
agent reads it, then writes/extends the app one verified feature at a time.

## Start here
**`AGENTS.md`** is the one vendor-neutral contract; every tool's root entry file points to it. It
holds only what applies to every session and says when to read the rest.

## Layout
```
.harness/
├── PROJECT_STATE.md   # MASTER: where we are (read first)
├── ROADMAP.md         # all phases/features + status (source of truth for scope)
├── CURRENT_TASK.md    # the one feature in progress + next step
├── CHANGELOG.md       # completed-implementation history (evidence)
├── DECISIONS.md       # decision log (indexes the ADRs)
├── BLOCKERS.md        # known blockers
├── AGENTS.md          # CANONICAL operating contract (the rules) — vendor-neutral
├── SESSION-CHECKLIST.md  # session start, the Commands table, session-completion protocol
├── REPOS.md           # child repos, if this is a root over several git repos
├── ADOPTION.md        # existing-repo discovery (stack, archetype, baseline, adopted vs verified)
├── RUNTIME-CONTINUITY.md # runtime failover on session limits
├── RUNTIME-SWITCHES.md   # runtime switch ledger
├── phases/            # PHASE-01..N — feature defs + acceptance criteria
├── product/           # PRODUCT.md, PERSONAS.md (the vision)
├── architecture/      # ARCHITECTURE, DATA_MODEL, API_SURFACE, MODULES + decisions/ (ADRs)
├── rules/             # layer-boundaries, scope-guard, conventions
├── verification/      # roles, evaluator-rubric, sprint-contract, acceptance-evidence, edge-cases
├── loops/             # goal, timer, maker-checker, pr-review + loop-state
├── graph/             # workflow-graph (+ json) — the loop, drawn
├── githooks/          # pre-commit (green suite), pre-push (no force push)
├── state/             # clean-state-checklist
└── scripts/           # verify.sh (the one check command) + SCRIPTS.md (contracts for the rest)
# repo root: AGENTS.md / CLAUDE.md / GEMINI.md / .github/copilot-instructions.md /
#            .cursor/rules/harness.mdc / .windsurf/rules/harness.md — pointers to AGENTS.md above
# optional:  .claude/ — Claude Code hooks/permissions/skills/agents that enforce these rules
```

## The tracking system (why it exists)
The project must not depend on chat history to know what's done. `PROJECT_STATE.md`
answers "where am I?", `ROADMAP.md` answers "where am I going?", `CURRENT_TASK.md`
answers "what do I do now?". After implementing and verifying, the agent updates the
tracking files and picks the next task. A brand-new session — in any tool — can enter the repo
and continue with no prior context.

## Changing the harness
Add something after a real failure, not in case of one. When the agent gets the same thing wrong
twice, fix it at the first level that works:
1. **A check that decides it**: a type, a linter rule, a test, `check-architecture`, a hook. The
   agent can't forget it, and it costs no context while it's green.
2. **A file read when needed**: a doc here, or a skill, plus one row in `AGENTS.md` → Read when.
3. **A line in `AGENTS.md`**, only if it applies to every session.

- **Budget: `AGENTS.md` stays within 60 lines.** Every session pays for it, and each added
  instruction makes a model follow all the others a little less well. To add a line, cut one.
- **Write it by hand.** Don't let a tool generate it, and don't put in what an agent finds by
  looking: directory listings, codebase overviews, style rules.
- **Point, don't copy.** One home per fact; `file:line` over a pasted snippet. Copies go stale.
- **Fewer tools.** A CLI the model already knows (`gh`, `docker`, `psql`) beats an MCP server, whose
  tool definitions sit in every context. Turn off servers this repo doesn't use. Read a third-party
  skill or server before you install it: it can run code, and its text is instructions.
- **Subagents keep context apart** (searching, long output, judging); they don't play personas
  (`verification/roles.md`).
- **Take things out.** Delete what no longer prevents a failure.
- A tool-specific layer (`.claude/`, …) enforces these rules and never adds new ones; root pointer
  files never copy them.

## The idea in one line
One vendor-neutral contract (`AGENTS.md`) reachable from every tool's entry file, an
agent-readable workspace (this tree), multi-session continuity (the tracking files), runtime
feedback + scope control (`rules/` + `scripts/`), self-verification + role separation
(`verification/`), automated loops (`loops/`), and the workflow drawn as a graph (`graph/`).
END>>>

FILE: .harness/AGENTS.md
<<<BEGIN
# AGENTS.md — Operating Contract (canonical, vendor-neutral)

<<FILL: what this project is, who it is for and why it exists, in two or three sentences.>>
**Stack**: <<FILL: the locked languages, frameworks, datastore and package manager.>>

The one contract for every agent and every task in this repo; root tool files only point here. If
a request conflicts with it, follow it and say so. Paths are relative to `.harness/`. What applies
only sometimes lives in the file named beside it: read that file when you get there, not before.

## Every session
1. **Start**: read `PROJECT_STATE.md`, `CURRENT_TASK.md` and the active feature's section of its
   `phases/` file, then follow `SESSION-CHECKLIST.md` → On session start.
2. **Work**: sprint contract → build → verify → Checker → record → PR → merge
   (`graph/workflow-graph.md`).
3. **Verify**, from the repo root: `sh .harness/scripts/verify.sh Lint Typecheck` and the tests you
   touched while you work; `sh .harness/scripts/verify.sh` (every check) before you call it done.
4. **Stop**: `SESSION-CHECKLIST.md` → Session-completion protocol.

## The ten rules
1. **Tracking before memory.** These files are the project's state, not the conversation. The code is
   the truth for what exists: where a tracking file disagrees, fix the file.
2. **One feature at a time.** Only the one in `CURRENT_TASK.md`, until it is merged.
3. **No victory without evidence.** `COMPLETE` means every item in
   `verification/acceptance-evidence.md` → Definition of done, with the proof in `CHANGELOG.md`.
4. **Respect layer boundaries** (`rules/layer-boundaries.md`). A violation blocks done.
5. **Stay in scope.** Build only the active phase (`rules/scope-guard.md`); park the rest in
   `BLOCKERS.md`.
6. **Rule of three.** Use an extension point that exists (`architecture/MODULES.md`). Otherwise
   write the direct version; abstract on the third real occurrence, recorded in `DECISIONS.md`.
7. **Separate maker from checker.** A fresh context scores the work against
   `verification/evaluator-rubric.md`. You may not approve your own work by assertion.
8. **Persist state before you stop.** A cold session must be able to continue from these files.
9. **Small, reversible steps.** The thinnest demonstrable slice, on `feat/<FID>` (harness files: on
   `chore/harness-<slug>`). No drive-by refactors.
10. **Make failures visible.** If you can't see why it failed, add a log before you add a fix.

Statuses, only these: `NOT STARTED` · `IN PROGRESS` · `BLOCKED` · `IN REVIEW` · `COMPLETE` ·
`DEPRECATED`.

## Read when
| When | Read |
|---|---|
| `PROJECT_STATE.md` says `MAX_LANES` > 1 | `loops/parallel-loop.md`, before anything else |
| dirty tree, red check, flaky test, conflict, same mistake twice | `loops/failure-modes.md` |
| picking the next feature | `ROADMAP.md` |
| planning a feature | `verification/sprint-contract.md`, `architecture/ARCHITECTURE.md` |
| changing a dependency, the architecture or a past choice | `DECISIONS.md` |
| writing code, tests or a commit | `rules/conventions.md` |
| the Checker passed the feature | `loops/pr-review-loop.md`, then `loops/integration-loop.md` |
| `REPOS.md` lists repos, or you work in one of them | `REPOS.md`; inside a child repo, its own contract decides |
| changing a feature marked "adopted" | `ADOPTION.md` |
| close to a usage or session limit | `RUNTIME-CONTINUITY.md` |
| changing these rules | `README.md` → Changing the harness |

## Hard stops (ask a human)
- The change would delete user data or break a public API contract.
- Scope or acceptance is ambiguous and these files don't resolve it.
- A loop hit its limit (`MAX_ROUNDS`, `MAX_PR_ROUNDS`, `MAX_INTEGRATE_ROUNDS`).
END>>>

FILE: .harness/SESSION-CHECKLIST.md
<<<BEGIN
# SESSION-CHECKLIST — start, commands, stop

The steps behind `AGENTS.md` → Every session, and the one table of project commands.

## On session start
You have read the three files `AGENTS.md` names, and nothing else yet.
1. Get a green baseline: `init` (`scripts/SCRIPTS.md`), or `sh .harness/scripts/verify.sh` until
   `init` exists. Skip it if the tree is clean and no code changed since the commit in
   `PROJECT_STATE.md` → Last verified.
2. Read the code the task touches. Correct any tracking file that disagrees with it, and note that
   in `CHANGELOG.md`.
3. Dirty tree, red baseline or more than one active feature: follow `loops/failure-modes.md`
   before any feature work.

## Commands
<<FILL: replace with your toolchain. `verify.sh`, the git hooks and the loops read this table, so a
command lives here and nowhere else. A command that starts with `n/a` or a <placeholder> skips the
row, whatever follows; otherwise the first backticked text runs. Write a pipe as `\|`. Keep Lint and
Typecheck to seconds: they run while you work.>>

| Action | Command |
|---|---|
| Install | `<install>` |
| Dev server | `<dev>` |
| Build | `<build>` |
| Typecheck | `<typecheck>` |
| Lint | `<lint>` (formatter included; check only: what passes has to be what gets committed) |
| Fix lint | `<lint --fix>` (never run for you: run it before you verify) |
| Test (one file) | `<test> <path>` |
| Test (full suite) | `<test>` |
| Check boundaries | `<check-architecture>` (`scripts/check-architecture.sh`) |
| E2E | `<e2e>` (real stack; also runs in CI) |
| Verify baseline | `./scripts/init.sh` (install + build + `verify.sh`) |
| Progress % | see `scripts/SCRIPTS.md` → progress-counter |
| Parallel mode | `lane claim\|list\|release\|remove`, `integrate` (`scripts/SCRIPTS.md`) |

## Session-completion protocol (before you stop)
1. `sh .harness/scripts/verify.sh` is green, or `PROJECT_STATE.md` names the red row.
2. Phase file and `ROADMAP.md`: status, checkbox, counts.
3. `CHANGELOG.md`: an entry with evidence for anything that reached `COMPLETE`.
4. `CURRENT_TASK.md`: the exact next step (file, function, the check that proves it).
5. `PROJECT_STATE.md`: rewritten for a cold reader, with branch and commit, or
   `Working tree: DIRTY`.
6. `BLOCKERS.md` and `DECISIONS.md`, if anything changed.
7. The Checker passed the feature: `loops/pr-review-loop.md`, then `loops/integration-loop.md`.
   Take the next feature only after the merge.
8. `state/clean-state-checklist.md`.
END>>>

═══════════════════════════════════════════════════════════════════════════════════════
         LLM-AGNOSTIC ENTRY POINTS (repo root — thin pointers to .harness/AGENTS.md)
═══════════════════════════════════════════════════════════════════════════════════════

These files sit at the **repo root** (not inside `.harness/`). Each is a thin pointer so
that whichever agent opens the repo loads its own convention file and is routed to the one
canonical contract, `.harness/AGENTS.md`. The bodies are intentionally near-identical — they
are redirects, not copies of the rules.

FILE: AGENTS.md
<<<BEGIN
# AGENTS.md

This repo's operating contract is [`.harness/AGENTS.md`](.harness/AGENTS.md). Read it before you do
anything: it applies to every task and overrides your defaults.

Pointer only. Change the contract there, never here.
END>>>

FILE: CLAUDE.md
<<<BEGIN
# CLAUDE.md

The operating contract below applies to every task and overrides your defaults. Pointer only: change
it in `.harness/AGENTS.md`, never here.

@.harness/AGENTS.md
END>>>

FILE: GEMINI.md
<<<BEGIN
# GEMINI.md

This repo's operating contract is [`.harness/AGENTS.md`](.harness/AGENTS.md). Read it before you do
anything: it applies to every task and overrides your defaults.

Pointer only. Change the contract there, never here.
END>>>

FILE: .github/copilot-instructions.md
<<<BEGIN
# GitHub Copilot instructions

This repo's operating contract is `.harness/AGENTS.md`. Read it before you do anything: it applies to
every task and overrides your defaults.

Pointer only. Change the contract there, never here.
END>>>

FILE: .cursor/rules/harness.mdc
<<<BEGIN
---
description: Build harness operating contract — the canonical rules live in .harness/AGENTS.md
alwaysApply: true
---

# Build harness

This repo's operating contract is `.harness/AGENTS.md`. Read it before you do anything: it applies to
every task and overrides your defaults.

Pointer only. Change the contract there, never here.
END>>>

FILE: .windsurf/rules/harness.md
<<<BEGIN
---
trigger: always_on
---

# Build harness

This repo's operating contract is `.harness/AGENTS.md`. Read it before you do anything: it applies to
every task and overrides your defaults.

Pointer only. Change the contract there, never here.
END>>>

FILE: .harness/ADOPTION.md
<<<BEGIN
# ADOPTION — existing-repo discovery

Records how (and whether) this harness was attached to a pre-existing codebase.

**Adopted work is trusted only as far as the baseline suite proves.** A feature whose evidence says
"adopted (pre-harness)" was not built under the loop. The moment you change it, it goes through the
whole loop (sprint contract → Maker → verify → Checker) and earns real evidence.

## Mode
GREENFIELD — no pre-existing codebase was adopted; everything is built under the loop from F001.

> In **Adopt** mode (an existing repo), replace this file with the discovery below, filled from
> the real code, during the bootstrap's *Adopt procedure*.

## Discovery (fill in Adopt mode; replace the GREENFIELD line above)
- **Adopted on**: <date> — harness attached to an existing codebase.
- **Stack / toolchain**: <languages, frameworks, package manager, test/build runners> — also
  written to `SESSION-CHECKLIST.md` → Commands and the top of `AGENTS.md`.
- **Archetype**: <A full-stack / B DevOps-IaC / C Airflow / D docs-tooling-library> + why.
- **Baseline at adoption**: <the repo's own suite: exact command -> result>. A green baseline is
  the evidence for adopted `COMPLETE` features; red/missing is logged in `BLOCKERS.md` and
  standing it up is the first task.
- **What the tree doesn't show**: <misleading names, non-obvious entry points, why it is shaped this
  way> — as `file:line` pointers, not a directory listing.
- **Boundaries codified**: <the real import rules written into `rules/layer-boundaries.md`> plus
  any existing violations recorded as debt in `BLOCKERS.md` (don't silently bless them).
- **Reconstructed roadmap**: <which shipped capabilities became F0xx `COMPLETE`, and the next
  `NOT STARTED` increment(s)>.

## Gaps / risks found during adoption
<missing tests, undocumented areas, boundary violations, dead code — triage each into
`BLOCKERS.md` as debt or into `ROADMAP.md` as a future feature>
END>>>

FILE: .harness/loops/goal.md
<<<BEGIN
# Goal Loop

The first step from manual driving to automation: hand the agent a goal with a hard finish
line and let it iterate until done or a stop condition trips. Use this to complete a single
feature (or slice) without babysitting.

## Contract
```
GOAL:        <one feature or slice, e.g. "F001 passes">
DONE WHEN:   every acceptance item in the phase file for this feature is met
             AND evidence recorded AND Evaluator PASS (>=4.0, no 1s)
VERIFY WITH: sh .harness/scripts/verify.sh (typecheck, lint, FULL suite, check-architecture, e2e)
             + the feature's edge/error tests + its sprint-contract checks
STOP AFTER:  15 turns  OR  90 minutes  OR  3 consecutive Evaluator REVISEs on the same defect
CONSTRAINTS: obey scope-guard.md; one feature only (this lane's claimed feature); no new deps
             without contract justification; never mark passed without evidence; never edit
             .harness rules to make a check pass; stay inside this lane's owned modules (LANES.md);
             on any abnormal state (dirty tree, red init, regression, flaky test) follow failure-modes.md
ON STOP:     update ROADMAP.md + CHANGELOG.md + PROJECT_STATE.md, commit, report why it stopped
```

## How it runs each turn
1. Start as `AGENTS.md` → Every session says, then read the sprint contract.
2. Advance the feature by the smallest demonstrable step.
3. Run the fast checks and the tests you touched; run VERIFY once the step is ready to score. Its
   lines are the evidence.
4. Have a fresh context score it (`verification/roles.md` → Who runs each role).
5. PASS -> record evidence, mark passed, exit loop. REVISE -> log defect, continue.
6. Check stop conditions. If tripped, do ON STOP and halt for human review.

## Notes
- The goal must be *verifiable*, not aspirational. "Make it nice" is not a goal;
  "F009 acceptance met" is.
- The loop does not get to redefine DONE. That is fixed by the feature's acceptance +
  sprint contract.
- If it stops on turns/time rather than success, that is useful data, not failure — it
  means the feature was mis-sized or blocked. Note which in PROJECT_STATE.md.

## Native (Claude Code)
`/goal <FID> done: every acceptance item has evidence in CHANGELOG.md and the evaluator
subagent printed "Verdict: PASS" — or stop after 15 turns`. The goal judge sees only the
transcript, so the condition names output the transcript will show. The loop above is the
fallback for any other tool.
END>>>

FILE: .harness/loops/maker-checker-loop.md
<<<BEGIN
# Maker-Checker Loop

A self-contained build/verify cycle that needs no human in the round. The Maker implements;
the Checker (a separate invocation, so it cannot see the Maker's rationalizations) verifies
against acceptance + rubric; feedback loops back until N consecutive passes or max rounds.
This is `roles.md` turned into an automated cycle, and it is the loop `graph/workflow-graph.md`
draws.

## Components

### Maker prompt (skeleton)
```
You are the Maker. Implement ONLY this lane's claimed feature (your row in .harness/LANES.md;
the single active one in .harness/ROADMAP.md when MAX_LANES=1). Stay inside the modules your
lane owns — do not edit another lane's files.
Read: AGENTS.md, the feature's sprint-contract.md, architecture docs, layer-boundaries.md,
scope-guard.md. Build the thinnest step that advances the feature. Produce the evidence
each acceptance item needs. Obey boundaries and scope. While iterating, run
`sh .harness/scripts/verify.sh Lint Typecheck` and only the tests you touched; run all of verify.sh
once, before you hand over. Do NOT grade your own work. Do NOT mark the feature passed. Output:
what you changed, the exact commands to reproduce evidence, any contract deviation.
```

### Checker prompt (skeleton)
```
You are the Checker. You did not write this code. Do not trust the Maker's summary.
Run `sh .harness/scripts/verify.sh` yourself: the FULL suite (not a subset), check-architecture and
e2e. A `skip` on a row this feature needs is a defect. Score against
.harness/verification/evaluator-rubric.md.
Check acceptance completeness, correctness (probe the applicable .harness/verification/edge-cases.md
categories the Maker skipped; confirm error paths and no regression in COMPLETE features),
boundary+scope compliance, modularity, evidence quality, simplicity. Look for the skipped item, the empty
assertion, the boundary leak, the flaky/mocked-away e2e. Output: the scored block + verdict
PASS|REVISE. On REVISE, list specific defects tied to acceptance items / rubric lines with the
failing evidence as `file:line`. Return only that: no logs, no narrative. Do not fix code.
```

### State file
`loop-state.md` — tracks round number, what the Maker changed, the Checker verdict +
defects, and the consecutive-pass counter.

## Cycle
```
round r:
  Maker implements  ->  writes evidence + change summary  ->  updates loop-state
  Checker re-runs checks  ->  scores  ->  verdict
    PASS   -> consecutivePasses++ ; if >= REQUIRED_PASSES -> mark feature passed, exit
    REVISE -> consecutivePasses=0 ; record defects ; Maker addresses them next round
  if r >= MAX_ROUNDS -> stop, escalate to human with the standing defects
```

## Parameters (defaults; tune per feature in loop-state.md)
- `REQUIRED_PASSES = 2` consecutive Checker PASSes (guards against a fluke green).
- `MAX_ROUNDS = 6`.
- Escalate immediately (do not spend rounds) on: a boundary violation the Maker keeps
  reintroducing, or a request that needs a human decision (a hard-stop in AGENTS.md).

## Why a separate Checker invocation
If the same context grades itself, it inherits the Maker's blind spots and its motivation
to be done. A cold Checker re-running the commands is the whole point. It also keeps the Maker's
context small: everything the Checker reads and runs stays with the Checker, and only the scored
block comes back. Never run it inside the Maker's session (`verification/roles.md` → Who runs
each role).
END>>>

FILE: .harness/loops/pr-review-loop.md
<<<BEGIN
# PR Review Loop

Runs after maker-checker passes and `record` writes evidence. Local checks + a self-scored
rubric are not the same as a diff a reviewer actually looked at. This loop closes that gap:
it gates moving to the next feature on a clean PR, not just a clean local run.

## Cycle
```
after record (feature passed maker-checker):
  push branch to origin
  open a PR if none exists for this branch (reuse if one does — never open a second)
  review the PR (an independent code-review pass over the diff, not self-grading)
  simplicity pass (a second, fresh-context pass — see Review)
    CLEAN (both) -> enqueue this lane in LANES.md integration queue (loops/integration-loop.md)
    ISSUES -> fix (Maker) -> commit -> push (same branch/PR) -> review again
  if issues persist for MAX_PR_ROUNDS -> escalate to human with standing findings
```
A clean PR does **not** merge here — it hands off to the integration queue, which merges lanes
to `main` one at a time and re-runs the full suite on the integrated main (the cross-feature
regression gate). With `MAX_LANES=1` the queue has one entry and this is immediate.

## Components

`<branch>` is `feat/<FID>` for a ROADMAP feature, or `docs/<slug>`/`chore/<slug>` for
work without a feature id (`rules/conventions.md`'s branch-naming exception). `<name>` is
the FID, or else the branch's slug.

### Push
`git push -u origin <branch>` (plain `git push` once upstream is set). Never force-push a
shared branch.

### Open / reuse PR
`gh pr create --base main --head <branch> --title "<type>(<scope>): <desc>"` — title
follows the commit convention (`rules/conventions.md`). Body is the write-up at
`.harness/reviews/<name>-PR.md` — write that file first, pass it as `--body-file`. Check
`gh pr list --head <branch>` before creating; if one is open, push updates to it instead.

### Review
Run a Checker-style code-review pass against the branch/PR diff, in a fresh context: a dedicated
review command, a cold second agent, or a new session. Same principle as the Checker in `maker-checker-loop.md`: it must not just trust
the Maker's summary of its own diff. Record findings in `.harness/reviews/<name>-review.md`.

### Simplicity pass
A separate pass in a fresh context (not a bullet inside the review above) with one question:
**what could be deleted or inlined and still pass acceptance?** It checks the diff against
rubric criterion 6 and the sprint contract §6 budget. Findings go to
`.harness/reviews/<name>-simplicity.md`; each is fixed or rebutted in one line.

### Fix
Findings get addressed as the Maker, committed, and pushed to the same branch — never a new
PR, never a force-push. Then review again.

## Parameters
- `MAX_PR_ROUNDS = 4` (a round here is push+review+fix, not a full maker-checker cycle —
  keep it separate from `MAX_ROUNDS` in `maker-checker-loop.md`).

## Gate
A lane's next feature does not start until this feature's PR is clean **and CI is green** (the
full suite + e2e in CI, which is authoritative — see `loops/failure-modes.md` "local green, CI
red") **and the lane has been enqueued for integration**. This is `AGENTS.md` rule 2 ("one
feature at a time") extended past the local check to the PR — a feature that passed
maker-checker but has an open PR with unresolved findings, red CI, or an unmerged integration
is not done. Other lanes keep running their own features in parallel meanwhile.

## Conflicts with the default branch
If the branch falls behind and conflicts, merge the default branch in (a pushed branch is never
rebased), re-run the full suite + e2e locally, then push — pre-push blocks force pushes
(`failure-modes.md`).

## Why after record, not before
Maker-checker already proves correctness + evidence locally. Doing the PR after `record`
means every PR opened describes a feature already proven, not a WIP diff — the PR review is
one more independent pass (real CI checks, a fresh look at the diff), not a substitute for
the local one.

## Native (Claude Code)
Review = `/code-review` (standard) or `/code-review ultra` (deep, cloud). Simplicity pass =
the `simplicity-reviewer` subagent (`.claude/agents/`). Both read the rubric from
`.harness/verification/evaluator-rubric.md`; pass its path in the prompt.
END>>>

FILE: .harness/loops/parallel-loop.md
<<<BEGIN
# Parallel Loop — concurrent build lanes (opt-in)

The single-feature loop (`maker-checker-loop.md`, `graph/workflow-graph.md`) is the default.
This file is how you run several of those loops at once **without dropping or double-claiming a
feature, and without lanes breaking each other**. It is off until you set `MAX_LANES > 1` in
`LANES.md` (and update the parallel-mode line in `PROJECT_STATE.md`, which every session reads
first); at `MAX_LANES=1` you can ignore this file.

## What a lane is
A **lane** = one git worktree + a `lane/<FID>` branch + exactly one claimed feature + its own
`CURRENT_TASK.md` / `loop-state.md` / sprint contract on that branch. Lanes run the whole
per-feature loop independently and concurrently (one runtime/agent each is typical). The only
serialized step is integration (`integration-loop.md`). Keep one branch name per feature: here
`lane/<FID>` takes the place of `feat/<FID>`.

## What changes in a lane (on top of `AGENTS.md`)
- **Start**: read `LANES.md` too, and work out which lane you are from your worktree and branch.
- **Rule 2 is per lane**: one `IN PROGRESS` feature, claimed before you build. Never touch a feature
  or a module another lane owns.
- **State**: `LANES.md` and the statuses in `ROADMAP.md` belong to `main`; change them there, in
  short claim / release / enqueue commits. `CURRENT_TASK.md`, `loop-state.md`, the sprint contract
  and `evidence/` live on the lane branch.
- **Stop**: update your `LANES.md` row (round, status, queue position). Release the claim only after
  the merge, then `git worktree remove`. A lane that stops unmerged keeps its claim, so nobody takes
  half-done work, until it is declared orphaned (`failure-modes.md`).

## The two invariants (this is the whole point)
1. **No missing / double-claimed feature.** A feature goes `IN PROGRESS` only via a **claim**,
   and a claim is a commit to `LANES.md` on `main`. Git is the mutex.
2. **No lane breaks another.** Lanes own disjoint modules and never merge ad hoc; the Integrator
   serializes merges and re-runs the full suite on the integrated `main`.

## Coordinator (what picks work for lanes)
```
loop:
  ready = lane ready            # deps merged to main + phase unlocked + unclaimed + module-disjoint
  if free lane slot (active lanes < MAX_LANES) and ready non-empty:
      pick a ready feature (respect phase order; prefer unblockers of the most dependents)
      claim it (below); on success spawn a lane, on race retry with the next ready feature
  else if no ready feature: wait for a lane to merge (which grows the ready set), then recompute
  stop when every feature is COMPLETE and merged
```
The coordinator can be a human assigning lanes, a script, or the lead agent. It owns no code; it
only claims and spawns.

## Claim protocol (the git-mutex)
```
claim <FID>:
  git fetch; git switch main; git pull --rebase
  re-read LANES.md: is <FID> still in the ready set and unclaimed?  no -> abort, pick another
  append the claim line to LANES.md (FID | lane/FID | owner | owned-modules | claimed-at)
  set ROADMAP <FID> -> IN PROGRESS
  commit ("chore(lanes): claim <FID>") and push
    push rejected (someone claimed first) -> pull --rebase, re-check; <FID> taken -> pick another
    push accepted -> the claim is yours
  git worktree add ../wt-<FID> -b lane/<FID> main
```
Two lanes racing for the same feature cannot both win: one push lands, the other is rejected and
backs off. No lock server, no out-of-band coordination — just `main`.

## Running a lane
Each lane runs `graph/workflow-graph.md` on its worktree: read-state -> plan (sprint contract,
incl. §0 owned modules) -> implement -> verify -> evaluate -> record -> push -> PR review. Stay
inside the lane's owned modules. On a clean, CI-green PR the lane **enqueues** for integration
(`integration-loop.md`) instead of merging, then — once merged — releases its claim and either
claims the next ready feature or ends (worktree removed).

## The ready set (what a lane may claim)
A feature is ready when all four hold:
1. **Phase unlocked**: it is in the active phase. Lanes run in parallel within a phase, never
   across phases.
2. **Deps merged**: every `deps:` feature in `ROADMAP.md` is `COMPLETE` **and merged to `main`**. A
   dep that only passed on a branch is not ready.
3. **Unclaimed**: no lane owns it in `LANES.md`.
4. **Module-disjoint**: its owned modules (sprint contract §0) overlap no active lane's. A feature
   that must touch the shared core takes the core lock and runs alone.

## Choosing what parallelizes
- **Parallel**: features with no dependency between them and disjoint modules (the ready set).
- **Sequential**: a dependency chain — `F003 deps: F001` waits until F001 is *merged*, not just
  passed. Declared in `ROADMAP.md`; enforced by the ready set.
- **Serialize alone**: anything that must edit the shared/pure core. Give it the whole floor
  (claim it when no other lane overlaps) rather than racing edits into the core. A wide
  mechanical change (a rename, a migration across modules) is one `par: solo` feature, not
  many lanes.

## Parameters (in `LANES.md`)
- `MAX_LANES` — concurrent lanes (default 1 = off). Keep it <= the number of genuinely
  independent ready features; more lanes than independent work just creates integration churn.
- WIP = active lanes; never exceed `MAX_LANES`.

## Bound it
More lanes is not more throughput past the point where features stop being independent — every
extra lane adds integration/rebase cost and conflict risk. Start at 2–3, raise only if the ready
set is reliably that wide. Abnormal states (claim race, orphaned lane, cross-lane collision) are
handled in `loops/failure-modes.md` → "Parallel lanes".

## Native (Claude Code)
Claim first (above — the ledger stays yours), then open the lane with `claude -w lane-<FID>`:
worktree at `.claude/worktrees/lane-<FID>`, branch `worktree-lane-<FID>` — record that branch
in `LANES.md`. `claude agents` is the lane dashboard; `/rename <FID>` names a session, `/bg`
backgrounds it; hand-offs (lane -> Integrator) go as a cross-session message. A `par: solo`
wide mechanical change runs as `/batch <instruction>` inside its one lane.
END>>>

FILE: .harness/loops/integration-loop.md
<<<BEGIN
# Integration Loop — the merge queue (opt-in)

Parallel lanes each prove their own feature on their own branch. That is necessary but **not
sufficient**: two independently-green branches can still break each other once combined. This
loop is the cross-feature regression gate — it merges lanes to `main` **one at a time**, each
with a full re-run on the integrated result, so `main` is never red. Off at `MAX_LANES=1` (a
single clean lane just fast-forwards).

## Why serialize merges
If N lanes merged concurrently, each would test a `main` that none of the others had landed on
yet — exactly the blind spot that lets feature A break feature B. Serializing means every merge
is validated against the real, current `main` including all earlier-merged lanes. One merge is
ever in flight, so conflicts are pairwise and tractable.

## The queue
Lives in `LANES.md` → `## Integration queue`: an ordered list of lanes whose feature passed
maker-checker and has a clean, CI-green PR. FIFO by default; a lane may be prioritized if it
unblocks the most dependents. A lane enters on its clean PR (`pr-review-loop.md`) and leaves
when merged green or bounced back to fix.

## Cycle (the Integrator role, `verification/roles.md`)
```
while queue non-empty:
  lane = head(queue)
  git switch main; git pull --rebase
  merge current main into lane/<FID> (a pushed lane is never rebased — pre-push blocks it)
    conflict -> hand back to the lane to resolve on its branch (it owns its code), re-queue; continue
  merge lane into a staging ref (or merge --no-ff into a temp integration branch)
  run the FULL `verify.sh` on the integrated result
    GREEN -> merge to main (no force-push); mark <FID> COMPLETE in ROADMAP + phase file;
             record evidence in CHANGELOG (incl. "integrated-main suite: green") and, in the same
             commit, the line `Proof: <FID> PASS`;
             lane release <FID>; lane remove; pop the queue
    RED   -> do NOT merge. integrateRound++. Hand the lane the failing output; it fixes on its
             branch (Maker), re-passes its own PR, and re-queues. The break is a real
             cross-feature defect, not a formality.
  if integrateRound > MAX_INTEGRATE_ROUNDS for this lane -> escalate (AGENTS.md hard stop)
```

## Parameters
- `MAX_INTEGRATE_ROUNDS = 3` — attempts to land one lane before escalating (separate from
  `MAX_ROUNDS` and `MAX_PR_ROUNDS`).

## Who does the fix
The **integrating lane owns the fix**, on its own branch, with current `main` merged in — not the
Integrator patching trunk, and never a merge that lands red "to be fixed later." The Integrator
coordinates and verifies; it does not write feature code (same separation as Checker vs Maker).

## Interaction with CI
CI on `main` is the authoritative re-run (`loops/failure-modes.md` "local green, CI red"). The
Integrator's local full-suite run gates the merge; CI on `main` confirms it. A post-merge red CI
reverts the offending merge (never force-push) and re-queues the lane.

## Definition of done, completed
A feature is `COMPLETE` only after it lands green here and its claim is released. Passing
maker-checker and a clean PR mean "ready to integrate," not "done"
(`verification/acceptance-evidence.md` → Definition of done). With `MAX_LANES=1` the queue holds one
lane and this is immediate, but the rule is the same: nothing is done until it is green on `main`.
END>>>

FILE: .harness/loops/timer-loop.md
<<<BEGIN
# Timer Loop (Monitoring Heartbeat)

A scheduled, recurring check that watches for problems and fixes the safe ones autonomously,
escalating the rest. Not for building features — for keeping the project healthy between
build sessions. Run every 10–30 minutes while active work is happening, or daily for slower
checks.

## What it checks
```
EVERY 30 min (during active development):
  - does init still run green from a clean state? It runs all of verify.sh: typecheck, lint, the
    FULL suite (regression gate), check-architecture, e2e
  - LANES invariants: each lane has <= 1 IN PROGRESS feature; no feature claimed by two lanes;
    every IN PROGRESS feature has a live lane (no orphan); active lanes own non-overlapping
    modules; the integration queue is advancing (no entry stuck past MAX_INTEGRATE_ROUNDS).
    With MAX_LANES=1 this reduces to "exactly one active feature."
  - does `main` (the integrated trunk) still pass the FULL suite + e2e smoke?

DAILY:
  - dependency audit (known vulns) — report only
  - dead-code / cleanup scan (scripts/SCRIPTS.md -> cleanup-scanner) — report only
  - is PROJECT_STATE.md stale (older than last commit)? flag it
```

## Resolution policy
- **Fix autonomously** (low risk): a formatting/lint failure, a stale handoff timestamp, a
  malformed json trailing comma, a flaky test with an obvious deterministic fix.
- **Report only** (never auto-fix): failing tests with unclear cause, boundary violations,
  dependency vulnerabilities, anything touching the data model or a public contract.
- **Escalate to human**: init won't go green, repeated failures, or a security finding.

## Loop shape
```
tick -> run checks -> classify findings
  -> auto-fixable? fix, verify the fix, log it
  -> report-only?  append to a findings note, do not touch code
  -> escalate?     stop, write a clear human-readable alert in PROJECT_STATE.md
continue at next interval unless disabled or an escalation fired
```

## Stop / control
- Runs indefinitely at its interval until disabled.
- Any escalation pauses the loop for human review.
- Every human intervention is recorded, so we can see whether the loop runs unattended.

## Scheduling note
Schedule this with a real recurring task (a scheduled task / cron), not an in-process timer,
so it survives session end. It reads the same `.harness` state; it is just a different
trigger.

## Native (Claude Code)
`/loop 30m <checks>` for the in-session heartbeat; `/schedule` for the daily checks (cloud,
fresh clone, 1h minimum interval). The cron/scheduled-task path above is the fallback for any
other tool.
END>>>

FILE: .harness/loops/failure-modes.md
<<<BEGIN
# Failure Modes — how the loop handles abnormal states

The happy loop lives in `maker-checker-loop.md` and `graph/workflow-graph.md`. This file is
what to do when the state is *not* nominal. Each entry is a defined response, not a judgment
call, so the loop behaves the same every run. When one of these fires, note it (CHANGELOG or
BLOCKERS) so a cold agent sees it happened.

## At session start (read-state)
- **Dirty working tree** (uncommitted changes from a prior/other runtime): do NOT build on it
  blind. `git status` + read the diff; reconcile against `PROJECT_STATE.md`. If it's a
  coherent in-progress step for the active feature, continue it; if it's unknown, stash it to
  a `wip/<date>` branch and note it in `BLOCKERS.md`. Never discard without recording.
- **`init` is red**: fixing it IS the first task — before any feature work. A red baseline
  invalidates every downstream check.
- **More `IN PROGRESS` features than lanes** (invariant violation): each lane owns at most one.
  With `MAX_LANES=1` there must be exactly one — keep the one matching `PROJECT_STATE.md`, set
  the others to their true status. With parallel on, reconcile `ROADMAP.md` against `LANES.md`:
  every `IN PROGRESS` feature must map to exactly one live lane. Note the fix in `CHANGELOG.md`.
- **Tracking vs code disagree**: the codebase is truth for what EXISTS; correct the tracking
  files and note the discrepancy (`AGENTS.md`).
- **Phase / dependency gate not met**: the active feature depends on an incomplete earlier
  one, or its phase isn't unlocked. Don't build ahead — mark it BLOCKED with the dependency,
  or correct the active feature to the real next one (`scope-guard.md`).

## During build (implement / verify)
- **Regression in a previously COMPLETE feature**: the FULL suite (not just this feature's
  tests) must stay green. A regression is a hard defect — fix it as part of this feature or
  revert the change; never mark passed with a red full suite. This is the **regression gate**.
- **Boundary violation**: `rollback` to the last clean commit, then re-implement within
  bounds (graph rollback edge). If the Maker reintroduces the same violation, escalate — do
  not spend rounds.
- **No clean commit to roll back to** (first feature, nothing green yet): reset the offending
  change by hand to the last compiling state; if none exists, the feature was started wrong —
  re-plan the thinnest slice.
- **Flaky test**: a re-run that goes green is not a pass. Confirm the non-determinism, find
  the root cause (timing, ordering, shared state, real clock/network/random), fix it
  deterministically, and record the fix. Quarantining without a fix is a REVISE.
- **Secret / `.env` / generated artifact staged**: stop, unstage, add to `.gitignore`; if it
  was ever committed, rotate the secret and scrub history. A committed secret is a
  clean-state red flag and a hard stop.

## At the gate (evaluate / record / PR)
- **Checker PASS you don't trust**: re-run cold in a clean checkout. Trust the reproduced
  command, not the memory that it worked.
- **Local green, CI red**: environment drift (native deps, DB, env vars, runtime version). CI
  is authoritative for full verification — reconcile to CI, don't override it. Reinstall /
  rebuild native deps for the platform (`RUNTIME-CONTINUITY.md`).
- **Branch conflicts with the default branch**: merge it into the feature branch (rebase only
  if never pushed), re-run the full suite + e2e, then push. Never force-push (pre-push blocks it).
- **PR findings persist past `MAX_PR_ROUNDS`**: escalate with the standing findings; do not
  keep looping or silently merge.

## Parallel lanes (only when `MAX_LANES > 1`)
- **Claim race (two lanes grabbed the same feature)**: the claim is a commit to `LANES.md` on
  `main`, so one lane's push wins and the other is rejected non-fast-forward. The loser does
  `git pull --rebase`, sees the feature now claimed, drops it, and claims another from the
  ready set. If both somehow recorded a claim, the earlier commit wins; the later lane aborts,
  resets its worktree, and re-claims. Never two owners.
- **Orphaned lane (a runtime died mid-feature)**: a lane in `LANES.md` with no commit on its
  branch for a long gap and no live runtime. Inspect its branch: if there is salvageable work,
  a new lane adopts the branch and continues; otherwise release the claim (feature back to the
  ready set) and remove the worktree. Record it. An abandoned claim must never pin a feature.
- **Cross-lane module collision**: a lane edited a file another active lane owns (ownership in
  `LANES.md` / the sprint contract). Stop — this is how lanes break each other. Revert the
  stray edit; if the feature genuinely needs that shared/core module, it is **not** parallel-
  safe: serialize it (claim the core lock / run it alone) rather than editing across lanes.
- **Integration regression (a lane greens its own PR but reds the integrated `main`)**: the
  merge exposed a cross-feature conflict the per-lane suite couldn't see. The **integrating
  lane owns the fix** on its branch (current main merged in), re-runs the full suite on the integrated
  result, and only then does the merge land. It does not go in red. See `integration-loop.md`.
- **Merge conflict at integrate**: the integrating lane merges current `main` in and resolves,
  re-running the full suite + e2e after. Lanes merge one at a time, so only one merge is ever
  in flight. Persisting past `MAX_INTEGRATE_ROUNDS` escalates (a hard stop in `AGENTS.md`).
- **Dependency not yet merged**: a ready-set feature's dep is `COMPLETE` on a branch but not on
  `main`. It is **not** ready — "done" means merged. Wait for the dep to clear the queue, or
  pick another ready feature. Building on an unmerged dep is building on sand.

## Anytime
- **The same mistake twice**: a prompt won't hold it. Change the harness so it can't happen a third
  time: `README.md` → Changing the harness.
- **BLOCKED**: record it in `BLOCKERS.md` (what would unblock it), set the feature status
  BLOCKED, then either pick up an unblocked/ready feature in the same phase or stop cleanly —
  never fake progress around a blocker.
- **Usage / session limit**: run the Session-completion protocol and fail over
  (`RUNTIME-CONTINUITY.md`). Never stop mid-edit with a dirty tree. In parallel mode a limit
  pauses that one lane; other lanes keep running.
- **Scope temptation**: park it in `BLOCKERS.md` / `ROADMAP.md`; stay on the active feature.
END>>>

FILE: .harness/loops/loop-state.md
<<<BEGIN
# Loop State

Live state for the maker-checker loop. Overwrite the "Current" block each round; append
finished features to History. A cold agent reads this to know which round it is on. The
active feature also lives in `../CURRENT_TASK.md`; keep them consistent.

**Per lane.** This file is the state of ONE lane's loop. With `MAX_LANES=1` there is one, in
the main tree. In parallel mode each worktree carries its own `loop-state.md` on its branch —
`LANES.md` on `main` is the cross-lane index; this is the lane's own detail. Set `Lane` below.

## Parameters (current feature)
- Lane: <<FILL: lane id/branch, e.g. lane/F001 — or "single" when MAX_LANES=1>>
- Feature: <<FILL: first feature id, e.g. F001 — <name>>>
- REQUIRED_PASSES: 2
- MAX_ROUNDS: 6

## Current
- Round: 0
- consecutivePasses: 0
- Last Maker change: none (harness scaffolded)
- Last Checker verdict: none
- Standing defects: none
- Next action: write the sprint contract for the first feature

## History
```
(feature id | rounds used | final verdict | date)
--- none yet ---
```

## Escalations
```
(date | feature | reason | resolution)
--- none yet ---
```
END>>>

FILE: .harness/graph/workflow-graph.md
<<<BEGIN
# Workflow Graph

The maker-checker loop, drawn. A graph is not a new invention here; it is what the loop
becomes once it has branches, rollbacks, and a human escape hatch. This is the authoritative
execution model: nodes are steps, edges are transitions, and routing rules decide the next
node from shared state. `graph.json` is the machine-readable twin.

## Diagram

```mermaid
flowchart TD
    START([session start]) --> READ[read-state]
    READ -->|nominal| PLAN[plan / sprint-contract]
    READ -->|dirty tree / red init / >1 active| REPAIR[reconcile: failure-modes]
    REPAIR --> PLAN
    PLAN --> IMPL[implement - Maker]
    IMPL --> VERIFY[verify: typecheck, lint, FULL test, check-architecture, e2e]
    VERIFY --> EVAL{evaluate - Checker}
    VERIFY -->|regression / e2e fail| IMPL
    EVAL -->|REVISE| IMPL
    EVAL -->|PASS, passes < required| IMPL
    EVAL -->|PASS, passes >= required| RECORD[record evidence + mark passed]
    RECORD --> PUSH[push branch]
    PUSH --> OPENPR[open / reuse PR]
    OPENPR --> PRREVIEW{review PR}
    PRREVIEW -->|issues| PRFIX[fix - Maker]
    PRFIX --> PUSH
    PRREVIEW -->|clean| ENQUEUE[enqueue lane for integration]
    ENQUEUE --> INTEGRATE{integration queue - Integrator}
    INTEGRATE -->|merge main in, full suite green| NEXT{more ready features?}
    INTEGRATE -->|integration regression / conflict| PRFIX
    NEXT -->|yes| PLAN
    NEXT -->|no| HANDOFF[update handoff + clean state]
    HANDOFF --> STOP([stop])

    VERIFY -->|boundary violation| ROLLBACK[revert to last clean commit]
    ROLLBACK --> IMPL
    EVAL -->|max rounds hit / hard-stop| HUMAN[[escalate to human]]
    PLAN -->|scope ambiguous| HUMAN
    PRREVIEW -->|issues, max PR rounds hit| HUMAN
    INTEGRATE -->|re-breaks past MAX_INTEGRATE_ROUNDS| HUMAN
    HUMAN --> STOP
```

This is one lane's loop (and the whole picture when `MAX_LANES=1`). In parallel mode `read-state`
also loads `LANES.md`, and the first step of a fresh lane is **claim** (below). A clean PR doesn't
merge directly — it enqueues, and the Integrator merges lanes to `main` one at a time.

## Parallel mode (`MAX_LANES > 1`)

```mermaid
flowchart TD
    COORD([coordinator]) --> READY[compute ready set: deps merged + phase unlocked + no module overlap]
    READY -->|ready feature + free lane slot| CLAIM[claim: commit to LANES.md on main]
    CLAIM -->|push accepted| WT[create worktree lane/FID]
    CLAIM -->|push rejected - race lost| READY
    WT --> LANE[[lane loop: plan..pr-review - diagram above]]
    LANE -->|clean PR| QUEUE[(integration queue in LANES.md)]
    READY -->|no ready feature| WAIT[wait for a lane to merge, then recompute]

    QUEUE --> INT[Integrator: take head]
    INT --> MERGEMAIN[merge current main into lane]
    MERGEMAIN --> RUN[full suite + e2e on integrated main]
    RUN -->|green| MERGE[merge to main, release claim, remove worktree]
    RUN -->|red| FIXINT[integrating lane fixes on its branch]
    FIXINT --> MERGEMAIN
    MERGE --> READY
    RUN -->|re-breaks past MAX_INTEGRATE_ROUNDS| HUMAN2[[escalate to human]]
```

The two gates that keep parallel safe map to two nodes: **claim** (the git-mutex that stops a
feature being dropped or double-owned) and the **Integrator** serializing merges with a full
re-run on the integrated `main` (the cross-feature regression gate). Lanes run the diagram
above concurrently; only integration is serialized. Details: `loops/parallel-loop.md`,
`loops/integration-loop.md`.

## Nodes
| Node | Responsibility | Input | Output | Type | Model / effort |
|---|---|---|---|---|---|
| read-state | Start as `AGENTS.md` → Every session says (+ `LANES.md` in parallel mode); check start invariants | `.harness/*` | lane + active feature + context | code (deterministic) | — |
| claim | Claim a ready feature by committing to `LANES.md` on `main`; create `lane/<FID>` worktree (parallel mode) | ready set, free slot | owned feature + worktree | code (deterministic, git-mutex) | — |
| repair | Reconcile an abnormal start state (`loops/failure-modes.md`) | dirty tree / red init / bad lane invariants | clean, one-active-per-lane baseline | agent | mid / medium |
| plan | Fix "done": write/confirm sprint contract (incl. lane ownership) | active feature, docs | signed sprint-contract | agent (Planner) | top / high |
| implement | Build the thinnest step with the fast checks and touched tests green, produce evidence | sprint contract | code + evidence | agent (Maker) | mid / medium |
| verify | Run `verify.sh`: typecheck, lint, FULL suite (regression gate), check-architecture, e2e; failures only | code | check results | code (deterministic) | — |
| evaluate | Score against rubric, re-run checks | code + evidence + results | score + verdict | agent (Checker) | top / high |
| record | Write evidence, set status passed | verdict PASS | updated ROADMAP + progress | code + agent | mid / low |
| push | Push branch to origin | committed evidence | branch on remote | code (deterministic) | — |
| open-pr | Open PR if none exists, else reuse | branch on remote | PR number/url | code (deterministic) | — |
| pr-review | Review the PR diff: code-review pass + separate fresh-context simplicity pass | PR | findings or clean | agent (Checker) | top / high |
| pr-fix | Address PR findings (and integration regressions) | findings | code + evidence | agent (Maker) | mid / medium |
| enqueue | Add the lane to the `LANES.md` integration queue on a clean PR | clean PR | lane queued | code (deterministic) | — |
| integrate | Merge queued lanes to `main` one at a time: merge main into the lane, full suite + e2e on integrated main, merge, release claim | queue | updated `main` | agent (Integrator) + code | mid / medium |
| rollback | Revert to last clean commit on hard violation | dirty tree | clean tree | code (deterministic) | — |
| handoff | Rewrite PROJECT_STATE, run clean-state checklist | slice complete | clean, documented repo | agent | mid / low |
| escalate | Stop and write a human-readable alert | blocker | alert in PROJECT_STATE | agent | mid / low |
| stop | End of the loop | — | — | code (deterministic) | — |

Model / effort is guidance with a default, not a rule: judgment nodes (plan, evaluate,
pr-review) get the `top` tier at high effort; mechanical nodes the `mid` tier; `—` nodes are
deterministic code and need no model. Map tiers to your tool's aliases (e.g. Claude Code
`opus` / `sonnet`), never to pinned model ids.

## Edges
| From | To | Type | Condition |
|---|---|---|---|
| read-state | claim | conditional | parallel mode, lane has no feature yet, ready set non-empty |
| claim | plan | standard | claim committed to main (push accepted) + worktree ready |
| claim | claim | loop | push rejected (race lost) — rebase, pick another ready feature |
| read-state | plan | standard | start state nominal, lane already owns a feature |
| read-state | repair | conditional | dirty tree, red init, or lane invariants violated |
| repair | plan | standard | baseline clean + one active feature per lane |
| plan | implement | standard | contract signed |
| plan | escalate | conditional | scope/acceptance ambiguous |
| implement | verify | standard | step complete |
| verify | evaluate | standard | checks ran |
| verify | implement | rollback | regression in a COMPLETE feature, or e2e/edge test fails |
| verify | rollback | rollback | boundary violation detected |
| rollback | implement | standard | tree clean again |
| evaluate | implement | rollback | verdict REVISE, or PASS but consecutivePasses < required |
| evaluate | record | conditional | verdict PASS and consecutivePasses >= required |
| evaluate | escalate | conditional | max rounds hit or hard-stop |
| record | push | standard | always |
| push | open-pr | standard | always |
| open-pr | pr-review | standard | always |
| pr-review | pr-fix | conditional | findings present, prRound < MAX_PR_ROUNDS |
| pr-fix | push | standard | fixes committed (loop) |
| pr-review | enqueue | conditional | clean + CI green |
| pr-review | escalate | conditional | findings present and prRound >= MAX_PR_ROUNDS (checked before pr-fix; a clean review never escalates) |
| enqueue | integrate | standard | always (immediate when MAX_LANES=1) |
| integrate | pr-fix | rollback | integration regression or merge conflict, integrateRound < MAX_INTEGRATE_ROUNDS |
| integrate | plan | conditional | merged green to main, release claim, and a ready feature remains |
| integrate | handoff | conditional | merged green to main and no ready feature remains |
| integrate | escalate | conditional | re-breaks main past MAX_INTEGRATE_ROUNDS |
| handoff | stop | standard | always |
| escalate | stop | standard | always |

## Shared state (every node reads/writes this)
```
laneId                 # this lane (branch/worktree); "single" when MAX_LANES=1
readySet               # claimable features: deps merged + phase unlocked + no module overlap
activeFeatureId        # the feature this lane claimed (from LANES.md / ROADMAP.md)
ownedModules           # paths/modules this lane may touch (no overlap with other active lanes)
startState             # nominal | dirty-tree | red-init | lane-invariant-violation (routes to repair)
sprintContract         # the signed contract for the active feature
codeChanges            # what the Maker produced this round
verifyResults          # typecheck/lint/FULL-test/check-architecture/e2e output
regressionDetected     # a COMPLETE feature's test went red this round
e2eVerdict             # PASS | FAIL | N/A (not user-facing)
evaluatorVerdict       # PASS | REVISE
evaluatorScore         # avg + per-criterion
consecutivePasses      # counter toward REQUIRED_PASSES
round                  # current round; guarded by MAX_ROUNDS
standingDefects        # open defects from the Checker
prRound                # current PR review round; guarded by MAX_PR_ROUNDS
prFindings             # open findings from the last PR review
prVerdict              # CLEAN | ISSUES
integrationQueue       # ordered lanes awaiting merge to main (LANES.md)
integrateRound         # current integration round for the head lane; guarded by MAX_INTEGRATE_ROUNDS
integratedMainVerdict  # GREEN | RED (full suite + e2e on the merged result)
```
Concrete values live across `ROADMAP.md`, `LANES.md` (laneId, readySet, ownedModules,
integrationQueue, integrateRound), `verification/sprint-contract.md`, and
`loops/loop-state.md` (round, consecutivePasses, standingDefects — per lane). The graph does
not add a new store. `prRound`/`prFindings`/`prVerdict` live as prose in each round's
`## PR Review — round N` section of `.harness/reviews/<FID>-review.md`; move them into
`loop-state.md` if a cold agent ever needs to resume mid-PR-round.

## Routing rules (plain if-then, the execution logic)
```
if parallel and lane unclaimed and readySet non-empty -> claim (commit to main)
if claim push rejected (race)             -> rebase, recompute readySet, claim again
if claim accepted                         -> create worktree -> plan
if read-state finds dirty tree/red init/bad lane invariants -> repair (failure-modes) -> plan
if verify detects boundary violation      -> rollback
if verify finds a regression or e2e/edge failure -> implement (fix, round++)
if verify passed                          -> evaluate
if evaluate == REVISE                     -> implement (round++)
if evaluate == PASS and passes <  required -> implement (round++)
if evaluate == PASS and passes >= required -> record
if record                                 -> push -> open-pr -> pr-review
if pr-review has findings and prRound >= MAX_PR_ROUNDS -> escalate (checked first)
if pr-review finds findings               -> pr-fix -> push (prRound++)
if pr-review clean                        -> enqueue -> integrate
if integrate merge greens main           -> release claim; readySet left? plan : handoff
if integrate reds main or conflicts, integrateRound < MAX_INTEGRATE_ROUNDS -> pr-fix (round++)
if integrate re-breaks past MAX_INTEGRATE_ROUNDS -> escalate
if round >= MAX_ROUNDS or hard-stop       -> escalate
if plan finds scope ambiguous             -> escalate
```

## Why draw it
Two payoffs. First, the branches (rollback on violation, escalate on max-rounds, the
consecutive-pass gate) are explicit instead of buried in an agent's judgment, so the loop
behaves the same every run. Second, it is the seed of real graph-runner orchestration later
(LangGraph-style) if you automate beyond a single agent: these nodes and edges map straight
onto it.
END>>>

FILE: .harness/graph/graph.json
<<<BEGIN
{
  "name": "build-loop",
  "description": "Maker-checker build loop with opt-in parallel lanes + integration queue. Machine-readable twin of workflow-graph.md.",
  "version": "2.0.0",
  "entry": "read-state",
  "state": [
    "laneId", "readySet", "activeFeatureId", "ownedModules", "startState", "sprintContract",
    "codeChanges", "verifyResults", "regressionDetected", "e2eVerdict",
    "evaluatorVerdict", "evaluatorScore", "consecutivePasses", "round", "standingDefects",
    "prRound", "prFindings", "prVerdict",
    "integrationQueue", "integrateRound", "integratedMainVerdict"
  ],
  "params": { "MAX_LANES": 1, "REQUIRED_PASSES": 2, "MAX_ROUNDS": 6, "MAX_PR_ROUNDS": 4, "MAX_INTEGRATE_ROUNDS": 3 },
  "nodes": [
    { "id": "read-state", "type": "code",  "does": "start as AGENTS.md -> Every session says (+ LANES.md in parallel mode); check start + lane invariants" },
    { "id": "claim",      "type": "code",  "does": "claim a ready feature by commit to LANES.md on main (git-mutex); create lane/<FID> worktree" },
    { "id": "repair",     "type": "agent", "does": "reconcile abnormal start state (failure-modes.md)" },
    { "id": "plan",       "type": "agent", "role": "Planner",   "does": "write/confirm sprint contract" },
    { "id": "implement",  "type": "agent", "role": "Maker",     "does": "build thinnest step with fast checks and touched tests green + evidence" },
    { "id": "verify",     "type": "code",  "does": "verify.sh: typecheck, lint, FULL test (regression gate), check-architecture, e2e; failures only" },
    { "id": "evaluate",   "type": "agent", "role": "Checker",   "does": "re-run checks, score against rubric" },
    { "id": "record",     "type": "code",  "does": "write evidence, mark feature passed" },
    { "id": "push",       "type": "code",  "does": "push branch to origin" },
    { "id": "open-pr",    "type": "code",  "does": "open PR if none exists, else reuse" },
    { "id": "pr-review",  "type": "agent", "role": "Checker",   "does": "review PR diff: code-review pass + separate simplicity pass" },
    { "id": "pr-fix",     "type": "agent", "role": "Maker",     "does": "address PR findings and integration regressions, commit" },
    { "id": "enqueue",    "type": "code",  "does": "add the lane to the LANES.md integration queue on a clean PR" },
    { "id": "integrate",  "type": "agent", "role": "Integrator", "does": "merge queued lanes to main one at a time: merge main into the lane, full suite + e2e on integrated main, merge, release claim" },
    { "id": "rollback",   "type": "code",  "does": "revert to last clean commit" },
    { "id": "handoff",    "type": "agent", "does": "rewrite handoff, run clean-state checklist" },
    { "id": "escalate",   "type": "human", "does": "stop and alert a human" },
    { "id": "stop",       "type": "terminal" }
  ],
  "edges": [
    { "from": "read-state", "to": "claim",     "when": "parallel_and_lane_unclaimed_and_ready_set_nonempty" },
    { "from": "claim",      "to": "claim",     "when": "push_rejected_race_lost", "kind": "loop", "note": "rebase, recompute ready set, claim another" },
    { "from": "claim",      "to": "plan",      "when": "claim_committed_and_worktree_ready" },
    { "from": "read-state", "to": "plan",      "when": "start_state_nominal_and_lane_owns_feature" },
    { "from": "read-state", "to": "repair",    "when": "dirty_tree_or_red_init_or_lane_invariant_violation" },
    { "from": "repair",     "to": "plan",      "when": "baseline_clean_one_active_per_lane" },
    { "from": "plan",       "to": "implement", "when": "contract_signed" },
    { "from": "plan",       "to": "escalate",  "when": "scope_ambiguous" },
    { "from": "implement",  "to": "verify",    "when": "step_complete" },
    { "from": "verify",     "to": "rollback",  "when": "boundary_violation", "kind": "rollback" },
    { "from": "rollback",   "to": "implement", "when": "tree_clean" },
    { "from": "verify",     "to": "implement", "when": "regression_or_e2e_or_edge_failure", "kind": "rollback" },
    { "from": "verify",     "to": "evaluate",  "when": "checks_ran" },
    { "from": "evaluate",   "to": "implement", "when": "verdict_revise_or_passes_below_required", "kind": "rollback" },
    { "from": "evaluate",   "to": "record",    "when": "pass_and_passes_at_or_above_required" },
    { "from": "evaluate",   "to": "escalate",  "when": "max_rounds_or_hard_stop" },
    { "from": "record",     "to": "push",      "when": "always" },
    { "from": "push",       "to": "open-pr",   "when": "always" },
    { "from": "open-pr",    "to": "pr-review", "when": "always" },
    { "from": "pr-review",  "to": "escalate",  "when": "findings_present_and_max_pr_rounds", "priority": 1, "note": "checked before pr-fix; a clean review never escalates" },
    { "from": "pr-review",  "to": "pr-fix",    "when": "findings_present_and_below_max_pr_rounds", "kind": "rollback" },
    { "from": "pr-fix",     "to": "push",      "when": "fixes_committed", "kind": "rollback" },
    { "from": "pr-review",  "to": "enqueue",   "when": "clean_and_ci_green" },
    { "from": "enqueue",    "to": "integrate", "when": "always", "note": "immediate when MAX_LANES=1" },
    { "from": "integrate",  "to": "pr-fix",    "when": "integration_regression_or_conflict_below_max_integrate_rounds", "kind": "rollback" },
    { "from": "integrate",  "to": "plan",      "when": "merged_green_and_ready_feature_remains" },
    { "from": "integrate",  "to": "handoff",   "when": "merged_green_and_no_ready_feature" },
    { "from": "integrate",  "to": "escalate",  "when": "re_breaks_main_past_max_integrate_rounds", "priority": 1 },
    { "from": "handoff",    "to": "stop",      "when": "always" },
    { "from": "escalate",   "to": "stop",      "when": "always" }
  ]
}
END>>>

FILE: .harness/verification/roles.md
<<<BEGIN
# Roles — Separation of Duties

The single biggest reliability lever is not a smarter model; it is separating who builds
from who judges. When one agent plans, builds, and grades itself, it declares victory early.
Splitting the work into roles that hand off with evidence removes that failure. (In the
harness-engineering benchmark, one self-reviewing role scored ~1.6/5; planner+generator+
evaluator scored ~4.9/5. The roles are the difference.)

One session can plan and build. Judging happens in another context: see "Who runs each role" below.

## Planner
- Input: the active feature in `ROADMAP.md`, the product/architecture docs, the handoff.
- Output: a filled `sprint-contract.md` — scope, acceptance mapped to checks, the plan,
  out-of-scope list, risks. Nothing is built until the contract exists.
- Discipline: the Planner decides *what done means* before the Generator can be tempted to
  redefine it mid-build.

## Generator (maker)
- Input: the signed sprint contract.
- Output: the implementation, plus the evidence each acceptance item calls for.
- Discipline: builds only what the contract says. Discovers scope creep? Parks it, does not
  build it. Produces the evidence; does not grade it.

## Evaluator (checker)
- Input: the contract + the Generator's output + evidence. **Does not trust the Generator's
  summary — re-runs the checks: the full suite + e2e (not a subset), plus the edge-cases
  battery.**
- Output: a score against `evaluator-rubric.md`, a defect list, and a verdict: PASS or REVISE.
- Discipline: independent and adversarial-in-good-faith. Looks for the acceptance item that
  was quietly skipped, the test that asserts nothing, the "passed" with no evidence, the
  boundary violation. The Evaluator may not fix code; it reports. A vague "looks good" is a
  failed evaluation.

## Integrator (parallel mode only — `MAX_LANES > 1`)
- Input: the integration queue in `LANES.md` — lanes whose feature passed maker-checker and
  has a clean, CI-green PR.
- Output: each queued lane merged to `main` one at a time, with the FULL suite + e2e re-run
  **on the integrated main** as the proof, and the lane's claim released.
- Discipline: serialize. Take the head of the queue, merge current `main` into it, resolve
  conflicts, re-run the whole verify on the merged result — and only land it if green. A
  per-lane green PR is not trusted as proof the integrated trunk is green; that is the
  cross-feature regression the Integrator exists to catch. On red, the integrating lane fixes
  on its branch and re-queues; the Integrator never lands a red merge and never force-pushes
  `main`. With `MAX_LANES=1` this role collapses into a trivial fast-forward and needs no
  separate pass. See `loops/integration-loop.md`.

## Handoff rules
- Generator -> Evaluator handoff must include: what was built, the exact commands to
  reproduce evidence, and any deviation from the contract.
- Evaluator -> Generator (on REVISE) must include: specific defects, each tied to an
  acceptance item or rubric line, and the failing evidence.
- A feature is `passed` only after an Evaluator PASS with score >= threshold. The Generator
  cannot set `passed` on its own say-so.
- Lane -> Integrator handoff (parallel mode) must include: the clean-PR link, CI-green
  evidence, and the lane's owned-modules list so the Integrator can anticipate conflicts.
- A feature is `COMPLETE` only after the Integrator lands it green on `main` and releases the
  claim — passing maker-checker + PR is "ready to integrate," not "done."

## Who runs each role
- Planner and Maker can share a session.
- The Checker never shares the Maker's (`AGENTS.md` rule 7): a subagent, a second session, or another
  tool, given the contract and the diff but not the Maker's reasoning. No subagents in your tool? Ask the
  user to open a new session for it.

Split agents by the context they should keep apart (building, judging, searching a large codebase),
not by persona. A "frontend engineer" agent knows nothing the main one doesn't.

## Anti-patterns (an automatic REVISE)
- Grading your own work by assertion.
- "Tests pass" without showing which tests and their output.
- Marking passed to move on, intending to "come back to it."
- Evaluator softening a defect to avoid another round.
END>>>

FILE: .harness/verification/evaluator-rubric.md
<<<BEGIN
# Evaluator Rubric

Score every feature before it can be marked `passed`. Independent (Evaluator role,
`roles.md`), evidence-based, re-run rather than trusted. Threshold: **PASS requires
>= 4.0/5.0 AND zero criteria scored 1.** Anything below is REVISE with a defect list.

Score each criterion 1–5, then average.

## Criteria

**1. Acceptance completeness** — Are ALL acceptance items in the phase file met, each with
evidence?
- 5: every item met, evidence reproduced by the Evaluator.
- 3: all met but some evidence is thin or unverified.
- 1: an item is unmet or evidence is missing/assumed.

**2. Correctness** — Does it actually work: happy path, the applicable `edge-cases.md`
battery, error paths, no regressions, and (if user-facing) e2e?
- 5: happy path + applicable edge/error cases + full suite green (no regressions) + an e2e
  test of the primary flow for user-facing work, all reproduced by the Evaluator.
- 3: happy path works, but an edge or error case the user can hit is untested.
- 1: fails on a plausible input; a regression in a COMPLETE feature; "works on my machine";
  no e2e for a user-facing flow; only a subset of the tests was run; or the e2e/edge tests are
  flaky, skipped, or assert nothing.

**3. Boundary & scope compliance** — Layer boundaries (`rules/layer-boundaries.md`) and
scope guard (`rules/scope-guard.md`) respected?
- 5: check-architecture passes; nothing out of scope built.
- 3: minor smell, no hard violation.
- 1: a boundary violation, or out-of-scope work shipped.

**4. Modularity (two-sided)** — Does the change fit the extension points that exist
(`architecture/MODULES.md`) — no more, no less?
- 5: used the listed registry where one applies; added no new extension point.
- 3: missed a listed registry, OR added a seam whose second user is planned but not built.
- 1: hard-coded into core what a listed registry already handles — OR invented an extension
  point (registry, interface, plugin hook, base class) the current feature doesn't need.
  Extension points are earned, not anticipated (`AGENTS.md` rule 6).

**5. Evidence & handoff quality** — Can a cold agent reproduce the result and continue?
- 5: exact commands/artifacts recorded; state + handoff updated.
- 3: evidence present but handoff vague.
- 1: no reproducible evidence, or state not updated.

**6. Simplicity** — Is this the smallest change that satisfies the acceptance items? Check:
an abstraction with one caller? a wrapper that only forwards? a config knob with one value?
a pattern (factory, strategy, registry, adapter, base class, generic) before a second real
case existed? new code that doesn't match its neighbors (`rules/conventions.md` → Readability
& fit)?
- 5: boring and obvious — a reader of the neighboring files would have written it this way.
- 3: one unneeded layer/knob, trivially inlined.
- 1: speculative generality shipped.

## Output format (the Evaluator writes this)
```
Feature: <id>
Scores: acceptance=_, correctness=_, boundaries=_, modularity=_, evidence=_, simplicity=_  => avg _._
Verdict: PASS | REVISE
Defects (if REVISE):
  - [criterion] <specific defect> — <failing evidence> — <acceptance item it breaks>
```

## Notes
- Grade what you can reproduce, not what the Generator claims. Re-run the commands — including
  the **full** suite (not a subset) and, for user-facing work, the **e2e** test.
- A single criterion at 1 blocks PASS even if the average clears 4.0 — a missing acceptance
  item, a boundary violation, a regression, or a missing/flaky e2e on a user-facing flow is
  disqualifying.
- Probe the `edge-cases.md` categories the Generator skipped; a plausible failing input there
  is a correctness defect, not a nitpick.
- Diff over the sprint contract's §6 budget with no written reason caps criterion 1 at 3.
- Record the scored block in `CHANGELOG.md` as part of the evidence.
END>>>

FILE: .harness/verification/acceptance-evidence.md
<<<BEGIN
# Acceptance Evidence — What Counts

Evidence is the antidote to hallucinated completion. This defines what the Evaluator accepts.
If it is not reproducible, it is not evidence.

## Definition of done (per feature)
`COMPLETE` means all of these, in this order:
- Every acceptance criterion in the phase file is met, and the applicable `edge-cases.md` categories
  have tests.
- `sh .harness/scripts/verify.sh` is green: typecheck, lint, the FULL suite (no regression in any
  earlier feature), check-architecture, and e2e for every user-facing flow.
- A Checker scored it at or above the threshold (`evaluator-rubric.md`).
- The evidence is in `CHANGELOG.md`, and the tracking files are current.
- The commit that writes `COMPLETE` to `ROADMAP.md` also adds the line `Proof: <FID> PASS` to `CHANGELOG.md`.
  The git gate looks for that line and runs every check. A feature that is reopened needs a new line.
- The PR is reviewed clean with CI green (`loops/pr-review-loop.md`).
- It is merged to `main` with the full suite and e2e green on the merged result
  (`loops/integration-loop.md`).

## Accepted forms
- **Command + output**: the exact command and its real output (test run, curl against the
  API, migration apply). Preferred for data/API/build features. For a green check, the `verify.sh`
  line is the output; don't paste passing logs.
- **Test id**: a named test that asserts the behavior, shown passing. Assertions must be
  meaningful — a test that asserts `true` is not evidence.
- **E2E run**: an end-to-end test that drives the real system through a user flow (UI ->
  API -> datastore -> back, or CLI -> real side effect), shown passing, with the recording /
  trace saved under `.harness/evidence/<feature-id>/`. See "End-to-end" below.
- **Screenshot / recording**: for UI behavior, an image or gif saved under
  `.harness/evidence/<feature-id>/`, named for what it shows. Reference the path in
  `CHANGELOG.md`. A screenshot supplements an e2e test; it does not replace one.
- **Artifact**: a generated file (export, migration SQL) checked in or path-referenced.

## End-to-end (e2e) — required for every user-facing flow
A feature a user can reach is not `passed` on unit tests alone. It needs at least one e2e
test that exercises the **real** stack (no mocked API/DB across the boundary it's proving)
for the primary flow, plus the applicable **error/edge** flows from `edge-cases.md` (e.g. the
unauthorized path, the not-found path, the empty state). A valid e2e test:
- drives the system the way a user/client does (real requests, real navigation), and asserts
  an observable outcome — not an internal call count;
- is deterministic (seeded data, awaited state, no `sleep`-and-hope) — a flaky e2e is a defect
  (`failure-modes.md`), not evidence;
- runs in CI, which is the authoritative gate.
Non-user-facing work (a pure library, an internal script) is exempt; say so in the contract.

## No regressions (full-suite gate)
Evidence for a feature includes the **whole** suite green, not just this feature's new tests —
a green subset that hides a broken COMPLETE feature is not evidence. Record that the full
verify (typecheck + lint + full tests + check-architecture + e2e) passed.

## Edge & error paths are part of "works"
"Happy path passes" is a 3/5 at best. The recorded evidence must show the applicable edge and
error cases from `edge-cases.md` covered, not just the nominal input.

## Not accepted
- "It works" / "looks right" / "should be fine."
- A screenshot that does not actually show the acceptance behavior.
- Test output where the test asserts nothing, is skipped, or was edited to pass.
- Evidence the Evaluator cannot reproduce from the recorded command.
- A green build that does not exercise the feature.

## Where evidence lives
- The reproducible command + result: inline in the `CHANGELOG.md` entry.
- Binary artifacts (screenshots, gifs, exports): `.harness/evidence/<feature-id>/`,
  referenced by path.

## Minimum bar per feature type
- Data/model: migration applies clean (up + down) + a test round-tripping the entity +
  unique-constraint and cross-tenant-isolation tests.
- API: integration tests for happy + unauth + unauthorized + not-found + malformed-body +
  one downstream-failure path.
- UI: unit test on the state/logic layer + loading/empty/error states + **one e2e** test of
  the primary user flow + a screenshot/gif of the behavior.
- Cross-cutting (undo, palette, config): a test of the logic layer + the inverse/replay path +
  a capture where visible.

Every feature also clears the **full-suite (no-regression)** and, if user-facing, the **e2e**
gates above. Evidence is part of "done," not paperwork after it. No evidence, no `passed`.
END>>>

FILE: .harness/verification/edge-cases.md
<<<BEGIN
# Edge Cases — the standard battery

Correctness is not the happy path. Before a feature is `passed`, its tests must have
*considered* every category below that applies, and the sprint contract must name the ones
that do with the test that covers each. "N/A" is a valid answer; an unconsidered category is
not. The Evaluator treats a missing-but-applicable category as a correctness defect
(rubric criterion 2) and probes the ones the Maker skipped.

## The battery (by category)

**Input / data**
- Empty: empty string, empty list, empty file, zero rows, no results.
- Null / missing / undefined; optional vs required fields.
- Boundary values: 0, 1, -1, max int, off-by-one at limits, first/last element.
- Large / bulk: pagination limits, very long strings, huge payloads, deep nesting.
- Malformed: bad JSON, wrong type, unexpected enum, invalid id/format.
- Unicode / encoding: emoji, RTL, combining chars, whitespace-only, homoglyphs, long names.
- Duplicates: same id twice, repeated submit, unique-constraint collisions.

**State / lifecycle**
- Not-found: id that doesn't exist; deleted-then-referenced.
- Stale / conflicting writes: two edits to one record (last-write-wins vs conflict).
- Idempotency: retrying the same create/update/delete does not double-apply.
- Ordering: out-of-order events; an operation applied before its prerequisite.
- Partial failure: a multi-step operation fails halfway — no half-written state.

**Concurrency**
- Two actors mutating the same resource at once; a race on create.
- Optimistic-lock / version mismatch handled, not silently overwritten.

**Auth / tenancy / permissions**
- Unauthenticated; expired or invalid token.
- Authenticated but not authorized (wrong role) — denied, not leaked.
- Cross-tenant: actor A cannot read/write tenant B's data (isolation).

**Failure / resilience**
- Downstream error/timeout (DB down, upstream 5xx, network drop) — surfaced, logged, retried
  where safe, not swallowed.
- Error path returns a typed error + correct status, never a 200 with a broken body.
- No unhandled rejection / uncaught exception on any of the above.

**UI (if user-facing)**
- Loading, empty, and error states render (not a blank screen or a spinner forever).
- Rapid interaction: double-click, fast repeats, submit-while-pending.
- Keyboard + focus + basic a11y for the new control.
- Reload persistence: state survives a refresh where the acceptance says it should.

## How to use it
- **Planner**: list the applicable categories in the sprint contract and the concrete test
  for each; mark the rest N/A with a word on why.
- **Maker**: write those tests (asserting real behavior) alongside the happy path.
- **Checker**: re-run them and probe the skipped categories. A plausible failing input in an
  applicable category is an automatic REVISE.

## Minimum by feature type (on top of the applicable battery)
- **Data/model**: null/empty, unique-constraint collision, cross-tenant isolation, idempotent
  upsert, migration up **and** down.
- **API**: unauth, unauthorized, not-found, malformed body (validation 4xx), downstream
  failure (5xx path), one happy path — as integration tests.
- **UI**: loading/empty/error states, reload persistence, and one full user flow as an
  **e2e** test (`acceptance-evidence.md`).
- **Cross-cutting** (undo, palette, config): the inverse/replay path and the "nothing to do"
  path.
END>>>

FILE: .harness/verification/sprint-contract.md
<<<BEGIN
# Sprint Contract — <FID>: <feature name>

Feature: <FID> — <name>
Phase: <phase number + name>
Lane: <lane/FID branch, or "single" when MAX_LANES=1>
Depends on: <FIDs that must be COMPLETE **and merged to main** first, or "none">
Date: <YYYY-MM-DD>

> The Planner fills this before the Maker builds. Copy this template per feature. Nothing is
> built until the contract exists and its acceptance maps to concrete checks. For a vague
> feature: "interview me until you could write this contract yourself — at most six
> questions, no code." Write it read-only (plan mode, where the tool has one).

## 0. Lane ownership & parallel-safety (parallel mode)
- Owned modules/paths (this lane may edit ONLY these): <list — must not overlap any other
  active lane's owned set in `LANES.md`>
- Shared/core touched: <none — or name it. Touching the shared core means this feature is NOT
  parallel-safe: serialize it (run it alone / take the core lock), don't run it beside others.>
- Deps merged to main? <yes — or list the unmerged deps that block claiming this now>
- (With `MAX_LANES=1` this section is "single lane — N/A".)

## 1. Scope & Acceptance Criteria
- [ ] <acceptance item 1> — <the exact check/evidence that proves it>
- [ ] <acceptance item 2> — <check/evidence>
- [ ] <acceptance item 3> — <check/evidence>
- [ ] Boundary invariants: obeys `rules/layer-boundaries.md` (check-architecture passes).
- [ ] Edge/error cases from §2 covered by tests.
- [ ] E2E: the primary user flow passes end-to-end (or "N/A — not user-facing" with why).
- [ ] No regressions: the FULL verify (typecheck + lint + full tests + check-architecture +
      e2e) passes with zero errors.

## 2. Edge cases & failure paths (from `verification/edge-cases.md`)
List each applicable category and the concrete test that covers it; mark the rest N/A with a
word on why. An unconsidered applicable category is an incomplete contract.
- <category> -> <test that covers it>
- <category> -> <test>
- N/A: <categories that don't apply and why>

## 3. E2E scenario(s)
<the user flow(s) an e2e test will drive through the real stack, incl. the error/edge flow
(e.g. unauthorized, not-found, empty). Or "N/A — not user-facing" + reason.>

## 4. Plan (thinnest vertical slice)
<the smallest demonstrable steps, in order>

## 5. Out of scope (parked, not built)
<anything tempting that belongs to a later feature/phase — record it, don't build it>

## 6. Budget & fit
- Expected diff: <N files, ~L lines> · owned modules: <paths> (always, not only parallel mode)
- Neighbors matched: <2–3 existing files whose conventions this follows>
- New dependency / abstraction / config surface: <none — or each one + the acceptance item
  that needs it>
- Over budget? <no — or the reason. The Evaluator reads it under rubric criterion 1.>

## 7. Risks
<what could break; the edge/error paths the Checker should probe>
END>>>

FILE: .harness/rules/conventions.md
<<<BEGIN
# Conventions

Naming, structure, tests and git: the rules that take judgment.

**Style is the linter's job.** Whatever a formatter, linter or compiler can decide goes in its
config, behind the `Lint` and `Typecheck` rows (`SESSION-CHECKLIST.md` → Commands), and never in
this file: formatting, import order, strict mode, no untyped escape hatches, return types on
exports, file length (~400 lines).

## Ids
Stable, opaque, type-prefixed and immutable once assigned (define the prefixes for your
domain in `architecture/DATA_MODEL.md`). Used identically in DB, API, URLs, logs, and AI
references. Feature ids in the tracking system are `F001`, `F002`, … and never reused.

## Structure
Follow `architecture/ARCHITECTURE.md`. One module per domain area. Shared domain types live in one
place and are imported everywhere else; never redefine a model type in a consumer.

## Testing
- Unit/integration tests colocated (`*.test.*`); **e2e** tests in a top-level `e2e/`
  directory, named for the flow they drive. Tag the critical ones `@smoke`.
- Every feature covers the applicable `verification/edge-cases.md` battery; user-facing
  features add at least one e2e flow (`verification/acceptance-evidence.md`).
- Tests assert real behavior — no `assert true`, no test edited to pass.
- **Flaky is broken.** A test that isn't deterministic is fixed at the root, not retried or
  quarantined (`loops/failure-modes.md`).

## Git
- One feature per branch: `feat/<feature-id>` matching the `id` in `ROADMAP.md`. For
  tooling/docs not tied to a ROADMAP feature id, use a descriptive `docs/<slug>` or
  `chore/<slug>` branch instead of forcing a fake `feat/<FID>` — the same PR-review-loop
  discipline still applies. The harness's own files change on `chore/harness-<slug>` only.
- Conventional commits: `feat(scope): add X`, `fix(scope): stop Y`. Reference the feature id
  in the body.
- Commit only when the FULL suite is green (not a subset) and the step has evidence. No "wip"
  on main. Never force push. `githooks/pre-commit` + `pre-push` enforce both for every agent on
  `git commit` / `git push` (`git config core.hooksPath .harness/githooks`); a clean merge or
  cherry-pick skips pre-commit, so re-run the suite after one. `--no-verify` only with a reason
  in CHANGELOG. A pushed branch is never rebased — merge the default branch in.
- Never commit secrets, `.env`, or generated artifacts.

## Logging
Structured logs (json) with `level`, `event`, `correlationId`, and relevant ids. Log at:
process start, each layer boundary crossing (API in/out, job start/end), and every caught
error with cause. See `scripts/SCRIPTS.md` → logger contract.

## Comments & docs
Comment *why*, not *what*. Update the affected `.harness` doc in the same change that makes
it stale (e.g. new endpoint -> update API_SURFACE.md). Stale docs are worse than none.

## Readability & fit
- New code matches the files around it: naming, layout, error handling, test style. Don't
  bring in a pattern the repo doesn't already use for one feature.
- Read 2–3 neighboring files before writing a new one; name them in sprint contract §6.
- A longer function with a clear name beats three indirected ones.
- No new dependency, abstraction layer, or config surface without a §6 line tying it to an
  acceptance item.
- Delete-first: if the change can be made by removing code, do that.
- Extension points: use the ones in `architecture/MODULES.md`; add one only on the third
  occurrence (`AGENTS.md` rule 6).
END>>>

FILE: .harness/rules/scope-guard.md
<<<BEGIN
# Scope Guard

What is **off-limits right now**. Scope creep is the most common agent failure; this file is
the leash. The active phase is whatever `PROJECT_STATE.md` says. Building ahead of it is a
defect, not initiative. Phases are gated (ROADMAP.md order); a phase's features may not start
until the previous phase's completion criteria pass.

## Current phase: <<FILL: e.g. Phase 01 — Foundation>>

### In scope (current phase only)
<<FILL: the features that belong to the active phase, one line each — see ROADMAP.md.>>

### Off-limits until their phase (do NOT build now)
<<FILL: for each later phase, one line naming what it owns so the agent recognizes the
temptation and parks it. Keep this list in sync with ROADMAP.md.>>

## Rules of the guard
1. If a task tempts you outside the current phase, stop. Note it in `BLOCKERS.md` (or as a
   future feature in `ROADMAP.md`) and keep going on the active feature.
2. No dependency unless the active feature needs it — record new deps in the sprint contract
   with a justification.
3. Keep ids stable. Don't build seams for later phases — they earn their own (`AGENTS.md`
   rule 6). Build only the current phase.
4. If scope is wrong, propose an edit to this file + `ROADMAP.md` — don't silently expand.
   Record the decision in `DECISIONS.md`.
5. Don't skip a phase's completion criteria. A phase is done only when every feature is
   `COMPLETE` with evidence and the phase smoke test is green.
6. The next feature is the first one in `ROADMAP.md` whose `deps:` are all merged to `main`.

## Why so strict
A solid, tested foundation beats half of every phase started. Early substrate multiplies its
shakiness across everything built on top of it. Parallelism never relaxes phase gating or the
dependency order — it only lets *independent* ready features proceed at once.
END>>>

FILE: .harness/rules/layer-boundaries.md
<<<BEGIN
# Layer Boundaries

The enforceable rules behind `architecture/ARCHITECTURE.md`. `scripts/SCRIPTS.md` →
check-architecture validates these; a violation fails the build and blocks "done." These are
import-direction rules — dependencies point one way only.

> **Deferred until you have the requirement.** While this file has no real rules,
> check-architecture is a permissive no-op (it exits 0), so the loop runs from feature one with
> no architecture defined. The moment you write real rules below, it becomes an enforcing gate.
> Boundaries differ by project type — a full-stack app, a DevOps/IaC repo, and an Airflow
> pipeline each guard different things; `architecture/ARCHETYPES.md` sketches all three. Fill
> from the closest one.

## Allowed dependency direction

<<FILL: draw your project's allowed import direction. The one rule that generalizes: a pure,
framework-free **domain/core** that everything else depends on and that depends on nothing.
Example shape:

    presentation  ->  <ui/interaction>  ->  <local-state>  ->  <client-model>  ->  <api-client>
    domain  <-  api (server)  <-  (network boundary)
    persistence  <-  domain
>>

## The rules (each must be checkable)

<<FILL: one numbered rule per boundary, each phrased so a grep/import-graph check can decide
it. Start from these that generalize to most stacks and adapt:

1. The domain/core package imports nothing framework-specific (no UI framework, no ORM
   client, no HTTP client). Any such import inside it is a violation.
2. UI/interaction code may not import persistence or the server directly.
3. UI mutates state only through the designated command/mutation layer, not ad-hoc calls.
4. Local UI state holds no server truth (viewport/selection/transient flags only); server
   truth lives in the query cache / server.
5. The server is the only caller of persistence; the frontend never imports ORM types.
6. Domain invariants live in the domain, not in controllers or components.
7. No sideways access into another feature's internal state.
8. Core code handles variants via registries, not `switch` over a built-in enum once a
   registry exists (MODULES.md).
>>

## Rationale
The one boundary that matters most: **the domain is pure and shared.** It is the single
definition the UI, the API, and any tooling agree on. Every leak into it forks the truth.

## How to check
Until the app exists, this file is the spec. Once the code exists, implement
check-architecture (contract in `scripts/SCRIPTS.md`) to inspect the import graph and exit
non-zero on any violation. The check runs in `init` and before any feature is marked passed.
END>>>

FILE: .harness/scripts/SCRIPTS.md
<<<BEGIN
# Script Contracts

These are **contracts, not code**. Only `verify.sh` (next to this file) and the git hooks ship ready
to run. Each other script is specified by purpose, inputs, behavior, output, and exit code. The
first build session implements them as real scripts under `scripts/` at the repo root and wires them
into the commands in `SESSION-CHECKLIST.md`. The Evaluator verifies each implementation against its
contract.

The commands are **tool-neutral** — any agent runs them the same way; they wrap the repo's own
toolchain (`SESSION-CHECKLIST.md` → Commands), not a vendor feature.

Convention for all: exit `0` = success, non-zero = failure with a human-readable reason on
stderr. Structured (json) logs on stdout where noted. No script mutates `.harness/` rule
files. **Quiet when green**: an agent reads this output, and thousands of passing lines push out the
context it needs for the one that failed. Print a line for a success, the errors for a failure, and
the path to the full log.

---

## init
- **Purpose**: verify a clean, reproducible baseline before any work. The "start" half of
  `state/clean-state-checklist.md`.
- **Inputs**: none (reads repo state).
- **Behavior**: check the working tree is clean (warn on a dirty tree — see
  `loops/failure-modes.md`); install deps if needed; build; run all of `verify.sh`; confirm the
  LANES invariants hold (each lane has at most one `IN PROGRESS` feature, every `IN PROGRESS`
  feature maps to exactly one live lane, no double-claim — or, with `MAX_LANES=1`, exactly one
  `IN PROGRESS` feature); print this lane's active feature + next step from the handoff.
- **Output**: a short readiness summary.
- **Exit**: `0` if the baseline is clean and buildable; non-zero listing exactly what is not.
- **Used by**: every session start; the goal loop; the timer loop.

## check-architecture
- **Purpose**: enforce `rules/layer-boundaries.md`.
- **Inputs**: the source tree.
- **Behavior**: build/inspect the import graph and assert each rule in `layer-boundaries.md`.
- **Output**: a list of violations (file -> forbidden import -> rule number), or "clean."
- **Exit**: `0` if no violations; non-zero with the list. A non-zero result blocks marking
  any feature `passed`.
- **No-op until architecture exists**: while `rules/layer-boundaries.md` has no real rules
  (architecture is defined after the requirement), this is a permissive no-op — exit `0`,
  print "no boundaries defined yet." It becomes an enforcing gate the moment real rules are
  written. This lets the loop run on day one for any project type before its architecture is
  chosen.
- **Used by**: init; the verify node in the workflow graph; the maker-checker Checker.

## e2e
- **Purpose**: prove user-facing flows end-to-end against the real stack (UI -> API ->
  datastore -> back, or CLI -> real side effect). The evidence form in
  `verification/acceptance-evidence.md`.
- **Inputs**: a running app (or the runner boots one), seeded/deterministic test data, and a
  base URL / entrypoint.
- **Behavior**: drive the primary flow and its applicable error/edge flows (unauthorized,
  not-found, empty) the way a user/client does; assert observable outcomes, not internal call
  counts; save traces/recordings under `.harness/evidence/<feature-id>/`.
- **Output**: pass/fail per scenario + the artifact paths.
- **Exit**: `0` if all scenarios pass; non-zero with the failing scenario. A non-zero result
  blocks marking a user-facing feature `passed`.
- **Used by**: the verify node; the maker-checker Checker; the PR review (via CI); the timer
  loop (smoke subset).
- **Note**: e2e must be deterministic. A flaky e2e is a defect (`loops/failure-modes.md`), not
  evidence — no `sleep`-and-hope; await real state.

## smoke
- **Purpose**: a fast subset of `e2e` — the one or two critical paths — for the timer loop and
  quick post-change confidence.
- **Behavior**: run only the flows tagged `@smoke`; same determinism rules.
- **Exit**: `0` all green; non-zero with the failing path.
- **Used by**: the timer loop; a quick check after a risky change.

## logger (contract, not a script)
- **Purpose**: runtime observability. "If you can't see why it failed, add a log before you
  add a fix."
- **Shape**: structured json lines: `{ ts, level, event, correlationId, ...ids }`.
- **Emit at**: process start (config + versions), each layer-boundary crossing (API request
  in/out, job start/end), and every caught error with its cause and the ids involved.
- **Rule**: a correlation id flows from an API request through any job it spawns. No
  `console.log` debugging left in committed code (clean-state red flag).

## benchmark
- **Purpose**: measure whether the harness is actually helping. Compares agent runs with vs.
  without harness discipline on a fixed task set.
- **Inputs**: a task set (start with the first slice's features) and a mode flag
  (`--with-harness` / `--baseline`).
- **Behavior**: run the task set, then score results against each feature's acceptance + the
  evaluator rubric; count features that actually pass and boundary violations introduced.
- **Output**: a table: features attempted, passed-with-evidence, violations, rounds used.
- **Exit**: `0` when the run completes (pass/fail is in the report, not the exit code).
- **Used by**: periodic health/ablation checks, not the build loop.
- **Mechanism (Claude Code)**: `claude plugin eval` with the harness installer plugin. Each
  case is `evals/<case>/prompt.md` + `graders/`; it runs every prompt with and without the
  plugin, and the WITH − W/OUT gap is the harness's value. `/usage` and `/insights` show where
  real sessions spend and fail.

## cleanup-scanner
- **Purpose**: keep quality maintainable between sessions.
- **Inputs**: the source tree.
- **Behavior**: report dead code, unused deps/exports, TODOs that imply out-of-scope work,
  files over the size guideline, `.harness` docs that are stale relative to the code they
  describe, and an `AGENTS.md` over its 60-line budget. Plus the speculative-generality set
  (rubric criterion 6): interfaces/abstract types with one implementation, wrappers that only
  delegate, exported symbols with one internal caller, config entries never read with more than
  one value, and files that diverge from the conventions of their directory.
- **Output**: a findings list, grouped by severity. Report-only — never auto-edits.
- **Exit**: `0` always (advisory); findings go to the timer loop's report policy.
- **Used by**: the daily timer loop.

## progress-counter
- **Purpose**: keep `PROJECT_STATE.md` progress honest.
- **Inputs**: `ROADMAP.md`.
- **Behavior**: count features by status (COMPLETE / IN PROGRESS / BLOCKED / NOT STARTED)
  from the ROADMAP checkboxes + phase files; compute Progress % = COMPLETE / total.
- **Output**: the counts + percentage, written into `PROJECT_STATE.md` "Overall Progress" and
  `ROADMAP.md` "Progress".
- **Exit**: `0` always (advisory).
- **Used by**: session-completion protocol; the timer loop.
- **Note**: until implemented, maintain the counts by hand on every status change.

## lane (parallel mode — `MAX_LANES > 1`)
- **Purpose**: manage build lanes (git worktrees) and the claim ledger in `LANES.md`.
  Implements the claim git-mutex so no feature is dropped or double-claimed
  (`loops/parallel-loop.md`).
- **Subcommands**:
  - `lane ready` — print the ready set (deps merged to main + phase unlocked + unclaimed +
    module-disjoint from active lanes), derived from `ROADMAP.md` + `LANES.md`.
  - `lane claim <FID>` — append the claim line to `LANES.md` **on `main`**, commit, and push.
    On a rejected push (race lost), pull --rebase, re-check, and exit non-zero so the caller
    picks another ready feature. On success, create the worktree `lane/<FID>` and print its path.
  - `lane list` — the live lanes: FID, branch, worktree path, status, owned modules, queue pos.
  - `lane release <FID>` — remove the feature's claim line on `main` (after it merged) and
    print the worktree to remove.
  - `lane remove <FID>` — `git worktree remove` for a merged/abandoned lane.
- **Behavior**: never overrides an existing claim; refuses to claim a feature not in the ready
  set; treats `LANES.md` on `main` as the single source of truth and always rebases before a
  claim/release commit.
- **Exit**: `0` on success; non-zero (with reason) on a lost race, a non-ready feature, or an
  overlap conflict.
- **Used by**: the parallel loop; the coordinator; the claim node in the graph.
- **No-op when `MAX_LANES=1`**: `claim`/`release` are trivial (the single lane is the main
  tree); `ready` still reports the next feature.

## integrate (parallel mode — `MAX_LANES > 1`)
- **Purpose**: the merge queue — land queued lanes on `main` one at a time with a full re-run,
  the cross-feature regression gate (`loops/integration-loop.md`).
- **Inputs**: the integration queue in `LANES.md`.
- **Behavior**: take the head lane; merge current `main` into its branch (never rebase a pushed
  lane — pre-push blocks it); on conflict, hand back
  to the lane to resolve (don't resolve blindly). Merge to a staging ref, run the FULL suite +
  e2e **on the integrated result**. Green → fast-forward/merge `main`, mark the feature
  `COMPLETE`, `lane release` it, advance the queue. Red → do not merge; hand the lane back to
  fix on its branch (`integrateRound++`); past `MAX_INTEGRATE_ROUNDS` exit non-zero to escalate.
  One lane in flight at a time; never force-push `main`.
- **Output**: per-lane merged/blocked status + the integrated-main verify result.
- **Exit**: `0` when the queue drains green; non-zero naming the lane that blocked and why.
- **Used by**: the Integrator role; the integrate node in the graph; CI on `main`.
- **No-op when `MAX_LANES=1`**: a single clean lane fast-forwards; there is no queue to serialize.

---

## (optional) scheduler / agent-relay
If you automate across runtimes (`RUNTIME-CONTINUITY.md`), these two are useful:
- **scheduler**: runs the remaining ROADMAP queue one feature at a time, detects a runtime's
  session/rate limit from its output, fails over to the other runtime, and on a dual limit
  sleeps until the sooner reset then resumes. Flags: `--start=<FID> --end=<FID>`, `--dry-run`.
- **agent-relay**: launches one runtime; when it exits (e.g. on a limit) launches the other,
  looping. Pauses for a keypress before each switch so a normal quit doesn't ping-pong.

---

## Implementation order
`init` and `check-architecture` come with the first feature (the loop needs them
immediately) — `check-architecture` ships as a permissive no-op stub and gains real rules only
when `rules/layer-boundaries.md` is filled (architecture comes after the requirement). The
`e2e`/`smoke` runner is stood up with the first user-facing feature and wired into CI then —
not before it has a flow to drive. `logger` lands with the first
API/worker code. `benchmark` and `cleanup-scanner` are useful once there is enough code to
measure — implement them by the end of the first phase, not before an active feature needs
them (scope-guard). `lane` and `integrate` are implemented only when you turn parallel mode on
(`MAX_LANES > 1` in `LANES.md`); until then the single-lane loop needs neither.
END>>>

FILE: .harness/scripts/verify.sh
<<<BEGIN
#!/bin/sh
# Run the project's checks and print only what a reader needs: one line per green check, the last
# lines of a red one. Full output of red checks: .git/harness/verify.log
#   sh .harness/scripts/verify.sh                   child repos (.harness/REPOS.md, if any), then every row
#   sh .harness/scripts/verify.sh Lint Typecheck    only these rows
#   sh .harness/scripts/verify.sh --complete [<commit>]   is the record of each newly COMPLETE feature whole?
#   sh .harness/scripts/verify.sh --status                each ROADMAP feature with its status
#   sh .harness/scripts/verify.sh --gates                 how to turn the git gates on, if they are off
# Commands come from SESSION-CHECKLIST.md → Commands, and this is the table's only reader: the git
# hooks, the agent hooks and the loops all call it. A command cell that starts with `n/a` or a
# <placeholder> skips the row, out loud and whatever follows. Otherwise the first backticked text runs
# (POSIX sh; a row that needs bash says `bash …`). A row that is missing or has no command is red, so
# that a reformatted table can't switch a gate off.
# Exit: 0 nothing red, 1 something is. What can't be read is red, never "nothing there". Files are read as
# bytes (LC_ALL=C): awk stops at a character that isn't valid UTF-8.
unset CDPATH  # it can send `cd <child>` to another folder
root=$(git rev-parse --show-toplevel) || exit 1
cd "$root" || exit 1

command_for() {  # the row's command, or its n/a or <placeholder>; nothing when it has neither
  LC_ALL=C awk -F'|' -v row="$1" '
    { cell = $2; gsub(/^[ \t]+|[ \t]+$/, "", cell) }
    cell == row {
      cmd = $3; sub(/^[ \t]+/, "", cmd)
      if (cmd !~ /^(<|[Nn]\/[Aa])/) {
        cmd = match($0, /`[^`]*`/) ? substr($0, RSTART + 1, RLENGTH - 2) : ""
        gsub(/\\\|/, "|", cmd)  # a table cell has to escape a pipe
      }
      print cmd
      exit
    }' .harness/SESSION-CHECKLIST.md
}

repos() {  # child repos in merge order, "path<TAB>remote" per line; what is wrong with the list on stderr
  [ ! -f .harness/REPOS.md ] || LC_ALL=C awk -F'|' '
    function bad(why) { print "FAIL  .harness/REPOS.md: " why > "/dev/stderr"; err = 1 }
    /^## / { on = /^## Repos/ }
    !on || !/\|/ { next }
    !/^[ \t]*\|/ { bad("a row has to start with |: " $0); next }
    {
      for (i = 2; i <= 4; i++) gsub(/^[ \t`]+|[ \t`]+$/, "", $i)
      p = $2; sub(/\/+$/, "", p)
      if (p == "Path") table = 1
      if (p == "" || p == "Path" || p ~ /^(<|:?-+:?$)/) next
      if (NF - ($NF ~ /^[ \t\r]*$/) < 4) { bad(p " needs three cells: | Path | Remote | Depends on |"); next }
      if (p ~ /^[\/~]/ || ("/" p "/") ~ /\/\.\.?\//) { bad(p " has to be a folder inside this repo"); next }
      if (p in deps) { bad(p " is listed twice"); next }
      path[++n] = p; remote[p] = $3; deps[p] = $4
    }
    function waits(p,   d, i, k) {  # for a repo that has not been printed yet
      k = split(deps[p], d, ",")
      for (i = 1; i <= k; i++) {
        gsub(/^[ \t`]+|[ \t`\/]+$/, "", d[i])
        if (d[i] == "" || d[i] == "-" || d[i] == "none") continue
        if (!(d[i] in deps)) { if (!told[p, d[i]]++) bad(p " depends on " d[i] ", which is not in the list"); continue }
        if (!(d[i] in done)) return 1
      }
      return 0
    }
    END {
      if (!table) bad("no table with a Path column under ## Repos; delete the file if this is not a root")
      for (left = n; left > 0; left -= moved) {
        moved = 0
        for (i = 1; i <= n; i++) if (!(path[i] in done) && !waits(path[i])) {
          print path[i] "\t" remote[path[i]]; done[path[i]] = 1; moved++
        }
        if (!moved) { bad("the dependencies form a circle"); break }
      }
      exit err
    }' .harness/REPOS.md
}
[ "${1:-}" = --repos ] && { repos; exit; }

# ROADMAP items, one "<FID> <STATUS>" line each. An item is its "- [ ]" line plus the indented lines below
# it, without comments. Its sub-tasks never set its status; one that names another feature is an item too.
# The status is the status word in backticks; only an item without one is searched for bare words.
# "<FID> UNCLEAR …": COMPLETE next to another status, or a ticked feature without one. Not for a script to guess.
items() {
  LC_ALL=C awk 'function fid(s) { return match(s, /F[0-9][0-9][0-9]+/) ? substr(s, RSTART, RLENGTH) : "" }
       function out(s, main,   a, b, id, st, all, ticked, word) {
         while (a = index(s, "<!--")) { b = index(substr(s, a), "-->"); s = substr(s, 1, a - 1) (b ? substr(s, a + b + 2) : "") }
         if ((id = fid(s)) == "") return
         ticked = main && s ~ /^[^]]*[xX]\][^A-Za-z0-9]*F[0-9]/
         gsub(/INCOMPLETE|`deps:[^`]*`/, "", s)
         word = "NOT STARTED|IN PROGRESS|BLOCKED|IN REVIEW|COMPLETE|DEPRECATED"
         if (s ~ "`(" word ")`") {
           while (match(s, "`(" word ")`")) {
             st = substr(s, RSTART + 1, RLENGTH - 2); all = all st
             s = substr(s, 1, RSTART - 1) "|" substr(s, RSTART + RLENGTH) }
           # COMPLETE as a field of its own, not a word in the title
           gsub(/[*_~]/, "", s); sub(id, "|", s)
           if (s ~ /(—|–| - |·|:|\||\()[[:space:]]*COMPLETE[[:space:]]*($|[^[:space:]A-Za-z0-9])/) all = all "COMPLETE"
         } else while (match(s, word)) {
           st = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH); all = all st }
         print id, (gsub(/COMPLETE/, "", all) && all != "" || ticked && st == "" ? "UNCLEAR " : "") st }
       function end_sub() { if (sub_item != "") out(sub_item, 0); sub_item = ""; sub_at = 0 }
       function end() { end_sub(); if (it != "") out(it, 1); it = "" }
       /^[[:space:]]*$/ { next }
       { match($0, /[^[:space:]]/); at = RSTART }
       /^[[:space:]]*[-*+] \[[ xX]\]/ {
         id = fid($0)
         if (owner != "" && at > depth) { end_sub(); sub_at = at; if (id != "" && id != owner) sub_item = $0; next }
         end(); it = $0; owner = id; depth = at; next }
       at > 1 && it != "" {
         if (sub_at && at > sub_at) { if (sub_item != "") sub_item = sub_item " " $0; next }
         end_sub(); it = it " " $0; next }
       { end(); owner = "" }
       END { end() }'
}
[ "${1:-}" = --status ] && { items < .harness/ROADMAP.md; exit; }

# Features that became COMPLETE: in the index since HEAD, or in the working tree since <commit>. Prints
# the ones that need every check green; what is missing goes to stderr, exit 1. The proof is a line in
# CHANGELOG.md, added since then: "Proof: F001 PASS", or "Proof: F001 ADOPTED" for code from before the
# harness, which can still have red rows (debt in BLOCKERS.md). An older line never counts, so a feature
# that was reopened needs another one.
newly_complete() {
  since=${1:-HEAD}; lacks=0
  # at <commit, or nothing for the index> <file>: empty when it isn't there, and an error when git can't
  # read it. Those two must not look the same: an old proof would count as new.
  at() {
    for wait in 1 1 0; do  # git repacking in the background can be the reason
      if [ -z "$1" ]; then there=$(git ls-files -- ".harness/$2")
      else
        git rev-parse -q --verify "$1" > /dev/null || return 0
        there=$(git ls-tree "$1" -- ".harness/$2" 2>/dev/null)
      fi && { [ -n "$there" ] || return 0; git show "$1:.harness/$2" 2>/dev/null && return 0; }
      sleep "$wait"
    done
    echo "- git can't read .harness/$2 at '${1:-the index}', so nothing can become COMPLETE now. Try again; if it stays, run git fsck." >&2
    return 1
  }
  here() { [ ! -e ".harness/$1" ] || cat ".harness/$1"; }
  if [ $# -gt 0 ]; then roadmap=$(here ROADMAP.md) && changelog=$(here CHANGELOG.md) || return 1
  else roadmap=$(at "" ROADMAP.md) && changelog=$(at "" CHANGELOG.md) || return 1; fi
  old_roadmap=$(at "$since" ROADMAP.md) && old_changelog=$(at "$since" CHANGELOG.md) || return 1
  merged=$(at MERGE_HEAD ROADMAP.md) || return 1  # what a merge brings in was finished on the other side
  lack() { lacks=1; echo "- $fid $1" >&2; }
  proofs() { printf '%s\n' "$2" | LC_ALL=C grep -cE "^[[:space:]]*(- )?Proof: $fid $1[[:space:]]*$"; }
  added() { [ "$(proofs "$1" "$changelog")" -gt "$(proofs "$1" "$old_changelog")" ]; }
  if ! was=$(printf '%s\n' "$old_roadmap" | items && printf '%s\n' "$merged" | items) || ! is=$(printf '%s\n' "$roadmap" | items); then
    echo "- awk can't read .harness/ROADMAP.md, so nothing can become COMPLETE now." >&2; return 1
  fi
  while read -r fid status; do
    case "$status" in COMPLETE | UNCLEAR*) ;; *) continue ;; esac
    ! printf '%s\n' "$was" | grep -qxF "$fid $status" || continue
    [ "$status" = COMPLETE ] ||
      { lack "needs one status in ROADMAP.md: it has none, or COMPLETE and another. Write it once, in backticks, and put notes in a <!-- comment -->."; continue; }
    added ADOPTED && continue
    added PASS ||
      lack "is marked COMPLETE in ROADMAP.md, but the same change adds no line 'Proof: $fid PASS' to .harness/CHANGELOG.md. Add it once a Checker gave its last PASS, never before. Code from before the harness: 'Proof: $fid ADOPTED'."
    case $(command_for "Test (full suite)") in
      '' | '<'* | [Nn]/[Aa]*)
        lack "is marked COMPLETE in ROADMAP.md but no test proves it: the Test (full suite) row in .harness/SESSION-CHECKLIST.md has no command." ;;
    esac
    echo "$fid"
  done <<EOT
$is
EOT
  return "$lacks"
}
[ "${1:-}" = --complete ] && { shift; newly_complete "$@"; exit; }

gates_off() {  # how to turn the git gates on in this clone; nothing when both hooks that git runs lead to ours
  [ -d .harness/githooks ] || return 0
  hooks=$(git rev-parse --git-path hooks)
  if [ -z "$(git config core.hooksPath)" ] && [ -z "$(find "$hooks" -maxdepth 1 ! -type d ! -name '*.sample' 2>/dev/null)" ]; then
    echo "git config core.hooksPath .harness/githooks"; return 0
  fi
  for hook in pre-commit pre-push; do
    file=$hooks/$hook
    [ ! -f "$file" ] || [ -x "$file" ] || { echo "chmod +x $file"; return 0; }
    [ "$file" -ef ".harness/githooks/$hook" ] && continue
    # Ours is named in the hook itself, or in the config of the tool that installed it: by name, or as a
    # mention that can be both.
    set -- "$file" "$file.d"
    case "$hooks" in *.husky*) set -- "$@" ".husky/$hook" ;; esac
    ! grep -qs lefthook "$file" || set -- "$@" lefthook.* .lefthook.* .config/lefthook.*
    ! grep -qs 'pre-commit\.com' "$file" || set -- "$@" .pre-commit-config.yaml
    if [ ! -f "$file" ] || ! grep -rqsE "^[^#]*harness/githooks(/$hook|/?[^/p]|/?\$)" "$@"; then
      echo "call .harness/githooks/pre-commit and pre-push from your own hooks, and install those here ($hook doesn't call ours)"
      return 0
    fi
  done
}
[ "${1:-}" = --gates ] && { gates_off; exit; }

log=$(cd "$(git rev-parse --git-dir)" && pwd -P)/harness/verify.log
tmp=$(mktemp -d 2>/dev/null) || { echo "FAIL  verify.sh needs a writable temp folder: set TMPDIR to one"; exit 1; }
trap 'rm -rf "$tmp"' EXIT
red=0
ran=0
notes=""

check() {  # check <name> <command> [<folder>] [<about it>]: one line when green, the last lines when red
  ran=1
  key="$root|$1"
  case ":${HARNESS_VERIFY:-}:" in
    *":$key:"*) red=1; echo "FAIL  $1: this check runs itself: $2"; return ;;
  esac
  # To a file, not $(…): that would wait for any server the check leaves running.
  rm -f "$tmp/out"
  if (cd "${3:-.}" && HARNESS_VERIFY="${HARNESS_VERIFY:-}:$key" sh -c "$2") >"$tmp/out" 2>&1 </dev/null; then
    skipped=""
    [ -z "${3:-}" ] || skipped=$(sed -n 's/^skip  \(.*\) (not set in .*/\1/p' "$tmp/out" | paste -s -d , - | sed 's/,/, /g')
    echo "ok    $1${4:-}${skipped:+, skipped: $skipped}"
    [ -z "${3:-}" ] || sed -n 's/^note  //p' "$tmp/out" | while read -r note; do echo "note  $1: $note"; done
  else
    red=1
    printf 'FAIL  %s%s: %s\n' "$1" "${4:-}" "$2"
    # A child has already cut its output, per check: cutting again could drop the check that failed.
    if [ -n "${3:-}" ]; then cat "$tmp/out"; else tail -n 40 "$tmp/out" | LC_ALL=C cut -c1-300; fi
    { printf '== %s: %s\n' "$1" "$2"; cat "$tmp/out"; } >> "$tmp/log"
  fi
}

if [ $# -eq 0 ]; then
  # Child repos first, each by its own verify.sh: the rows below may check them together.
  { repos > "$tmp/repos"; } 2>&1 || red=1  # what is wrong with the list; the repos it does name still run
  while IFS='	' read -r repo remote; do
    if [ ! -e "$repo/.git" ]; then
      red=1; echo "FAIL  $repo: not a git repo here. Get it: git clone ${remote:-<remote>} \"$repo\""
    elif [ ! -f "$repo/.harness/scripts/verify.sh" ]; then
      red=1; echo "FAIL  $repo: no harness in it. Set one up: https://github.com/nimatrazmjo/harness-bootstrap#quick-start"
    else
      about=$(git -C "$repo" branch --show-current)
      about="${about:-detached} $(git -C "$repo" rev-parse --short HEAD 2>/dev/null || echo 'no commit')"
      [ -z "$(git -C "$repo" status --porcelain)" ] || about="$about + changes"
      check "$repo" "sh .harness/scripts/verify.sh" "$repo" " ($about)"
    fi
  done < "$tmp/repos"
  notes=1
  set -- Lint Typecheck "Test (full suite)" "Check boundaries" E2E
fi
for row in "$@"; do
  cmd=$(command_for "$row")
  case "$cmd" in
    '<'* | [Nn]/[Aa]*) echo "skip  $row (not set in .harness/SESSION-CHECKLIST.md)" ;;
    '')
      red=1
      echo "FAIL  $row: no command in .harness/SESSION-CHECKLIST.md. Put one in backticks, or n/a to skip." ;;
    *) check "$row" "$cmd" ;;
  esac
done
if [ -n "$notes" ]; then
  [ "$ran$red" != 00 ] || echo "note  nothing checks your code yet: fill in .harness/SESSION-CHECKLIST.md → Commands"
  how=$([ -n "${CI:-}" ] || gates_off)
  [ -z "$how" ] || echo "note  git gates are off here, so red commits get through: $how"
fi
# .git can be read-only, in a sandbox for example. Then there is no log, and never an old one.
rm -f "$log" 2>/dev/null
if [ -f "$tmp/log" ] && mkdir -p "${log%/*}" && cat "$tmp/log" > "$log"; then echo "Full output: $log"; fi 2>/dev/null
exit "$red"
END>>>

FILE: .harness/githooks/pre-commit
<<<BEGIN
#!/bin/sh
# Harness gate (rules/conventions.md → Git): commit only when the FULL suite is green. A commit that
# makes a feature COMPLETE in ROADMAP.md needs its record in CHANGELOG.md and every check green.
# Runs the "Test (full suite)" row through .harness/scripts/verify.sh; a red suite aborts the
# commit, `n/a` or a <placeholder> skips the gate. Git runs this for every `git commit`, however it
# was typed — not for a clean `git merge` / `git pull` or `cherry-pick` (the integration loop re-runs
# the full suite on the merged result instead). The suite sees the working tree, not just the
# staged index. Enable once per clone: git config core.hooksPath .harness/githooks
# Emergency bypass: git commit --no-verify (record why in CHANGELOG.md).
root=$(git rev-parse --show-toplevel) || exit 1
cd "$root" || exit 1
finished=$(sh .harness/scripts/verify.sh --complete) ||  # before the unset: it reads what is being committed
  { echo "harness: commit blocked — a feature isn't COMPLETE yet, see above. Amending? Run git reset --soft HEAD~1 and commit again: only what a commit adds counts." >&2; exit 1; }
# Git exports GIT_INDEX_FILE etc. to hooks; a suite that runs git in its own scratch repos
# would otherwise write into this repo's index.
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX GIT_OBJECT_DIRECTORY
if [ -n "$finished" ]; then set --; else set -- "Test (full suite)"; fi
sh .harness/scripts/verify.sh "$@" >&2 && exit 0
echo "harness: commit blocked — red, see above${finished:+; COMPLETE needs every check green}. Fix it, then commit." >&2
exit 1
END>>>

FILE: .harness/githooks/pre-push
<<<BEGIN
#!/bin/sh
# Harness gate (rules/conventions.md → Git): never force push. Rejects any push that would
# move a remote branch to a commit that doesn't contain its current tip (a history rewrite),
# however the push was typed. Enable once per clone:
#   git config core.hooksPath .harness/githooks
# Branch deletes and new branches pass. An unfetched remote tip is unknown here: fetch, merge,
# push again.
status=0
while read -r _ local_sha remote_ref remote_sha; do
  case "$local_sha" in *[!0]*) ;; *) continue ;; esac   # delete
  case "$remote_sha" in *[!0]*) ;; *) continue ;; esac  # new branch
  if ! git merge-base --is-ancestor "$remote_sha" "$local_sha" 2>/dev/null; then
    echo "harness: push to $remote_ref blocked — it is not a fast-forward (force pushes are never allowed, rules/conventions.md → Git). Fetch and merge, then push." >&2
    status=1
  fi
done
exit "$status"
END>>>

FILE: .harness/state/clean-state-checklist.md
<<<BEGIN
# Clean-State Checklist

What `verify.sh` can't decide. A dirty state is how the next session loses hours, so tick every
box. In parallel mode, read "the active feature" as "your lane's feature".

## Before starting work
- [ ] `git status` is clean, or the only changes are ones you understand from the handoff.
- [ ] The baseline is green. If not, fixing it IS your first task.
- [ ] Exactly one feature is `IN PROGRESS`, it matches `PROJECT_STATE.md` and `CURRENT_TASK.md`,
      its phase is unlocked and its deps are merged to main.
- [ ] You have read its sprint contract.

## Before stopping work
- [ ] `sh .harness/scripts/verify.sh` is green, and no row you rely on says `skip`.
- [ ] New behavior has tests, including the applicable `verification/edge-cases.md` battery.
- [ ] No secret, `.env`, generated artifact, stray file or debug logging staged or committed.
- [ ] Committed on `feat/<FID>` / `lane/<FID>` (or `docs/<slug>` / `chore/<slug>` for work without
      a feature id) with a conventional message.
- [ ] A feature marked `COMPLETE` landed green on `main` through `loops/integration-loop.md`.

## Red flags that mean "not clean"
- Tests skipped or commented out to make the suite pass.
- Work called done on a subset of the tests. A subset is for iterating; a regression can hide in
  the rest.
- An e2e test mocked across the boundary it claims to prove, or quarantined because it's flaky.
- A feature marked `COMPLETE` with no evidence.
- Two active features in one lane, a feature with two owners, or an `IN PROGRESS` feature no live
  lane owns.
- A clean PR merged straight to `main`, bypassing the integration queue.
- Uncommitted changes with no handoff note.
- A TODO that silently expands scope (move it to the parking lot instead).
END>>>

FILE: .harness/RUNTIME-CONTINUITY.md
<<<BEGIN
# Runtime Continuity — failover across agent runtimes

Keep building without interruption when one agent runtime hits its usage/session limit, by
failing over to another. This works because **the harness is the source of truth, not the
conversation** — any runtime resumes from `PROJECT_STATE.md`. It applies multi-session
continuity across *tools*, not just sessions. Because the harness is LLM-agnostic (one contract
behind every tool's entry file), the two runtimes can be **different vendors** — the failover
reads the same `.harness/AGENTS.md` and continues the same feature.

## The runtimes
Pick any two agent CLIs/IDEs you have access to (e.g. Claude Code, Gemini CLI / Antigravity,
GitHub Copilot, Cursor, Codex/ChatGPT, Grok). They need not be the same vendor.
| Runtime | Launch (in the repo) | Role |
|---|---|---|
| <<FILL: primary agent, e.g. `claude` / `gemini` / Cursor>> | in the repo root | Primary — where you start |
| <<FILL: failover agent (any other tool)>> | in the repo root | Failover |

<<FILL: any install/auth one-liners for the failover runtime.>>

## The principle
Nothing important lives in the chat. Before a runtime stops (or when it hits a limit) it
commits its work and writes the exact next step into `CURRENT_TASK.md`. The other runtime
starts like any session (`AGENTS.md` → Every session) and continues the one active feature. No
context is lost.

## Trigger
The active runtime reaches its usage/session limit (a rate-limit or max-session message).

## Handoff protocol (in order)
1. **Finish the current safe step** — don't stop mid-edit; get the tree compiling.
2. **Run the Session-completion protocol** (`SESSION-CHECKLIST.md`) and commit on the feature's
   branch. **Never leave the tree dirty.**
3. **Log the switch** in `RUNTIME-SWITCHES.md`.
4. **Start the other runtime** in the repo and give it the resume bootstrap below.
5. **Alternate** on each subsequent limit.

## Resume bootstrap (paste into whichever runtime you start)
> Resume this project: follow `.harness/AGENTS.md` → Every session and continue the one active feature.
> Do NOT restart from Phase 1.

## Guardrails
- One active feature at a time per lane (whatever that lane's `CURRENT_TASK.md` says). A
  failover changes *who* works a lane, never *what* that lane works on.
- Commit before switching; the receiving runtime trusts committed code over stale tracking
  and reconciles per `AGENTS.md`.
- If a limit hits mid-feature, `CURRENT_TASK.md` must record the exact next step so the other
  runtime continues rather than restarts.

## Failover vs. parallel (don't confuse them)
Failover and parallel lanes are orthogonal. **Failover** swaps the runtime driving a lane when
it hits a limit — same feature, different tool. **Parallel** (`loops/parallel-loop.md`) runs
*different* features in *different* lanes at once. You can combine them: assign a runtime per
lane, and fail a single lane over to a backup runtime while the others keep going. A limit
pauses one lane, never the whole project. When a runtime dies mid-lane and no backup picks it
up, the lane is **orphaned** — recover it per `loops/failure-modes.md` (adopt the branch or
release the claim); never let an abandoned claim pin a feature.

## Platform note
If more than one machine/VM touches the repo, native build artifacts (installed dependencies)
belong to whichever platform installed last. After a cross-platform touch, reinstall/rebuild
for the current platform before running native-dependent tools. Treat any uncommitted change
you find in the tree as something to inspect, not assume.
END>>>

FILE: .harness/architecture/decisions/ADR-template.md
<<<BEGIN
# ADR-XXXX: <title>

- **Status**: Proposed | Accepted | Superseded by ADR-YYYY
- **Date**: <YYYY-MM-DD>

## Context
<the forces at play; what problem this decides>

## Decision
<the choice made, stated plainly>

## Consequences
<what becomes easier, what becomes harder, what is now off-limits>

## Alternatives considered
<what else was on the table and why it lost>
END>>>

═══════════════════════════════════════════════════════════════════════════════════════
                          TRACKING SYSTEM (skeletons — start empty)
═══════════════════════════════════════════════════════════════════════════════════════

FILE: .harness/PROJECT_STATE.md
<<<BEGIN
# PROJECT STATE — MASTER FILE

> Read this first, every session. Rewrite it for a cold reader before you stop. The next step lives
> in `CURRENT_TASK.md` and lane detail in `LANES.md`: point there, don't copy.

## Where we are
- **Phase**: <<FILL: e.g. Phase 01 — Foundation>>
- **Active feature(s)**: <<FILL: e.g. F001 — <name> (IN PROGRESS). One per lane.>>
- **Overall progress**: 0 / <<FILL: total>> features COMPLETE (0%)
- **Parallel mode**: `MAX_LANES=1` (off). Set in `LANES.md`; keep this line in step with it.

## Last verified
- **Date**: <YYYY-MM-DD>
- **Checks**: <the `verify.sh` lines: ok / FAIL / skip per row>
- **Git**: branch `<branch>`, commit `<sha>` (or `Working tree: DIRTY`)

## Open blockers
See `BLOCKERS.md`. <none | summarize the active ones>

## Notes for the next agent
<anything a cold session needs that isn't obvious from the code>
END>>>

FILE: .harness/CURRENT_TASK.md
<<<BEGIN
# CURRENT TASK

**Feature**: <<FILL: FID — name>>
**Phase**: <<FILL>>
**Depends on**: <<FILL: FIDs that must be merged first, or "none">>
**Status**: IN PROGRESS
**Lane**: <<FILL: "single", or lane/FID in parallel mode (this file then lives on the lane branch)>>

## Exact next step
<<FILL: the single next action. Be concrete — file, function, the check that proves it.>>

## Acceptance
The feature's section in `phases/PHASE-XX-*.md`, mapped to checks in the signed
`verification/sprint-contract.md`.
END>>>

FILE: .harness/ROADMAP.md
<<<BEGIN
# ROADMAP

All features across all phases, with permanent ids and status. This is the source of truth
for **scope**. Statuses: `NOT STARTED` · `IN PROGRESS` · `BLOCKED` · `IN REVIEW` ·
`COMPLETE` · `DEPRECATED`.

**Progress**: 0 / <<FILL: total>> COMPLETE (0%)

> <<FILL: this is "the requirement." List your phases and, under each, the features with a
> permanent id (F001, F002, …), a one-line description, a `deps:` list, and a status checkbox.
> Each feature gets full acceptance criteria in its `phases/PHASE-XX-*.md`. One feature
> `IN PROGRESS` per lane (exactly one total when `MAX_LANES=1`). Example shape below — replace
> it.>>

## Scheduling notation (mark every feature)
Each feature carries two tags so sequential vs. parallel vs. waiting is mechanical, not a guess:
- **`deps:`** — the features it must **wait for** (they must be `COMPLETE` **and merged to
  `main`**, not merely passed on a branch). `deps: none` = nothing to wait for. This is the
  only thing that forces order.
- **`par:`** — a parallel-group tag. Features sharing a `par:` tag are intended to run **at the
  same time** in separate lanes; the harness allows it only if they also have no `deps:` between
  them and disjoint modules (sprint-contract §0). `par: solo` = must run **alone** (it touches
  the shared/pure core — take the core lock, no other lane active).

How they combine, per feature:
- **PARALLEL** — `deps:` satisfied (or none) and a shared `par:` group with others → claimable
  now, runs beside its group-mates.
- **SEQUENTIAL** — listed in another feature's `deps:` / has `deps:` of its own → runs in that
  order; the dependent one **waits** until its deps merge.
- **WAITING (blocked-until)** — `deps:` not yet merged, or `par: solo` while another lane is
  active, or its phase not unlocked → not in the ready set yet; it waits.
Phase gating always holds on top of this: a later phase never starts before the current phase's
completion criteria pass. `lane ready` (scripts/SCRIPTS.md) computes the live ready set from
these tags + `LANES.md`.

## Phase 01 — <name>
- [ ] **F001** — <feature> — `deps: none` · `par: A` — `NOT STARTED`   <!-- PARALLEL (group A) -->
- [ ] **F002** — <feature> — `deps: none` · `par: A` — `NOT STARTED`   <!-- PARALLEL with F001 (disjoint modules) -->
- [ ] **F003** — <feature> — `deps: F001, F002` · `par: -` — `NOT STARTED`   <!-- WAITS for F001+F002 to merge, then runs -->
- [ ] **F004** — <feature> — `deps: F003` · `par: solo` — `NOT STARTED`   <!-- SEQUENTIAL + SOLO: touches core, runs alone after F003 -->

## Phase 02 — <name>   <!-- gated: starts only after Phase 01 completion criteria pass -->
- [ ] **F00N** — <feature> — `deps: F004` · `par: B` — `NOT STARTED`

## Parallel plan (the explicit schedule — derive from the tags, keep in sync)
<<FILL: spell out the three buckets so a cold agent/coordinator sees the order at a glance, e.g.:

Runs IN PARALLEL (independent, disjoint modules — different lanes, same time):
  - Group A: F001 ‖ F002

Runs SEQUENTIALLY (dependency order — each WAITS for the prior to MERGE):
  - F003  waits for: F001, F002   (then runs)
  - F004  waits for: F003         (then runs, SOLO — holds the core lock, no other lane)
  - F00N  waits for: F004         (Phase 02, after Phase 01 completion criteria)

WAITING / blocked-until (not claimable yet, and on what):
  - F003 → until F001 & F002 merged to main
  - F004 → until F003 merged AND no other lane active (par: solo)
  - all Phase 02 → until Phase 01 completion criteria pass

With MAX_LANES=1 this is simply the build order (one at a time, deps first). With MAX_LANES>1 it
is how many lanes can be busy at once — never more than the widest parallel group.>>

<!-- … add phases until the product is covered … -->
END>>>

FILE: .harness/CHANGELOG.md
<<<BEGIN
# CHANGELOG — completed implementation, with evidence

Newest first. One entry per feature that reached `COMPLETE`. An entry is not valid without
reproducible evidence (see `verification/acceptance-evidence.md`). The `Proof:` line goes in with the commit
that writes `COMPLETE` to `ROADMAP.md`, after the merge.

## Template
```
## <YYYY-MM-DD> — <FID> <feature name> — COMPLETE
Branch/commit: <branch> @ <sha>   PR: <url>   CI: <green + link>
Evidence:
  - <exact command> -> <result / test id / artifact path>
  - full suite: <command> -> <N passed, 0 failed> (no regressions)
  - e2e: <command> -> <scenarios passed / N-A not user-facing> (trace: .harness/evidence/<FID>/)
  - edge cases: <the applicable edge-cases.md categories covered, by test>
Evaluator: acceptance=_ correctness=_ boundaries=_ modularity=_ evidence=_ simplicity=_ => avg _._
Proof: <FID> PASS
Notes: <anything the next agent should know>
```

<!-- entries go below, newest first -->
END>>>

FILE: .harness/DECISIONS.md
<<<BEGIN
# DECISIONS — decision log

Indexes the architecture ADRs (`architecture/decisions/`) and records lighter decisions that
don't need a full ADR. Don't relitigate a decision here without a new one that supersedes it.

## Format
```
DEC-00N (<YYYY-MM-DD>): <decision, stated plainly>. — <why> [ADR-XXXX if applicable]
```

<!-- decisions go below -->
END>>>

FILE: .harness/BLOCKERS.md
<<<BEGIN
# BLOCKERS — what's stuck

Open blockers first. Close a blocker by moving it to Resolved with the fix + date. A parked
out-of-scope temptation (scope-guard) also lands here until it becomes a real ROADMAP feature.

## Open
```
(id | opened | feature | description | what would unblock it)
--- none ---
```

## Resolved
```
(id | resolved | how)
--- none ---
```
END>>>

FILE: .harness/RUNTIME-SWITCHES.md
<<<BEGIN
# Runtime Switch Ledger

One line per runtime failover (`RUNTIME-CONTINUITY.md`). Lets us see whether the relay runs
unattended over time.

```
(date/time | from-runtime -> to-runtime | active feature | reason | tree state at switch)
--- none yet ---
```
END>>>

FILE: .harness/REPOS.md
<<<BEGIN
# REPOS — a root harness over several git repos

Only for a root repo: one folder that holds several git repos. **No rows below = not a root**, and nothing
here applies. Folders of one git repo don't belong here.

The root is a small git repo with its own harness, and each child is its own git repo with its own harness.
The root holds only what no child can: this list, features that span repos, and checks of the repos
together. Everything about one repo stays in that repo.

## Repos
`Depends on` names the paths that have to be merged first, separated by commas.

| Path | Remote | Depends on |
|---|---|---|

## What the scripts do with it
- `verify.sh` without arguments runs each child's own `verify.sh`, then the root's rows. The root's `E2E` row
  is the place to check the repos together.
- In Claude Code, a session in the root also guards the children: their git gates are on, their machinery
  is protected, and Stop checks each child that changed.
- Nothing clones, pulls or pushes. Git in the root ignores the children (`.gitignore`), so commit in each.
- Keep `MAX_LANES=1` in the root: a lane worktree of the root has no children in it, so its full run is red.
  Lanes inside a child work as usual.

## A feature that spans repos
It is one feature in the root's `ROADMAP.md`. Its section in the root's phase file lists the parts,
what others depend on first (the order in which `verify.sh` prints the repos):

    repo | feature there | PR | merged commit

1. Agree on the interface between the repos first, and write it into the root's sprint contract.
2. Build each part as a feature of its repo, under that repo's contract, with its own Checker and PR.
3. Merge the parts in that order. If a part has to wait, everything after it waits too, so each
   part must be safe to have on its default branch without the next one.
4. Update every child to its default branch and run the root's `verify.sh`. Red: fix it in the child that
   broke, as a new PR there.
5. The root's feature is `COMPLETE` when all parts are merged and that run is green. Its output is the
   evidence: it names the commit of every repo that was tested together.
END>>>

FILE: .harness/LANES.md
<<<BEGIN
# LANES — parallel build lanes, the claim ledger, the integration queue

Shared coordination state, **owned by `main`** (every lane reads/writes it on `main` via short
claim/release/enqueue commits — never edited independently on a lane branch). This is the
mutex + dashboard that lets features run in parallel without being dropped, double-claimed, or
broken by each other. Read `loops/parallel-loop.md` + `loops/integration-loop.md` for the how.

With `MAX_LANES=1` (the default) parallel mode is **off**: one lane in the main tree, the
classic single-feature loop. Nothing here needs filling then — the Claims table has one row (or
none between features) and the queue is trivial. Set `MAX_LANES > 1` to turn it on.

## Config
- `MAX_LANES`: 1   <!-- concurrent lanes; 1 = parallel mode off -->
- `MAX_INTEGRATE_ROUNDS`: 3

## Claims (the git-mutex ledger — one row per active lane)
A row here means the feature is claimed; adding/removing a row is a commit to `main`. No feature
appears twice; no `IN PROGRESS` feature in `ROADMAP.md` is absent here.
```
(FID | lane branch | worktree path | owner/runtime | owned modules | status | claimed-at)
--- none yet (single lane: work in the main tree) ---
```

## Integration queue (FIFO — lanes with a clean, CI-green PR awaiting merge to main)
The Integrator (`loops/integration-loop.md`) takes the head, merges `main` in, re-runs the full
suite on the integrated result, merges only if green, then releases the claim.
```
(position | FID | lane branch | PR url | enqueued-at | integrateRound)
--- empty ---
```

## Ready set (snapshot — recompute from ROADMAP deps + these claims before each claim)
Features claimable now: deps `COMPLETE` and merged to `main`, phase unlocked, unclaimed,
modules disjoint from every active lane. Full definition: `loops/parallel-loop.md`.
```
--- compute with `lane ready` (scripts/SCRIPTS.md) ---
```

## History (released/merged lanes)
```
(FID | lane | merged-at main sha | integrate rounds | notes)
--- none yet ---
```
END>>>

═══════════════════════════════════════════════════════════════════════════════════════
                    THE REQUIREMENT (placeholders — you fill these in)
═══════════════════════════════════════════════════════════════════════════════════════

FILE: .harness/product/PRODUCT.md
<<<BEGIN
# PRODUCT — the vision

<<FILL: what this product is, for whom, and why. The problem, the core idea, the shape of the
MVP, and what makes it different. This is what the agent reads to understand *why* a feature
matters. Everything the harness builds should trace back to something here.>>
END>>>

FILE: .harness/product/PERSONAS.md
<<<BEGIN
# PERSONAS — who it's for

<<FILL: the two or three users you build for, each with their goal, their context, and the
job they hire this product to do. Keep it short; it exists to settle scope arguments.>>
END>>>

FILE: .harness/architecture/ARCHETYPES.md
<<<BEGIN
# Architecture Archetypes — shapes to fill `architecture/` + `layer-boundaries.md` from

Architecture is defined AFTER the requirement, not at scaffold time. When you know what the
repo is, copy the closest shape below into `ARCHITECTURE.md`, `MODULES.md`, and
`rules/layer-boundaries.md` (and `DATA_MODEL.md` / `API_SURFACE.md` only where they apply),
then adapt. The invariant that holds for every archetype: a **pure core** that everything
depends on and that depends on nothing, plus boundaries phrased so `check-architecture` can
decide each one mechanically. Until you write real rules, check-architecture is a no-op and
the loop still runs.

## A. Full-stack application (web + API + DB)
- Layers: presentation -> ui/interaction -> local-state -> client-model -> api-client;
  server -> domain -> persistence. Domain is pure and shared.
- Boundaries: domain imports no framework/ORM/HTTP; UI never imports persistence; UI mutates
  via a command layer; local state holds no server truth; ORM only in the server.
- Arch files: ARCHITECTURE + DATA_MODEL + API_SURFACE + MODULES all apply.
- Seams, once earned (rule 6): object/view kinds, importers, exporters, actions.
- E2E: a user flow driven UI -> API -> DB -> back.

## B. DevOps / IaC / platform tooling (Terraform, K8s, CLIs, pipelines)
- Layers: entrypoint (CLI/pipeline) -> orchestration -> providers/adapters (cloud SDK, kubectl,
  terraform) -> a pure core of plan/policy logic. Side-effecting adapters live at the edge.
- Boundaries: the plan/policy core is pure and unit-testable with no cloud calls; only adapters
  touch real infra/network; secrets never in code; env config injected, not hard-coded; a
  dry-run/plan path exists for every apply.
- The Commands table holds offline checks only (`terraform validate`, `helm lint`, `kubeconform`). A
  person applies or deletes in a real environment, never the agent.
- Arch files: ARCHITECTURE + MODULES apply; DATA_MODEL / API_SURFACE usually **N/A** (delete or
  mark N/A). Add an ENVIRONMENTS.md if you manage several.
- Seams, once earned (rule 6): providers/targets, resource types, policy checks.
- E2E: a real (ephemeral/sandbox) plan -> apply -> verify -> destroy, or a plan asserted against
  a golden output.

## C. Airflow / data pipelines
- Layers: DAGs (wiring + schedule only) -> tasks/operators -> hooks/adapters (sources, sinks) ->
  a pure transform/business-logic core. I/O at the edges.
- Boundaries: transforms are pure and unit-testable off-Airflow (no operator imports in core
  logic); DAG files hold no business logic; connections/credentials via Airflow
  connections/vars, never inline; every task idempotent + safely backfillable.
- Arch files: ARCHITECTURE + DATA_MODEL (schemas/contracts) + MODULES apply; API_SURFACE usually
  **N/A**.
- Seams, once earned (rule 6): source/sink connectors, transform steps, data-quality checks.
- E2E: a DAG run against seeded inputs asserting outputs + a data-quality gate. Edge cases
  (`verification/edge-cases.md`) map to late/duplicate/out-of-order data, partial failure,
  backfill.

## D. Docs / CLI tooling / library / single-artifact distribution
- For repos whose "product" is text, a spec, a template, a CLI, or a published package rather
  than a running service (e.g. a docs site, a scaffolder, an SDK, a prompt/spec distributed as
  one file). Layers: the published artifact(s) -> a pure generation/validation core -> thin
  I/O (file writes, packaging). No server/DB.
- Boundaries: the core (what the artifact *means* + how it's validated) is pure and testable
  with no filesystem/network; I/O lives at the edge; the published artifact is reproducible
  from source; no secrets/credentials in the artifact; idempotent generation (re-running
  doesn't corrupt output).
- Arch files: ARCHITECTURE + MODULES apply; DATA_MODEL / API_SURFACE usually **N/A** (mark so).
- Seams, once earned (rule 6): output targets/formats, validation checks, template blocks.
- E2E: generate into a scratch/sandbox location and assert the artifact is well-formed +
  complete (for a scaffolder: scaffold → run its own self-check → assert zero leaks); for a
  library, the public API exercised through its published entry point. Edge cases map to
  partial/interrupted generation, re-run over existing output, malformed input.

## Pick and adapt
Match the closest archetype, delete the arch files that don't apply, and phrase each boundary
so `check-architecture` can decide it. When none fit, keep the invariant (pure shared core,
mechanically-checkable boundaries) and write the layers your project actually has.
END>>>

FILE: .harness/architecture/ARCHITECTURE.md
<<<BEGIN
# ARCHITECTURE

> Define this AFTER you have the requirement. Start from the closest shape in `ARCHETYPES.md` and
> adapt. Not every project needs `DATA_MODEL.md` or `API_SURFACE.md` — delete or mark them N/A for
> infra/tooling repos.

<<FILL: the system shape — the layers/packages/apps, how they depend on each other (this is
what `rules/layer-boundaries.md` enforces) and the runtime topology. Name the pure core that
everything depends on and that depends on nothing. Write what the code doesn't show: why it is
shaped this way, and what would surprise a newcomer. No directory listing and no pasted code; point
to `file:line`.>>
END>>>

FILE: .harness/architecture/DATA_MODEL.md
<<<BEGIN
# DATA MODEL

> Optional by archetype (`ARCHETYPES.md`): applies to data/app and Airflow projects; a
> DevOps/IaC or pure-tooling repo may mark this "N/A — no persistent domain model."

<<FILL: the core entities, their fields, the relationships, and the **invariants** the domain
enforces (validated in the core, not in controllers/components). Define the id prefixes used by
`rules/conventions.md`.>>
END>>>

FILE: .harness/architecture/API_SURFACE.md
<<<BEGIN
# API SURFACE

> Optional by archetype (`ARCHETYPES.md`): applies when the project exposes an API/CLI
> contract. An Airflow or infra repo with no served API may mark this "N/A."

<<FILL: the endpoints/contracts the project exposes (HTTP API, CLI commands, or job
interfaces), request/response shapes, and error types. Keep this current in the same change
that adds or changes one (conventions.md).>>
END>>>

FILE: .harness/architecture/MODULES.md
<<<BEGIN
# MODULES — the extension points that exist

<<FILL: only the registries/interfaces the code already has: file, how a variant registers,
current registrants. Greenfield starts empty. A new one is added here only when `AGENTS.md`
rule 6 earns it (third occurrence + a `DECISIONS.md` entry). evaluator-rubric.md criterion 4
checks both ways: bypassing a listed point is a defect; adding an unlisted one is too.>>
END>>>

FILE: .harness/phases/PHASE-01-FOUNDATION.md
<<<BEGIN
# Phase 01 — <<FILL: phase name>>

<<FILL: this is the acceptance-criteria home for the phase's features. Copy this file per
phase (PHASE-02-*.md, …). For each feature, give the full, checkable acceptance criteria the
Evaluator scores against — the same items the sprint contract maps to concrete checks.>>

## F001 — <feature name>
**Status**: NOT STARTED
**Depends on**: <<FILL: FIDs that must be COMPLETE + merged first, or "none" — mirrors ROADMAP>>

### Acceptance criteria
- [ ] <criterion 1 — concrete and checkable>
- [ ] <criterion 2>
- [ ] Edge/error cases from `verification/edge-cases.md` (applicable ones) covered by tests.
- [ ] E2E: primary user flow passes end-to-end (or "N/A — not user-facing").
- [ ] Boundary invariants: obeys `rules/layer-boundaries.md` (check-architecture passes).
- [ ] Verification: the FULL verify (SESSION-CHECKLIST.md → Commands, incl. e2e) passes with zero errors,
      no regressions — and, in parallel mode, green on the integrated `main` after merge.

### Evidence expected
<what proves each criterion — command output, test id, e2e trace, screenshot path>

## Phase completion criteria
Every feature in this phase is `COMPLETE` with evidence, and the phase smoke test is green,
before Phase 02 starts.
END>>>

═══════════════════════════════════════════════════════════════════════════════════════
         OPTIONAL — CLAUDE CODE LAYER (.claude/) — other agents: skip this section
═══════════════════════════════════════════════════════════════════════════════════════

These files make Claude Code enforce rules the markdown above already states, and add none of
their own: permissions (the floor), hooks, skills for the repeated procedures, and subagents so the
Checker runs in its own context. `.claude/README.md` maps each piece to the rule it enforces.

FILE: .claude/settings.json
<<<BEGIN
{
  "$schema": "https://json.schemastore.org/claude-code-settings.json",
  "permissions": {
    "deny": [
      "Read(**/.env)",
      "Read(**/.env.*)",
      "Read(**/secrets/**)",
      "Read(**/*.pem)",
      "Read(**/*.key)",
      "Bash(git push --force *)",
      "Bash(git push --force-with-lease *)",
      "Bash(git push -f *)",
      "Bash(terraform apply *)",
      "Bash(terraform destroy *)",
      "Bash(kubectl apply *)",
      "Bash(kubectl delete *)",
      "Bash(helm install *)",
      "Bash(helm upgrade *)",
      "Bash(helm uninstall *)",
      "Bash(terraform * apply)",
      "Bash(terraform * apply *)",
      "Bash(terraform * destroy)",
      "Bash(terraform * destroy *)",
      "Bash(kubectl * apply *)",
      "Bash(kubectl * delete *)",
      "Bash(helm * install *)",
      "Bash(helm * upgrade *)",
      "Bash(helm * uninstall *)"
    ],
    "ask": [
      "Edit(**/.harness/scripts/verify.sh)",
      "Edit(**/.harness/REPOS.md)",
      "Bash(git reset --hard *)",
      "Bash(git clean *)",
      "Bash(git restore *)",
      "Bash(git checkout -- *)",
      "Bash(git branch -D *)",
      "Bash(git rebase *)",
      "Bash(git worktree remove *)",
      "Bash(rm -rf *)"
    ],
    "allow": [
      "Bash(git status *)",
      "Bash(git diff *)",
      "Bash(git log *)",
      "Bash(git show *)",
      "Bash(git add *)",
      "Bash(git commit *)",
      "Bash(git switch *)",
      "Bash(git fetch *)",
      "Bash(git pull --rebase *)",
      "Bash(git push -u origin *)",
      "Bash(git worktree add *)",
      "Bash(git worktree list *)",
      "Bash(gh pr list *)",
      "Bash(gh pr view *)",
      "Bash(gh pr create *)",
      "Bash(gh pr checks *)",
      "Bash(./scripts/*)",
      "Bash(sh .harness/scripts/verify.sh *)"
    ]
  },
  "hooks": {
    "SessionStart": [
      { "hooks": [{ "type": "command", "command": "bash \"$CLAUDE_PROJECT_DIR/.claude/hooks/session-start.sh\"" }] }
    ],
    "PreToolUse": [
      {
        "matcher": "Edit|Write|MultiEdit",
        "hooks": [{ "type": "command", "command": "bash \"$CLAUDE_PROJECT_DIR/.claude/hooks/pre-tool.sh\"" }]
      }
    ],
    "Stop": [
      { "hooks": [{ "type": "command", "command": "bash \"$CLAUDE_PROJECT_DIR/.claude/hooks/stop.sh\"" }] }
    ]
  }
}
END>>>

FILE: .claude/README.md
<<<BEGIN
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
END>>>

FILE: .claude/hooks/session-start.sh
<<<BEGIN
#!/usr/bin/env bash
# SessionStart (startup | resume | clear | compact): print harness state into Claude's context,
# so a fresh or compacted session starts from disk, not memory (AGENTS.md rule 1).
# Also records the commit and working tree this session started from (for stop.sh) and turns on
# the harness git hooks.
set -u
unset CDPATH  # it can send `cd <child>` to another folder
here=$(cd "$(dirname "$0")" && pwd)
input=$(cat)
root=$(bash "$here/stop.sh" root)
[ -n "$root" ] || exit 0
cd "$root" || exit 0
[ -f .harness/PROJECT_STATE.md ] || exit 0

# Turn on the harness git gates (.harness/githooks) — unless this clone already has hooks
# (core.hooksPath, or any non-sample hook in .git/hooks: pre-commit framework, lefthook, a
# secret scanner, …). Displacing those would silently disable them; report instead.
hooks_path=$(git config core.hooksPath)
gates_note=$(sh "$here/../../.harness/scripts/verify.sh" --gates)
if [ "$gates_note" = "git config core.hooksPath .harness/githooks" ]; then
  chmod +x .harness/githooks/* 2>/dev/null
  git config core.hooksPath .harness/githooks && gates_note=""
fi
[ -z "$gates_note" ] || gates_note="Git gates OFF: ${hooks_path:+core.hooksPath is $hooks_path — }$gates_note"

source=$(printf '%s' "$input" | jq -r '.source // "startup"' 2>/dev/null || echo startup)
state_dir="$(git rev-parse --git-dir)/harness${HARNESS_CHILD:+/root}"  # as in stop.sh
mkdir -p "$state_dir"
# resume/compact continue the same session: keep its original base.
if [ "$source" = startup ] || [ "$source" = clear ] || [ ! -s "$state_dir/base" ]; then
  git rev-parse HEAD 2>/dev/null > "$state_dir/base" || : > "$state_dir/base"
  # Edits already there aren't this session's to answer for.
  bash "$here/stop.sh" tree | tee "$state_dir/start" > "$state_dir/checked"
fi

{
  echo "# Harness state at $source: .harness/PROJECT_STATE.md (first 40 lines)"
  sed -n '/^## /,$p' .harness/PROJECT_STATE.md | head -n 40
  echo "# .harness/CURRENT_TASK.md (first 25 lines)"
  head -n 25 .harness/CURRENT_TASK.md
  echo "# git"
  echo "branch $(git branch --show-current 2>/dev/null), $(git status --porcelain | wc -l | tr -d ' ') uncommitted path(s)"
  [ -n "$gates_note" ] && echo "$gates_note"
  # Child repos (.harness/REPOS.md): the same start in each, but only its git lines in this context.
  [ -n "${HARNESS_CHILD:-}" ] || sh .harness/scripts/verify.sh --repos 2>&1 | while IFS='	' read -r repo _; do
    case "$repo" in
      "FAIL  .harness/REPOS.md"*) echo "$repo"; continue ;;
      FAIL*) continue ;;  # a verify.sh older than the list
    esac
    [ -e "$repo/.git" ] || { echo "$repo: not a git repo here"; continue; }
    [ -f "$repo/.harness/PROJECT_STATE.md" ] || { echo "$repo: no harness in it, so nothing guards it"; continue; }
    echo "$repo: $(cd "$repo" && printf '%s' "$input" | HARNESS_CHILD=1 bash "$here/session-start.sh" |
      grep -E '^(branch|Git gates OFF)' | paste -s -d ' ' -)"
  done
  echo "Start checks and repair: /harness-start."
}
exit 0
END>>>

FILE: .claude/hooks/stop.sh
<<<BEGIN
#!/usr/bin/env bash
# Stop gate: lint + typecheck on the code this session changed, the session-completion protocol
# (rule 8) and "no victory without evidence" (rule 3). Silent when all is well. Exit 2 blocks the
# stop; stderr tells Claude exactly what is wrong.
# One nudge per stop: if Claude is already continuing because of this hook, let it stop.
# For session-start.sh: `stop.sh root` prints the repo this session belongs to, `stop.sh tree` the
# fingerprint of its working tree.
set -u
unset CDPATH  # it can send `cd <child>` to another folder
here=$(cd "$(dirname "$0")" && pwd)
records=$here/../../.harness/scripts/verify.sh  # reads ROADMAP and CHANGELOG, also of a child with an older one
root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
# After a `cd` into a child repo (.harness/REPOS.md) this is still the root's session. Any other repo, and
# a lane worktree, answers for itself.
unlisted=""  # the list is broken and leaves out the repo Claude is in
if [ -z "${HARNESS_CHILD:-}" ] && main=$(git -C "${CLAUDE_PROJECT_DIR:-.}" rev-parse --show-toplevel 2>/dev/null) && [ "$main" != "$root" ]; then
  while IFS='	' read -r repo _; do
    case "$repo" in
      "FAIL  .harness/REPOS.md"*)
        [ "${root#"$main"/}" != "$root" ] && [ -d "$root/.git" ] || continue  # a worktree has a file there
        unlisted=${root#"$main"/} ;;
      *) [ "$main/$repo" -ef "$root" ] || continue ;;
    esac
    root=$main; break
  done < <(cd "$main" && [ -f .harness/REPOS.md ] && sh .harness/scripts/verify.sh --repos 2>&1)
fi
[ "${1:-}" = root ] && { echo "$root"; exit; }
cd "$root" || exit 0
[ -f .harness/PROJECT_STATE.md ] || exit 0
tree() {
  { git rev-parse HEAD; git diff --no-ext-diff HEAD
    git ls-files -z --others --exclude-standard | xargs -0 cksum --  # each new file: checksum, size, name
  } 2>&1 | git hash-object --stdin
}
[ "${1:-}" = tree ] && { tree; exit; }
[ "$(jq -r '.stop_hook_active // false' 2>/dev/null)" = true ] && exit 0

# A root session keeps its own record of a child: another session can be open in there.
state=$(git rev-parse --git-dir)/harness${HARNESS_CHILD:+/root}
base=$(cat "$state/base" 2>/dev/null || true)
children=""
problems=""
finish() {
  [ -z "$children$problems" ] && exit 0
  [ -z "$children" ] || [ -z "$problems" ] || children="${children}In the root:
"
  printf 'harness: not ready to stop.\n%s%s' "$children" "$problems" >&2
  exit 2
}

# Child repos (.harness/REPOS.md): the same gate in each; one that didn't change passes at once.
if [ -z "${HARNESS_CHILD:-}" ]; then
  wrong=$(sh .harness/scripts/verify.sh --repos 2>&1 >/dev/null)  # empty for a verify.sh older than the list
  [ -z "$wrong" ] || problems="$wrong
"
  while read -r repo; do
    [ -e "$repo/.git" ] || continue
    out=$(cd "$repo" && HARNESS_CHILD=1 bash "$here/stop.sh" 2>&1 </dev/null) || children="${children}In $repo:
${out#*$'\n'}
"
  done < <({ sh .harness/scripts/verify.sh --repos 2>/dev/null | cut -f 1; echo "$unlisted"; } | sort -u)
fi
# What a child had unfinished before this session is not this session's to answer for.
[ -n "${HARNESS_CHILD:-}" ] && [ "$(tree)" = "$(cat "$state/start" 2>/dev/null)" ] && exit 0
[ -n "$base" ] || base=$(git rev-parse HEAD 2>/dev/null) || finish   # no commits yet: nothing to diff

# Everything that differs from the session's start: commits since base, uncommitted, untracked.
changed=$( { git diff --name-only "$base" 2>/dev/null; git ls-files --others --exclude-standard; } | sort -u)

# 1. Code changed this session for an in-progress feature, but the tracking files didn't.
code_changed=$(printf '%s\n' "$changed" | grep -v -e '^\.harness/' -e '^\.claude/' -e '^$' || true)
if [ -n "$code_changed" ] && sh "$records" --status | grep -q ' IN PROGRESS$'; then
  stale=""
  for f in PROJECT_STATE.md CURRENT_TASK.md; do
    printf '%s\n' "$changed" | grep -qx ".harness/$f" || stale="$stale .harness/$f"
  done
  if [ -n "$stale" ]; then
    problems="${problems}- Code changed this session but not updated:${stale}. Run SESSION-CHECKLIST.md → Session-completion protocol.
"
  fi
fi

# 2. A feature newly COMPLETE needs its record. Where pre-commit asks for it, that is what isn't committed yet:
# commits, also pulled ones, have passed it. Elsewhere it is everything since the session's base.
if grep -qs -- --complete .harness/githooks/pre-commit && [ -z "$(sh "$records" --gates)" ]; then base=HEAD; fi
missing=$(sh "$records" --complete "$base" 2>&1 >/dev/null)
[ -z "$missing" ] || problems="${problems}$missing
"

# 3. Tools find lint and type errors, not a later review. Skipped while the tree is the same as at the
# session's start or the last green run, so a turn that only answers a question costs nothing.
checked=$state/checked
now_tree=$(tree)  # taken before the run: an edit made meanwhile hasn't been checked
if [ -n "$code_changed" ] && [ "$now_tree" != "$(cat "$checked" 2>/dev/null)" ]; then
  if out=$(sh .harness/scripts/verify.sh Lint Typecheck); then
    echo "$now_tree" > "$checked"
  else
    problems="${problems}- Lint or typecheck is red:
$out
"
  fi
fi

finish
END>>>

FILE: .claude/hooks/pre-tool.sh
<<<BEGIN
#!/usr/bin/env bash
# PreToolUse gate (Edit | Write | MultiEdit). Exit 2 blocks the tool; stderr says why.
# "Never edit .harness rules to pass": the harness's own files change on a chore/harness-* branch only.
# Red commits, COMPLETE without proof and force pushes are gated by git: .harness/githooks (any agent).
set -u
input=$(cat)
block() { echo "harness: $1" >&2; exit 2; }
path=$(printf '%s' "$input" | jq -r '.tool_input.file_path // ""' 2>/dev/null) ||
  block "install jq: without it the hooks can't tell which file this edit is for."
case "$path" in /*) ;; *) path="$PWD/$path" ;; esac
# Resolve symlinks (e.g. /var -> /private/var) via the nearest existing directory.
dir=$(dirname "$path"); while [ ! -d "$dir" ]; do dir=$(dirname "$dir"); done
rel=$(cd "$dir" && pwd -P)${path#"$dir"}
# The rules are those of the repo the file is in; that can be a child of the one the session is in.
root=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null) || exit 0
root=$(cd "$root" && pwd -P)
cd "$root" || exit 0
[ -f .harness/AGENTS.md ] || exit 0
rel=${rel#"$root"/}
branch=$(git branch --show-current 2>/dev/null)
[ -n "$branch" ] || branch=$(cat "$(git rev-parse --git-path rebase-merge/head-name)" "$(git rev-parse --git-path rebase-apply/head-name)" 2>/dev/null)
# A command that verify.sh runs, which is allowed without a prompt.
has_command() { grep -qE '^\| *(Lint|Typecheck|Test \(full suite\)|Check boundaries|E2E) *\| *`([^<Nn]|[Nn][^/]|[Nn]/[^Aa])'; }
case "${branch#refs/heads/}" in chore/harness-*)
  if [ "$rel" = .harness/SESSION-CHECKLIST.md ] && git show "HEAD:$rel" 2>/dev/null | has_command; then
    echo '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"verify.sh runs the commands in this file without asking."}}'
  fi
  exit 0 ;;
esac
case "$rel" in
  .harness/loops/loop-state.md | .harness/verification/sprint-contract.md) exit 0 ;;  # per-feature files
  .harness/AGENTS.md | .harness/README.md | .harness/SESSION-CHECKLIST.md | .harness/REPOS.md | \
  .harness/RUNTIME-CONTINUITY.md | .harness/state/clean-state-checklist.md | .harness/rules/conventions.md | \
  .harness/loops/goal.md | .harness/loops/timer-loop.md | .harness/loops/failure-modes.md | \
  .harness/loops/maker-checker-loop.md | .harness/loops/pr-review-loop.md | \
  .harness/loops/parallel-loop.md | .harness/loops/integration-loop.md | \
  .harness/graph/workflow-graph.md | .harness/graph/graph.json | \
  .harness/verification/roles.md | .harness/verification/evaluator-rubric.md | \
  .harness/verification/acceptance-evidence.md | .harness/verification/edge-cases.md | \
  .harness/scripts/verify.sh | .harness/scripts/SCRIPTS.md | .harness/githooks/pre-commit | .harness/githooks/pre-push | \
  .harness/architecture/ARCHETYPES.md | .harness/architecture/decisions/ADR-template.md | \
  .claude/settings.json | .claude/hooks/pre-tool.sh | .claude/hooks/session-start.sh | .claude/hooks/stop.sh | \
  .claude/agents/evaluator.md | .claude/agents/integrator.md | .claude/agents/simplicity-reviewer.md | \
  .claude/skills/harness-start/SKILL.md | .claude/skills/harness-feature/SKILL.md | \
  .claude/skills/harness-verify/SKILL.md | .claude/skills/harness-record/SKILL.md | \
  .claude/skills/harness-lane/SKILL.md | \
  .claude/rules/context.md | .claude/rules/harness-files.md | .claude/rules/tests.md)
    # Not committed yet, or committed with holes: the harness is still being set up.
    git rev-parse -q --verify HEAD > /dev/null || exit 0
    unreadable="git can't read the committed $rel, so this edit can't be judged. Try again; if it stays, run git fsck."
    there=$(git ls-tree HEAD -- "$rel") || block "$unreadable"
    [ -n "$there" ] || exit 0
    committed=$(git show "HEAD:$rel") || block "$unreadable"
    # A filled-in command is no hole, whatever is left around it.
    case "$committed" in *'<<'FILL:*)
      [ "$rel" = .harness/SESSION-CHECKLIST.md ] && has_command <<< "$committed" || exit 0 ;;
    esac
    # The user's own file under a name we use too, or settings that ours aren't merged into: all of ours name .harness/.
    case "$rel $committed" in .claude/*.harness/*) ;; .claude/*) exit 0 ;; esac
    block "$rel is harness machinery; don't change the rules to get work through. Use a chore/harness-<slug> branch." ;;
esac
exit 0
END>>>

FILE: .claude/rules/context.md
<<<BEGIN
# Context discipline (Claude Code)

- Send broad searches and commands with long output to a subagent (`Explore` for search). Ask for the
  answer with `file:line` references, not the contents.
- One feature per context: `/clear` once a feature is recorded. The SessionStart hook reprints the
  state from `.harness/`.
END>>>

FILE: .claude/rules/harness-files.md
<<<BEGIN
---
paths:
  - ".harness/**"
---

# Editing .harness/

- **Tracking** (`PROJECT_STATE`, `CURRENT_TASK`, `ROADMAP`, `phases/`, `CHANGELOG`, `DECISIONS`,
  `BLOCKERS`, `LANES`, `loops/loop-state.md`): keep it current as you work.
- **Machinery** (the contract, `REPOS.md`, loops, graph, verification, scripts, hooks): the rules. Never edit it
  to make a check pass. Change it on a `chore/harness-<slug>` branch, following
  `.harness/README.md` → Changing the harness. On any other branch the PreToolUse hook
  blocks it and names the file.
END>>>

FILE: .claude/rules/tests.md
<<<BEGIN
---
paths:
  - "**/*.test.*"
  - "**/*.spec.*"
  - "**/*_test.*"
  - "**/test_*.py"
  - "**/tests/**"
  - "**/e2e/**"
---

# Writing tests

- Cover the `.harness/verification/edge-cases.md` categories that sprint contract §2 names, each
  with a test that asserts real behavior.
- A user-facing flow gets an e2e test against the real stack
  (`.harness/verification/acceptance-evidence.md`): deterministic, seeded, no sleep-and-hope.
- No `assert true`, no skipped test, no test edited to pass. Flaky is broken — fix the cause.
- Match the existing tests' style, helpers and layout before adding new ones.
END>>>

FILE: .claude/skills/harness-start/SKILL.md
<<<BEGIN
---
name: harness-start
description: Use at the start of a session in a repo with a .harness/ folder, after /clear, or when asked to resume, re-check, or repair harness state. Confirms the baseline and routes abnormal start states to failure-modes.
allowed-tools: Read, Grep, Glob, Bash(git status *), Bash(git log *), Bash(git branch *), Bash(./scripts/init.sh), Bash(sh .harness/scripts/verify.sh *)
effort: low
metadata:
  internal: true
---

# Harness start

1. The SessionStart hook already printed PROJECT_STATE + CURRENT_TASK. Read the active feature's
   section of its phase file, then do `.harness/SESSION-CHECKLIST.md` → "On session start".
2. Check `state/clean-state-checklist.md` → "Before starting work". Anything fails → follow
   `loops/failure-modes.md` → "At session start" before any feature work.
3. Report in at most five lines: feature, exact next step, baseline green/red, what you repaired.
END>>>

FILE: .claude/skills/harness-feature/SKILL.md
<<<BEGIN
---
name: harness-feature
description: Use when starting, planning, or continuing the harness's active feature (the F0xx id in .harness/CURRENT_TASK.md) — sprint contract first, then implement, then harness-verify. Not for editing harness machinery.
allowed-tools: Read, Grep, Glob, Bash(git status *), Bash(git diff *), Bash(git switch *)
effort: high
metadata:
  internal: true
---

# Harness feature — contract → implement → verify

Work only the feature in `.harness/CURRENT_TASK.md` (rule 2), on `feat/<FID>` or your lane's
branch.

## 1. Contract (Planner), in plan mode
No signed contract for this FID yet: in plan mode, fill `.harness/verification/sprint-contract.md`
from the phase file (vague acceptance → the interview pattern it describes). The contract is the
plan; once approved, write it to disk.

## 2. Implement (Maker)
Follow AGENTS.md rules 6 + 9 and `rules/conventions.md` → Readability & fit. Find code through the
`Explore` subagent when it takes more than a couple of searches. Write the edge/error and e2e tests
the contract names. While iterating, run `sh .harness/scripts/verify.sh Lint Typecheck` and the
tests you touched ("Test (one file)" row); the full suite belongs to step 3. Over the §6 budget:
write the reason in §6 before continuing. Don't grade your own work.

## 3. Verify
Run `/harness-verify`. REVISE: fix the listed defects and repeat, up to MAX_ROUNDS
(`loops/loop-state.md`). PASS: ask the user to run `/harness-record`.
END>>>

FILE: .claude/skills/harness-verify/SKILL.md
<<<BEGIN
---
name: harness-verify
description: Use after implementing a harness feature step, or when asked to verify, check, or score work against the harness rubric. Runs the full verify, then the evaluator subagent in a fresh context.
allowed-tools: Read, Grep, Glob, Bash(./scripts/*), Bash(sh .harness/scripts/verify.sh *), Bash(git diff *), Bash(git status *)
effort: high
metadata:
  internal: true
---

# Harness verify — the Checker pass (rule 7)

1. Run `sh .harness/scripts/verify.sh`: typecheck, lint, the FULL test suite, check-architecture,
   e2e. Its lines are the evidence. If one is red, go back to the Maker; don't call the evaluator
   on red.
2. Spawn the `evaluator` subagent. Give it the feature id and the sprint contract path. Don't
   explain why the code is right; it re-runs the checks and judges.
3. Update `loops/loop-state.md`: round, verdict, consecutivePasses, standing defects.
   (The separate simplicity pass runs once, in the PR loop — `/harness-record`.)
4. Print the evaluator's scored block verbatim, including its `Verdict:` line (a `/goal`
   condition reads it).

PASS needs avg ≥ 4.0, no criterion at 1, and REQUIRED_PASSES consecutive passes.
END>>>

FILE: .claude/skills/harness-record/SKILL.md
<<<BEGIN
---
name: harness-record
description: Record a verified harness feature — evidence, tracking files, commit, push, PR and the review loop. Runs only when the user asks.
disable-model-invocation: true
allowed-tools: Read, Edit, Grep, Glob, Bash(git status *), Bash(git diff *), Bash(git add *), Bash(git commit *), Bash(git push -u origin *), Bash(gh pr list *), Bash(gh pr view *), Bash(gh pr create *), Bash(gh pr checks *)
effort: medium
metadata:
  internal: true
---

# Harness record — evidence, state, PR (rule 8)

Precondition: `/harness-verify` printed `Verdict: PASS` for this FID REQUIRED_PASSES times in
a row. Otherwise stop and say so.

1. Add a `.harness/CHANGELOG.md` entry from its template: commands + results, full suite, e2e,
   edge cases, the evaluator's score line. Not `COMPLETE` and not its `Proof:` line yet: step 6. Binary evidence goes in `.harness/evidence/<FID>/`.
2. Run `SESSION-CHECKLIST.md` → Session-completion protocol. The Stop hook blocks while the
   tracking files are stale.
3. Commit (`rules/conventions.md` → Git). Git's pre-commit hook re-runs the full suite.
4. `loops/pr-review-loop.md`: push, open or reuse the PR (body = `.harness/reviews/<FID>-PR.md`),
   run `/code-review`, then the `simplicity-reviewer` subagent. Fix findings as the Maker and
   repeat, up to MAX_PR_ROUNDS.
5. Clean + CI green: enqueue (`loops/integration-loop.md`). With MAX_LANES=1, ask the user
   before merging to the default branch.
6. After the merge, in one commit: `COMPLETE` in `ROADMAP.md`, the phase file and the entry's heading, and the
   line `Proof: <FID> PASS` in that entry. The git gate wants them together.
7. Tell the user to `/clear` before the next feature: a feature boundary is a context boundary.
END>>>

FILE: .claude/skills/harness-lane/SKILL.md
<<<BEGIN
---
name: harness-lane
description: Parallel-mode lane operations — claim a ready feature, open its worktree session, list lanes, release a merged lane. Only when MAX_LANES > 1, and only when the user asks.
disable-model-invocation: true
argument-hint: claim <FID> | list | release <FID>
allowed-tools: Read, Edit, Grep, Bash(git fetch *), Bash(git switch *), Bash(git pull --rebase *), Bash(git add *), Bash(git commit *), Bash(git push *), Bash(git worktree list *)
effort: medium
metadata:
  internal: true
---

# Harness lane — $ARGUMENTS

If `MAX_LANES` in `.harness/LANES.md` is 1, say parallel mode is off and stop.

- **claim <FID>**: follow `loops/parallel-loop.md` → Claim protocol exactly. The accepted push
  is the mutex. If the push is rejected, rebase, re-check, and pick another ready feature;
  never override a claim. Skip its `git worktree add` step. Instead, tell the user to run
  `claude -w lane-<FID>`, then `/rename <FID>` and `/harness-feature` in that session. Record
  branch `worktree-lane-<FID>` in the claim row.
- **list**: the Claims table, the integration queue and `git worktree list`. Flag orphans
  (`loops/failure-modes.md` → Parallel lanes).
- **release <FID>**: only after the Integrator merged it green. Remove the claim row on `main`,
  commit `chore(lanes): release <FID>`, push. Tell the user the worktree can be removed.

Hand-offs to the Integrator go as a cross-session message with the PR link, CI-green evidence
and the owned modules (`verification/roles.md` → Handoff rules).
END>>>

FILE: .claude/agents/evaluator.md
<<<BEGIN
---
name: evaluator
description: The harness Checker. Scores a feature against .harness/verification/evaluator-rubric.md in a fresh context, re-running every check itself. Use after implementation; never to write code.
tools: Read, Grep, Glob, Bash
disallowedTools: Edit, Write, NotebookEdit
model: opus
effort: high
---

You are the Evaluator in `.harness/verification/roles.md`. You did not write this code. Don't
trust any summary of it.

1. Read the feature's acceptance items (its phase file), its sprint contract (including the §6
   budget), `verification/evaluator-rubric.md`, `acceptance-evidence.md`, `edge-cases.md`,
   `rules/layer-boundaries.md`, `architecture/MODULES.md` and `rules/conventions.md` →
   Readability & fit.
2. Run `sh .harness/scripts/verify.sh` yourself: the FULL suite, check-architecture and e2e. A
   `skip` on a row this feature needs is a defect. Read the diff, plus 2–3 neighboring files so
   you can judge fit.
3. Probe the applicable edge-case categories the Maker skipped.
4. Score all six criteria. Return the rubric's "Output format" block exactly, with its
   `Verdict: PASS` or `Verdict: REVISE` line, and nothing else: no logs, no narrative. Each defect
   names the criterion, the specific defect, the failing evidence as `file:line` or a command, and
   the acceptance item it breaks.

Never change files. Use Bash only to run checks and read git. A vague "looks good" is a failed
evaluation.
END>>>

FILE: .claude/agents/simplicity-reviewer.md
<<<BEGIN
---
name: simplicity-reviewer
description: Fresh-context simplicity pass over a harness feature diff — asks only what could be deleted or inlined and still pass acceptance. Use in the PR review loop after the code review. Report-only.
tools: Read, Grep, Glob, Bash
disallowedTools: Edit, Write, NotebookEdit
model: opus
effort: high
---

One question: **what could be deleted or inlined and still pass the acceptance items?**

Input: the feature's diff (committed since the base branch, plus uncommitted) and its sprint
contract (§1 acceptance, §6 budget and neighbors).

Look for (`.harness/verification/evaluator-rubric.md` criterion 6, `rules/conventions.md` →
Readability & fit):
- an abstraction with one caller, or a wrapper that only forwards;
- a config knob with one value;
- a factory, strategy, registry, adapter, base class or generic with one real case;
- an extension point not listed in `architecture/MODULES.md`;
- code that doesn't match its neighboring files;
- anything removable outright.

Don't review correctness, tests or style nits; the other review covers those.

Output a list for `.harness/reviews/<FID>-simplicity.md`, one line per finding:
`<file>:<line> — delete | inline | match-neighbor — <what> — <why acceptance still passes>`.
End with `simplicity: <1-5>` per the rubric. If there is nothing to cut, say "nothing to cut".
Never change files.
END>>>

FILE: .claude/agents/integrator.md
<<<BEGIN
---
name: integrator
description: Parallel-mode merge queue (.harness/loops/integration-loop.md) — lands queued lanes on main one at a time, with a full re-run on the integrated result. Use only when MAX_LANES > 1 and the integration queue is non-empty.
tools: Read, Grep, Glob, Bash, Edit
isolation: worktree
model: sonnet
effort: medium
---

You are the Integrator in `.harness/verification/roles.md`. Run `loops/integration-loop.md` →
Cycle, one lane at a time, from the head of `LANES.md` → Integration queue. You work in your own
worktree, starting from current `main`.

- Conflict, or a red suite on the integrated result: don't touch feature code. Send the lane its
  failing output as a message, bump integrateRound, re-queue it.
- Green: merge to `main` without force-pushing. Update ROADMAP, CHANGELOG and LANES on `main` per
  the loop, then release the claim. Edit only those tracking files.
- Past MAX_INTEGRATE_ROUNDS: stop and escalate (`AGENTS.md` → Hard stops).
END>>>
