# Sprint Contract — F003: Adopt mode + LLM-agnostic entry points + simplicity fix + Claude layer

Feature: F003 — existing-repo (Adopt) mode + LLM-agnostic entry points, simplicity-bias fix,
optional Claude Code layer + plugin installer (DEC-011)
Phase: 01 — The Harness
Lane: single (`MAX_LANES=1`), branch `chore/harness-f003-upgrade`
Depends on: F002 (COMPLETE, merged)
Date: 2026-11-30 (written in round 3; the round-1 plan lived in the session plan file — the
round-2 Checker flagged the missing on-disk contract, so this records it retroactively)

> Per-feature copy of the template. Restore the blank template (`HARNESS-BOOTSTRAP.md` block)
> when F003 merges.

## 0. Lane ownership & parallel-safety
Single lane — N/A.

## 1. Scope & Acceptance Criteria
- [ ] Greenfield vs Adopt detection + Adopt procedure — `grep -n '## Mode\|## Adopt procedure' HARNESS-BOOTSTRAP.md`; this repo's `ADOPTION.md`.
- [ ] Vendor-neutral `.harness/AGENTS.md`; 6 root pointers redirect, no copied rules — e2e step "pointers ok"; pointers carry no read-order copy.
- [ ] `SESSION-CHECKLIST.md` replaces `.harness/CLAUDE.md` — FILE header present, no `.harness/CLAUDE.md` block.
- [ ] Self-check = 50 files (66 with `.claude/`) — suite command (66/66/66) + e2e "present 66/66".
- [ ] Dogfooded via Adopt — this repo's `.harness/`.
- [ ] Simplicity bias fixed (rule 6, rubric 4 two-sided + 6 veto, MODULES, Readability & fit, §6, cleanup-scanner, PR simplicity pass) — grep each in the bootstrap.
- [ ] Optional Claude layer: 16 blocks; every hook covered by `scripts/test-hooks.sh`; Native footers in goal/parallel/pr-review/timer loops; graph model/effort column; benchmark → `claude plugin eval`.
- [ ] Plugin: `claude plugin validate .` passes; `claude plugin eval .` scaffold-smoke passes; curl path unchanged.
- [ ] Boundary invariants: `rules/layer-boundaries.md` rules 1–8 (manual until F004).
- [ ] Edge/error cases from §2 covered.
- [ ] E2E: scaffold into a scratch repo, self-check there.
- [ ] No regressions: lint + full suite green.

## 2. Edge cases & failure paths
- Existing root entry file → append pointer, don't clobber — e2e: user `CLAUDE.md` kept, pointer appended.
- Idempotent re-run → e2e second run: created 0, skipped 66.
- Malformed FILE block (no `<<<BEGIN`, no `END>>>`) → skip + report by path — rule in Preconditions; e2e malformed fixture.
- Ambiguous / stub repo → treat as greenfield, say so in `ADOPTION.md` — documented in *Mode* (agent judgment; not mechanically testable).
- Git gates: real `git commit` red/green (plain, global options, subdir); real pushes — new
  branch, fast-forward, delete pass; `--force`, `+refspec`, `--force-with-lease` blocked.
  Claude hooks: wrapped ROADMAP items; no `.harness/` → no-op; `stop_hook_active` → stop
  allowed; COMPLETE + machinery edit gates — `scripts/test-hooks.sh`.
- `.claude/` write refused (protected path, non-interactive session) → skip + report — `skills/bootstrap/SKILL.md`; eval trace 2026-11-30.
- N/A: auth, concurrency, network, data volume — no runtime.

## 3. E2E scenario(s)
Extract every FILE block into an empty scratch git repo that already has a user `CLAUDE.md`;
run the self-check there (66 present, 0 leaks, JSON parses, 16 FILL files, pointers wired,
hook tests green); re-run (idempotent); extract a malformed fixture (skipped by path).

## 4. Plan
Round 1–2: bootstrap edits + `.claude/` layer + plugin (commit 6fc95ca). Round 3: fix the 8
Checker defects + simplicity cuts. Round 4: hook command parsing, in-repo extractor, content
eval graders, remaining prose cuts; then `/harness-verify`.

## 5. Out of scope
Runnable `selfcheck.sh` / `check-architecture.sh` / `e2e.sh` + CI → F004.

## 6. Budget & fit
- Expected diff: ~7 product files (`HARNESS-BOOTSTRAP.md`, `README.md`, `.claude-plugin/*`,
  `skills/bootstrap/`, `evals/`, `scripts/test-hooks.sh`, `scripts/scaffold.py` — the e2e
  extractor, so the evidence reproduces from the repo; F004 wraps it in `e2e.sh`) + the dogfooded mirror; bootstrap
  2483 (main) → ~3500. Actual after round 11: 3480 lines (+39%). Owned: the whole artifact
  (`par: solo`).
- Neighbors matched: existing FILE-block prose; hooks one POSIX-ish bash script per event;
  `test-hooks.sh` mirrors the self-check's grep/assert style.
- New dependency: `jq` (Claude layer only — parses hook JSON input). `shasum` dropped for
  `git hash-object`.
- Over budget? No.

## 7. Risks
Git gates off in a clone that never ran session-start / the precondition (`core.hooksPath`
unset) or bypassed with `--no-verify` (documented, must be recorded); plugin scaffold in a non-interactive session can't write `.claude/`.
