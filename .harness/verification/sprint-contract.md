# Sprint Contract — F008: gates that can't be passed by accident

Feature: F008 — gates that hold
Phase: Phase 03 — Gates that hold, in any agent
Lane: single
Depends on: F007 (merged, PR #9)
Date: 2026-12-27
Status: approved by the user, 2026-12-27

Why: the reviews in `phases/PHASE-03-TRUST.md`. Each gap there marked "reproduced" gets a test that is red first.

## 1. Acceptance
- [ ] A1. **`COMPLETE` needs proof, in every agent.** When a commit makes a feature `COMPLETE` in `ROADMAP.md`,
      `pre-commit` runs every row and blocks unless: all are green, Test is a real command (not `n/a`), and the
      same commit adds the line `Proof: <FID> PASS` to `CHANGELOG.md` (user's choice after Checker round 4; it was
      `Evidence:` + `Verdict: PASS`). `Proof: <FID> ADOPTED` needs no Checker and only the usual
      Test row: adopting logs other red rows as debt. An older line
      never counts. The rule lives in `verify.sh --complete`; Stop uses its record check, without
      running the rows. The check at edit time in `pre-tool.sh` goes away. — `scripts/test-hooks.sh`
- [ ] A2. **Gates that are off are visible.** A full `verify.sh` prints `note  git gates are off here: <command>`
      when they aren't active, also for each child repo. Not red, and not in CI. — `scripts/test-hooks.sh`
- [ ] A3. **"Nothing checked" doesn't look like "all fine".** With every row unset, `verify.sh` ends with
      `note  nothing checks your code yet`. Adopt isn't done while Test is unset,
      unless the repo has no tests (then only adopted features can be `COMPLETE`, A1). — `scripts/e2e.sh`
- [ ] A4. **Adopt can fill in the commands.** The `ask` rule on `SESSION-CHECKLIST.md` goes; A5 guards the file
      once it is filled in and committed. — `scripts/e2e.sh`, one live run (A9)
- [ ] A5. **The machinery guard holds on every branch** except `chore/harness-*`. It covers only files we ship,
      never a user's own skill or agent, and not a file whose committed version is missing or still has a
      `<<FILL:` hole. Without `jq` it blocks and says to install it. — `scripts/test-hooks.sh`
- [ ] A6. **The log is the right one.** `verify.sh` names a log only if this run wrote it. With `.git` read-only it
      still gives the right result, without noise. Without a writable temp folder it says so. — `scripts/test-hooks.sh`
- [ ] A7. **One rule for the Checker.** Rubric: a missing e2e on a user-facing flow is a 1, not a 3. `roles.md`:
      the Checker is always a fresh context; no same-session exception. — reading, `grep`
- [ ] A8. **The `.claude/` warning comes first**: its own step before the command in `SKILL.md` and "How to use".
- [ ] A9. One live Claude Code run in an existing repo: warns first, fills the Commands table, ends with a green
      Test row. Needs the user's OK (about $1). — CHANGELOG
- [ ] No regressions: same 68 files, full `verify.sh` green, CI green on all three systems.

## 2. Edge cases & failure paths
- first commit after adopting: several features `COMPLETE` at once, all "adopted" -> A1
- `COMPLETE` in prose or a comment, or a wrapped roadmap item -> A1 (parses items, as Stop does today)
- only the phase file says `COMPLETE` -> not gated: `ROADMAP.md` is the source of truth for status
- the user's own hooks call ours, or hooksPath has another spelling -> A2 counts them as on, as today
- a child repo with an older `verify.sh` -> A2 stays quiet about it; Stop reads its record with the root's script
- N/A: `git commit --no-verify`: a deliberate bypass; branch protection on the server is the answer

## 3. E2E scenario
In a scratch repo: adopt, commit, mark F002 `COMPLETE` with a red suite, then green without a verdict, then with
one. Blocked, blocked, passes. Without the `.claude/` layer too.

## 4. Plan
1. Tests first, one per reproduced gap, all red.
2. `verify.sh`: log, notes, `--complete`. Then `pre-commit`, `stop.sh`, `pre-tool.sh`, `settings.json`.
3. Rubric, `roles.md`, Adopt steps, `SKILL.md`; the skill's copy; a decision (DEC-032).
4. Checker (one PASS in round 9, DEC-033), PR, `/code-review`, simplicity review, merge, A9.

## 5. Out of scope
- Codex files and `AGENTS.md` (F009); fewer files, one Checker pass, less Stop churn (F010); evals (F011).
- The `.env.example` and trailing-flag permission rules: read, not reproduced; logged in `BLOCKERS.md`.

## 6. Budget & fit
- Expected diff: about 12 files, 150 lines net without tests; the tests need about as many again (the gate has
  many ways to pass by accident); plus the skill's copy.
- New dependency: none. New options: `verify.sh --complete` (A1), `--status` and `--gates` so that Stop
  and SessionStart don't keep second copies of the same logic.

## 7. Risks
- A commit that completes a feature gets slower: it runs every check.
- Guarding every branch can annoy somebody who edits the harness on `main`. The message names the way out.
- Existing users keep the old scripts until they scaffold those files again.
