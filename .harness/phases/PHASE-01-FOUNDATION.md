# Phase 01 — The Harness

Acceptance-criteria home for Phase 01. F001 / F002 are adopted (criteria recorded as met by the
baseline self-check); F003 is COMPLETE (PR #1); F005 is COMPLETE (PR #2, #3); F006 is COMPLETE
(PR #4); F004 is COMPLETE (PR #6).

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
- [x] Plugin installer (`.claude-plugin/`, `skills/harness-bootstrap/`, `evals/scaffold-smoke/`) passes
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
**Status**: COMPLETE
**Depends on**: F003
### Acceptance criteria
- [x] The contract every session loads is at most 60 lines, as shipped and as filled here, and holds
      only what applies to every session. The rest sits behind one "Read when" table.
- [x] One home per fact: parallel-mode rules only in the parallel docs; no copied next step, read
      order or definition of done; every pointer resolves.
- [x] `verify.sh` is the only reader of the Commands table and is quiet when green; a reformatted table
      can't switch a gate off. The Stop hook runs Lint + Typecheck after code changed, and says nothing
      unless they are red.
- [x] Fast checks and touched tests while iterating; the FULL suite stays the gate.
- [x] Style a tool can decide belongs to the linter; adopting a repo with red lint has an answer.
- [x] `.harness/README.md` says when something may be added to the harness, and at which level.
- [x] One command scaffolds and never overwrites; the agent reads only the part above the MACHINERY
      banner. `scripts/e2e.sh` proves the install, including re-runs, own files, refusals and bad input.
- [x] 51 files (67 with the Claude layer); README, self-check and this repo's copies agree.
### Evidence
`CHANGELOG.md` → F005.

## F006 — root orchestrator for several git repos
**Status**: COMPLETE
**Depends on**: F005
Design and reasons: DEC-026.
### Acceptance criteria
- [x] A root repo lists its child repos (path, "depends on"); children are plain clones the root's git
      ignores. A child works the same when cloned without the root.
- [x] The root's `verify.sh` runs each child's checks inside that child, one line per child, one red
      child doesn't hide another, and checks that call themselves stop with an error.
- [x] In a session started at the root, the Stop hook and the machinery-edit block cover the child repos.
- [x] A cross-repo feature links one feature and PR per child, in merge order. It is `COMPLETE` only when
      all are merged and the combined check passes; the evidence names each child's tested commit.
- [x] The root holds no copy of a child's state, rules or commands.
- [x] Setup finds the child repos, asks how the API contract between them is protected, and logs a gap if
      nothing protects it. Infra checks are offline only; apply and delete are denied.
- [x] A repo without children behaves as before.
- [x] `scripts/e2e.sh` proves it on a sample root with backend, frontend, platform and k8s repos.
### Evidence
`CHANGELOG.md` → F006.

## F004 — runnable automation + CI
**Status**: COMPLETE
**Depends on**: F006
### Acceptance criteria
- [x] `scripts/check-architecture.py` (`rules/layer-boundaries.md`, all but rule 7, which E2E proves) runs
      behind the Check boundaries row.
- [x] A CI workflow runs `verify.sh` on every PR and fails the build on any red row.
(The self-check and e2e scripts planned here came with F005: DEC-022.)
### Evidence
`CHANGELOG.md` → F004.

## Phase completion criteria
F001–F006 `COMPLETE` with evidence and `sh .harness/scripts/verify.sh` (the phase smoke test) green
before any Phase 02 starts.
