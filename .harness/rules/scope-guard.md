# Scope Guard

What is **off-limits right now**. The active phase is whatever `PROJECT_STATE.md` says. Building
ahead of it is a defect, not initiative.

## Current phase: Phase 01 — The Harness

### In scope (current phase only)
- **F006** — root orchestrator for several git repos. The active feature; plan it first:
  `verification/sprint-contract.md`.

### Off-limits until their phase (do NOT build now)
- **F004** — `scripts/check-architecture.sh` and a CI workflow gating PRs. After F006.
- Folders as areas inside one repo (monorepo): parked, `BLOCKERS.md`.
- Any new archetype, any tool pointer beyond the six, or parallel-mode enablement
  (`MAX_LANES>1`) — future features; add to `ROADMAP.md`, don't build now.

## Rules of the guard
1. Tempted outside the current phase? Note it in `BLOCKERS.md` or as a future `ROADMAP.md`
   feature; stay on the active feature.
2. No dependency unless the active feature needs it — and the artifact must stay dependency-free
   (`rules/layer-boundaries.md` rule 8).
3. Keep the file inventory stable. Don't build seams for later — they earn their own
   (`AGENTS.md` rule 6). Build only now.
4. Wrong scope? Propose an edit to this file + `ROADMAP.md`; record it in `DECISIONS.md`.
5. The next feature is the first one in `ROADMAP.md` whose `deps:` are all merged to `main`.
