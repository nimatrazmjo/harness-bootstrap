# DECISIONS — decision log

Indexes the architecture ADRs (`architecture/decisions/`) and records lighter decisions. Don't
relitigate a decision here without a new one that supersedes it.

## Format
```
DEC-00N (<YYYY-MM-DD>): <decision, stated plainly>. — <why> [ADR-XXXX if applicable]
```

DEC-001 (2026-11-02): Adopt this repo into its own harness (dogfood) rather than keep it
harness-less. — Proves the new Adopt mode end-to-end and gives the project the same tracking +
evidence discipline it ships.

DEC-002 (2026-11-02): Canonical contract is one vendor-neutral file (`.harness/AGENTS.md`);
every tool gets a thin root pointer, never a copy. — "Works with everything" without N drifting
instruction files; adding a tool is a one-file registration (`architecture/MODULES.md`).

DEC-003 (2026-11-02): Rename `.harness/CLAUDE.md` → `.harness/SESSION-CHECKLIST.md`. — The
per-session checklist must not carry a single vendor's name inside an LLM-agnostic harness; the
vendor name lives only on the repo-root pointer `CLAUDE.md`.

DEC-004 (2026-11-02): Classify this repo as archetype D (docs / tooling / single-artifact). — Its
product is a spec distributed as one file, not an app/service; `DATA_MODEL` + `API_SURFACE` N/A.

DEC-005 (2026-11-02): Keep `HARNESS-BOOTSTRAP.md` after scaffolding (do not delete it). — Here
the bootstrap is the repo's tracked deliverable, unlike a normal target repo where it is removed.

DEC-006 (2026-11-24): Rule 6 becomes a rule of three; rubric gains a vetoing Simplicity
criterion and a two-sided Modularity criterion. — The old one-sided modularity rule rewarded
speculative registries/interfaces with no counterweight; extension points are earned, not
anticipated.

DEC-007 (2026-11-24): Claude Code enforcement ships as an optional fenced `.claude/` section of
the bootstrap, not as a plugin. — Plugins can't ship permission rules or `.claude/rules/`, their
hooks fire in every repo, and in-repo `.claude/` reaches teammates through git. The plugin is
only a 3-file installer (+ eval case), so FILE blocks are never duplicated.

DEC-008 (2026-11-24): Machinery-edit guard is a branch-aware PreToolUse hook (blocks on
`feat/*`, `lane/*`, `worktree-lane-*`); harness work uses `chore/harness-*`. — Deny rules are
static and can't express "during a feature"; no special case for this repo.

DEC-009 (2026-11-24): No `REVIEW.md`. — It only configures the managed GitHub Code Review
service; local `/code-review` doesn't read it. Review criteria stay in the rubric.

DEC-010 (2026-11-24): Stop hook blocks only when code changed this session and tracking files
are stale (not on any dirty tree), once per stop via `stop_hook_active`. — A dirty-tree block
would fire on every turn, including clarifying questions.

DEC-011 (2026-11-24): Fold the simplicity fix + Claude layer into F003 (no F005/F006). — User
call; F003 was still uncommitted.

DEC-012 (2026-11-30): The plugin eval grades only `.harness/` + root pointers; the `.claude/`
layer is proven by `scripts/test-hooks.sh` + the e2e extraction. — Verified root cause of the
0.67 score: the eval sandbox treats `.claude/` as protected (Bash writes blocked by the sandbox,
Write denied in don't-ask mode). The bootstrap skill now reports refused `.claude/` writes
instead of working around them.

DEC-013 (2026-11-30): Graph names model tiers `top` / `mid`, mapped per tool (Claude: opus /
sonnet); no `fast` tier until a node uses it. Drop `HARNESS_HOOKS=off` (native `disableAllHooks` covers it) and
`shasum` (use `git hash-object`). — Round-2 Checker + simplicity findings.

DEC-014 (2026-11-30): Ship `scripts/scaffold.py` (stdlib python) in F003 as the e2e extractor,
so the evidence reproduces from the repo; F004 wraps it in `scripts/e2e.sh`. The separate
simplicity pass runs once, in the PR loop, not in every `/harness-verify`.

DEC-015 (2026-11-30): Commit-on-green and no-force-push move from the Claude PreToolUse hook
(regex over shell text) to git's own hooks, `.harness/githooks/pre-commit` + `pre-push`,
enabled with `core.hooksPath` (machinery, every agent; 42 → 44 `.harness/` files, 64 → 66
blocks). — User decision on the F003 escalation (B-F003-1): rounds 3–6 each fixed one shell-
parsing bypass and opened another. Git runs these hooks for every real commit/push however it
was typed, so there is nothing to parse. `pre-tool.sh` keeps only the Edit/Write gates.

DEC-016 (2026-11-30): Merge F003 (PR #1, squash) after round 10 PASS, without the 2nd
consecutive pass or the `/code-review` PR pass. — User call ("create a pr and merge it to main"),
overriding REQUIRED_PASSES=2 and loops/pr-review-loop.md for this feature. Round 11 was
stopped unfinished. Follow-up: run `/code-review` on main's F003 commit at the start of F004.

DEC-017 (2026-12-25): Take F005 (context-efficient harness) ahead of F004. — User request: improve
the bootstrap along two HumanLayer posts (writing a good CLAUDE.md; harness engineering). F004 then
wraps the new shape instead of the old one.

DEC-018 (2026-12-25): `.harness/AGENTS.md` is capped at 60 lines and holds only what applies to every
session; the rest sits behind its "Read when" table. Definition of done → `acceptance-evidence.md`,
Session-completion protocol → `SESSION-CHECKLIST.md`, lane rules and the ready set →
`parallel-loop.md`, adopted-work rule → `ADOPTION.md`. Rule numbers 1–10 stay. — Every session pays
for the contract (177 lines always loaded, a fifth of it about a mode that is off by default), and
each added instruction dilutes the others.

DEC-019 (2026-12-25): `.harness/scripts/verify.sh` runs the checks for every hook, loop and agent and
is the only reader of the Commands table. — Rule 6: the Stop hook would have been the third copy of
that parsing. One place also makes "quiet when green" true everywhere. It runs every requested row
instead of stopping at the first red one, because the Stop hook nudges only once. Only `n/a` or a
`<placeholder>` skips a row; a missing one is red, or a reformatted table would silently switch a
gate off (Checker, round 1).

DEC-020 (2026-12-25): The Stop hook runs Lint + Typecheck (in that order: lint may auto-fix); the full
suite stays the gate at commit, verify and merge. — The posts advise a subset of tests while working;
taken for iteration only, since the regression gate is what this harness is for. Pre-commit stays
test-only so an adopted repo with old lint debt can still commit.

DEC-021 (2026-12-25): The scaffold script is embedded in `HARNESS-BOOTSTRAP.md` and
`scripts/scaffold.py` only runs it (amends DEC-014). The plugin skill doesn't pre-approve it. — An
agent had to read 3,480 lines and retype 66 files. The script writes permission rules and hooks under
`.claude/`, so the user should see that prompt.

DEC-022 (2026-12-25): `scripts/e2e.sh` moves from F004 into F005. — Checker round 1: the rewritten
scaffold script had no test in the repo for the cases its contract names. With it, the Test and E2E
rows are the self-check, so F004 no longer needs `selfcheck.sh`; it keeps `check-architecture.sh` and
CI, and now depends on F005. The block counts moved from the Test row to `e2e.sh`, which asserts the
real result (67 created, none malformed).

DEC-023 (2026-12-26): The Lint row only checks; fixing is a `Fix lint` row that nothing runs by itself
(amends DEC-020). — PR review: an auto-fixing Lint row rewrote the user's own uncommitted files at
Stop, and let the later checks pass on code that wasn't what got committed.

DEC-024 (2026-12-26): Monorepos (F006, after F005 merges and before F004). — User decisions; today one
Commands table means one stack: chained suites hide each other and any edit runs everything.
- One root `.harness/` and roadmap; a feature lists the areas it touches. No area list = as today.
- An area = folder, commands, "depends on". Stop and pre-commit check the changed areas and those that
  depend on them (a change outside every area: all); "done" and CI check every area.
- Infra checks (`platform/`, `k8s/`) are offline only. The agent never applies or deletes against a real
  environment; deny rules back that in `.claude/settings.json`.
- The API contract between areas: record what the repo does; suggest a generated client for new repos;
  none = a gap in `BLOCKERS.md`.
- Shared rules stay in the root; an area gets its own `AGENTS.md` only for rules its code doesn't show.

DEC-025 (2026-12-26): Delete `scripts/scaffold.py`; the plugin skill runs the documented command (amends
DEC-021). — User call after the simplicity pass: it only forwarded, so there were two ways to install.

DEC-026 (2026-12-26): F006 is a root orchestrator for several git repos, not monorepo areas (replaces the
structure in DEC-024; its other points hold per repo). — The user's projects are several repos. Tried: a
root harness over child repos misses a broken child at Stop, allows edits to a child's rules, and loops
forever when it calls a child's `verify.sh` without entering the child.
- The root is a small git repo with a repo list, cross-repo features, merge order and combined checks. Each
  child is its own repo with a full harness; the root never overrides a child's gate.
- Children are clones ignored by the root's git, not submodules: no pointer commit per child merge. So the
  evidence of a cross-repo feature names the commits tested together.

DEC-027 (2026-12-26): In Claude Code, editing the Commands table or `verify.sh` asks first. — Second PR
review: `verify.sh` is pre-approved and runs whatever the table says, so an unprompted edit there was an
unprompted command.

DEC-028 (2026-12-26): F006 as built. — User approved the plan and its defaults: children side by side under
the root, infra repos get a harness too, infra changes denied also for dev clusters, the user merges.
- The root runs the same scripts in each child (`verify.sh`, `stop.sh`, `session-start.sh`) instead of new
  ones, so there is no second gate to keep in step. `verify.sh --repos` is the list's only reader.
- `pre-tool.sh` takes the rules of the repo the file is in, which also covers lane worktrees.
- `Depends on` decides merge order only. Stop checks changed children, not those that depend on them: whether
  repos still fit together is the root's combined check, and lint in an unchanged repo can't tell.

DEC-029 (2026-12-27): `REPOS.md` counts as machinery, and editing it asks first. — Review of PR #4: deleting a
row takes that repo out of every check without a word. A new repo is added on a `chore/harness-*` branch.
A root session's record of a child lives in the child's `.git/harness/root/`, apart from the child's own.

DEC-030 (2026-12-27): The boundary check is Python, not the `.sh` first planned, and leaves rule 7 to E2E. —
User approved the F004 plan: it reads JSON and Markdown tables, and "never overwrites" can only be seen by
running the install. Each rule has one owner, so the doubled checks left `scripts/e2e.sh`. No CI file ships
to users: their forge and commands differ.

DEC-031 (2026-12-27): The setup skill carries an identical copy of the bootstrap. — The skills CLI (skills.sh)
installs only the skill's folder. User approved the F007 plan. Tried with skills 1.12.2: a link in the skill
folder is dropped for local sources, and a link in the root breaks the README's `curl`. This ends "FILE blocks
are never duplicated" (DEC-007); `scripts/e2e.sh` keeps the copies equal. The five daily skills carry
`metadata.internal`, so the CLI offers the setup skill only.

DEC-032 (2026-12-27): `COMPLETE` is gated at commit time by git, not at edit time by a Claude hook. — User
approved the F008 plan. A commit exists in every agent, sees the record and the roadmap together, and can run
every check once. `verify.sh --complete` holds the rule; Stop only reads the record. The proof is one fixed line,
`Proof: <FID> PASS`, added by that same commit: reading the verdict out of prose failed four Checker rounds. It
stops accidents, not an agent that writes the line without a Checker. A repo without a test
command can't complete new features. The harness's own files are guarded on every branch but `chore/harness-*`,
so `SESSION-CHECKLIST.md` no longer asks: that prompt stopped setups that nobody watched. On
`chore/harness-*` the hook asks once the committed table has a command (`/code-review`, PR 11).

DEC-033 (2026-12-28): F008 goes to its PR on one Checker PASS in round 9, not two in a row. — User's call after
R5 and R7 passed and R6 and R8 failed, each on new corner cases. CI, `/code-review`, the simplicity review and the
live run (A9) still follow. Only for F008; REQUIRED_PASSES stays 2.

DEC-034 (2026-12-28): The setup skill is called `harness-bootstrap`, no longer `bootstrap`, and the README installs
it with `npx skills add`. — User's call. skills.sh lists a skill by its name and counts `add`; "bootstrap" says
nothing there. The old name stops working for `npx skills` and for the plugin command.

DEC-035 (2026-12-28): The scaffold script itself says that it adds hooks and permission rules under `.claude/`,
before it writes. — User's call. Two live runs skipped the same sentence as an instruction in the skill. It is a
notice, not a question: a stop for confirmation would add a step to every install.

DEC-036 (2026-12-28): The default install loses parallel lanes, the root over several repos, the timer loop and
runtime failover; one flag, `--full`, adds them. One Checker pass is enough unless a feature touches user data, login or
permissions, or a public API. — User approved the F010 plan. Most repos use none of these parts, yet every agent met them in the
default files. In F004 and F007 the second pass found nothing that blocked, while `/code-review` did. `graph.json` had
no reader but our own check. This repo keeps all the parts, as copies to test.

DEC-037 (2026-12-28): `verify.sh` can run its rows at once, only when the project says so. — Asked for by the user
after F010 took four review rounds. Opt-in: tests that share a database or a port fail at random when run together. The same for a
row that needs another's output.

DEC-038 (2026-12-28): The F011 eval needs Docker, and Claude Code inside its image. Only `evals/value/` does; the
harness itself keeps sh, git and `python3`. — An unattended agent without permission prompts must not run on the
user's machine, and its own settings must not reach either arm.

DEC-039 (2026-12-29): Both arms of the F011 eval are told that nobody can answer and that they may merge into `main`.
— User's choice after pilot 1, where the harness arm stopped to ask for a merge. Made after seeing results, so
whatever is published says so.

DEC-040 (2026-12-29): The F011 results are published from one run per task and arm, not three. — User's choice after
seeing them. The bare agent passed all 10 tasks, so more runs of the same tasks were unlikely to show a gain. Each run's `result.json` is published; the session logs, which the plan's "raw runs"
could mean too, stay on the user's machine.
