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
├── ADOPTION.md        # existing-repo discovery (stack, archetype, baseline, adopted vs verified)
├── phases/            # PHASE-01..N — feature defs + acceptance criteria
├── product/           # PRODUCT.md, PERSONAS.md (the vision)
├── architecture/      # ARCHITECTURE, DATA_MODEL, API_SURFACE, MODULES + decisions/ (ADRs)
├── rules/             # layer-boundaries, scope-guard, conventions
├── verification/      # roles, evaluator-rubric, sprint-contract, acceptance-evidence, edge-cases
├── loops/             # goal, maker-checker, pr-review, failure-modes + loop-state
├── graph/             # workflow-graph — the whole loop on one page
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

## Optional parts
Here only if the harness was set up with `--full`. To add them, download the bootstrap file again (setup deletes it) and run
the setup with `--full`, plus `--no-claude` if you used it before; it never
overwrites a file. Don't use one? Delete its files.

| File | Turns on | Then |
|---|---|---|
| `LANES.md` with `MAX_LANES` > 1 | several features at the same time, each in its own worktree | `loops/parallel-loop.md` before anything else; merges go through `loops/integration-loop.md` |
| `REPOS.md` with rows | one root harness over several git repos | read it; inside a child repo, that repo's own contract decides |
| `loops/timer-loop.md` | a scheduled health check | set up the schedule it describes |
| `RUNTIME-CONTINUITY.md` | another agent CLI takes over at a usage limit | read it when you get close to the limit |

`LANES.md` and `RUNTIME-SWITCHES.md` are tracking files; the others are machinery.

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
