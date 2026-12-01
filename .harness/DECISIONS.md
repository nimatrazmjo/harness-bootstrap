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
