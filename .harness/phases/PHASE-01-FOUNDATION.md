# Phase 01 — The Harness

Acceptance-criteria home for Phase 01. F001 / F002 are adopted (criteria recorded as met by the
baseline self-check); F003 is COMPLETE (PR #1); F005 is active (ahead of F004, DEC-017).

## F001 — one-file portable bootstrap
**Status**: COMPLETE (adopted — commit f538e2e)
**Depends on**: none
### Acceptance criteria
- [x] A single `HARNESS-BOOTSTRAP.md` scaffolds the full `.harness/` tree, delimiters balanced,
      no leaks.
- [x] Ships the loops, graph (+ JSON twin), verification discipline, rules, script contracts,
      tracking system, runtime continuity.
- [x] Self-check passes (file count, no leaks, valid JSON, FILL discipline).
### Evidence
Adopted: baseline self-check GREEN on the scaffolded tree (`ADOPTION.md`, `CHANGELOG.md`).

## F002 — opt-in parallel lanes + integration queue
**Status**: COMPLETE (adopted — commit 9728a23)
**Depends on**: F001
### Acceptance criteria
- [x] `LANES.md` claim ledger; a claim is a commit to `main` (git mutex); no feature dropped or
      double-claimed.
- [x] Integration queue merges lanes one at a time with a full re-run on the integrated main.
- [x] Ships OFF (`MAX_LANES=1`) — identical to the single-feature loop until turned on.
### Evidence
Adopted: present and self-consistent in the bootstrap; baseline self-check GREEN.

## F003 — existing-repo (Adopt) mode + LLM-agnostic entry points
**Status**: COMPLETE (PR #1)
**Depends on**: F002
### Acceptance criteria
- [x] Bootstrap detects Greenfield vs Adopt and documents both; the Adopt procedure reads the
      code and fills requirement / architecture / tracking from reality.
- [x] Canonical contract `.harness/AGENTS.md` is vendor-neutral; six root pointer files
      (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.github/copilot-instructions.md`,
      `.cursor/rules/harness.mdc`, `.windsurf/rules/harness.md`) each redirect to it, no copy.
- [x] `.harness/CLAUDE.md` renamed to `.harness/SESSION-CHECKLIST.md`; no Claude-only skill or
      CLI assumed in machinery.
- [x] Self-check updated to 50 files (66 with the Claude layer) + agnostic-wiring + Adopt +
      Claude-layer checks, and passes on this repo.
- [x] This repo dogfoods it: `.harness/` scaffolded and populated via Adopt mode.
- [x] **Simplicity bias fixed** (folded in 2026-11-24): rule 6 = rule of three; rubric
      criterion 4 two-sided + new criterion 6 Simplicity (veto); MODULES lists only existing
      seams; conventions "Readability & fit"; sprint contract §6 Budget & fit + interview
      pattern; cleanup-scanner reports speculative generality; PR loop has a separate
      fresh-context simplicity pass.
- [x] **Optional Claude Code layer** (folded in): 16 FILE blocks under `.claude/` in a fenced
      optional section (settings floor, 3 hooks, 3 path/always rules, 5 skills, 3 subagents);
      every hook runs and is covered by `scripts/test-hooks.sh`; native-feature footers in the
      goal/parallel/pr-review/timer loops; model/effort column in the graph; benchmark →
      `claude plugin eval`. Skipping the section still yields a complete 50-file harness.
- [x] Plugin installer (`.claude-plugin/`, `skills/bootstrap/`, `evals/scaffold-smoke/`) passes
      `claude plugin validate .`; curl path unchanged.
### Evidence
`CHANGELOG.md` → F003 (suite, lint, e2e, adopt e2e, malformed fixture, plugin validate/eval,
Checker rounds). Merged on the user's call after 1 of 2 required passes (DEC-016).
### Evidence expected
- `HARNESS-BOOTSTRAP.md` edits + extraction into this repo; self-check GREEN (recorded in
  `CHANGELOG.md` at completion).
- Edge cases (`verification/edge-cases.md`): existing root file present → append, not clobber;
  re-run idempotent; ambiguous/stub repo → greenfield; malformed FILE block → extractor skips.

## F005 — context-efficient harness
**Status**: IN PROGRESS
**Depends on**: F003
### Acceptance criteria
The check for each is in `verification/sprint-contract.md` §1 (A1–A11).
- [ ] The contract every session loads is at most 60 lines, as shipped and as filled here, and holds
      only what applies to every session. The rest sits behind one "Read when" table.
- [ ] One home per fact: parallel-mode rules only in the parallel docs; no copied next step, read
      order or definition of done; every pointer resolves.
- [ ] `verify.sh` is the only reader of the Commands table and is quiet when green; a reformatted table
      can't switch a gate off. The Stop hook runs Lint + Typecheck after code changed, and says nothing
      unless they are red.
- [ ] Fast checks and touched tests while iterating; the FULL suite stays the gate.
- [ ] Style a tool can decide belongs to the linter; adopting a repo with red lint has an answer.
- [ ] `.harness/README.md` says when something may be added to the harness, and at which level.
- [ ] One command scaffolds and never overwrites; the agent reads only the part above the MACHINERY
      banner. `scripts/e2e.sh` proves the install, including re-runs, own files, refusals and bad input.
- [ ] 51 files (67 with the Claude layer); README, self-check and this repo's copies agree.
### Evidence
`CHANGELOG.md` → F005.

## F004 — runnable automation + CI
**Status**: NOT STARTED
**Depends on**: F005
### Acceptance criteria
- [ ] `scripts/check-architecture.sh` (rules 1–9 of `rules/layer-boundaries.md`) runs behind the Check
      boundaries row.
- [ ] A CI workflow runs `verify.sh` on every PR and fails the build on any red row.
(The self-check and e2e scripts planned here came with F005: DEC-022.)

## Phase completion criteria
F001–F006 `COMPLETE` with evidence and `sh .harness/scripts/verify.sh` (the phase smoke test) green
before any Phase 02 starts.
