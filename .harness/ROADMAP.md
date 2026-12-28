# ROADMAP

All features across all phases, with permanent ids and status. Source of truth for **scope**.
Statuses: `NOT STARTED` · `IN PROGRESS` · `BLOCKED` · `IN REVIEW` · `COMPLETE` · `DEPRECATED`.

**Progress**: 6 / 7 COMPLETE (86%)

> Reconstructed in **Adopt** mode from the existing repo (git history + current contents). F001
> and F002 were built before the harness wrapped this repo — they are `COMPLETE` with evidence
> "adopted (pre-harness); baseline self-check green" (`CHANGELOG.md`, `ADOPTION.md`). Changing
> either re-enters the full loop (`ADOPTION.md`).

## Scheduling notation
- **`deps:`** — features that must be `COMPLETE` and merged first.
- **`par:`** — parallel-group tag; `par: solo` = must run alone (touches the single core
  artifact). Parallel mode is OFF here (`MAX_LANES=1`), so this is just the build order.

## Phase 01 — The Harness
- [x] **F001** — one-file portable bootstrap: scaffolds `.harness/` (maker-checker / PR-review /
      timer / goal loops + failure modes, workflow graph + JSON twin, roles + rubric + evidence
      + e2e/edge battery, rules + script contracts, tracking system, runtime continuity) —
      `deps: none` · `par: solo` — `COMPLETE`   <!-- adopted: commit f538e2e -->
- [x] **F002** — opt-in parallel lanes + integration queue: git-native claim ledger (no dropped
      / double-claimed feature) + merge queue (no lane breaks another), `LANES.md` —
      `deps: F001` · `par: solo` — `COMPLETE`   <!-- adopted: commit 9728a23 -->
- [x] **F003** — existing-repo (Adopt) mode + LLM-agnostic entry points: two-mode bootstrap,
      six root pointer files → one neutral canonical contract, archetype D, dogfooded
      `.harness/` in this repo; plus the simplicity-bias fix (rule of three, rubric criterion 6)
      and the optional Claude Code enforcement layer + plugin installer (DEC-011) —
      `deps: F002` · `par: solo` — `COMPLETE`   <!-- PR #1, squash-merged -->
- [x] **F005** — context-efficient harness: contract ≤ 60 lines + read-when index, quiet `verify.sh`
      behind every gate, typecheck + lint on Stop, self-extracting scaffold —
      `deps: F003` · `par: solo` — `COMPLETE`   <!-- PR #2, squash-merged -->
- [x] **F006** — root orchestrator over several git repos, each with its own harness: repo list,
      cross-repo features, merge order, combined checks (DEC-026) —
      `deps: F005` · `par: solo` — `COMPLETE`   <!-- PR #4, squash-merged -->
- [x] **F004** — runnable automation + CI: `scripts/check-architecture.py` + a CI workflow gating PRs
      on `verify.sh` (its self-check and e2e scripts came with F005, DEC-022) —
      `deps: F006` · `par: -` — `COMPLETE`   <!-- PR #6, squash-merged -->

## Phase 02 — Distribution
- [ ] **F007** — install as a skill with `npx skills` (skills.sh): setup skill only, with its own copy of the
      bootstrap — `deps: F004` · `par: solo` — `IN REVIEW`

## Parallel plan (the explicit schedule)
Build order, one at a time (`MAX_LANES=1`): **F001 → F002 → F003 → F005 → F006 → F004 → F007**. Every feature
edits the single distributable (`HARNESS-BOOTSTRAP.md`), so each is inherently `par: solo` —
serialize them. Turn on parallel mode only if the artifact is ever split into independent
modules with disjoint files.
