# Sprint Contract — F004: runnable automation + CI

Feature: F004 — boundary check + CI
Phase: Phase 01 — The Harness
Lane: single, branch `chore/harness-f004-boundary-ci`
Depends on: F006 (COMPLETE, merged)
Date: 2026-12-27 — approved by the user on 2026-12-27

Today four boundary rules are checked by hand and nothing runs on a PR. After this, one script decides the
rules and GitHub runs every check on every PR.

## 0. Lane ownership & parallel-safety (parallel mode)
Single lane — N/A.

## 1. Scope & Acceptance Criteria
- [ ] A1. `scripts/check-architecture.py` checks rules 1–6, 8 and 9 of `rules/layer-boundaries.md`. Green: one
      line, exit 0. Red: `file: what (rule N)` per violation, exit 1. — `scripts/test-architecture.sh`
- [ ] A2. The rules are decided like this:
      1 counts of the block markers, none left over in a copy · 2 the number of blocks equals each number the
      docs give (README, bootstrap, architecture files, rule 2) · 3 no unfilled marker here, and the number of
      blocks with one equals what the docs give · 4 no vendor name in the shipped contract; here only as a path (`.claude/`) · 5 each of the six
      root files names the contract, has at most 12 lines and no list or numbered rule · 6 the JSON twin parses,
      its node ids and edges equal the tables in `graph/workflow-graph.md` · 8 every Python file here, every
      shipped one and the scaffold script import only the standard library, and there is no package manifest · 9 both contracts within 60 lines
- [ ] A3. Rule 7 (never overwrite) is behavior, so `scripts/e2e.sh` stays its owner. The rule file says which
      script decides which rule. A static check that both had moves out of `scripts/e2e.sh`.
- [ ] A4. The `Check boundaries` row runs the script, so `verify.sh` has one skip left (Typecheck), and marking a
      feature `COMPLETE` while a rule is broken is blocked in Claude Code. — a run of the real hook here
- [ ] A5. `.github/workflows/verify.yml` runs `sh .harness/scripts/verify.sh` on every PR and on `main`, on
      Ubuntu and macOS, and both test suites on Alpine. Any red row fails the job.
- [ ] A6. A missing `shellcheck` or `jq` fails the job; on a laptop the Lint row still just skips `shellcheck`.
- [ ] A7. The workflow can't be used against the repo: read-only token, no secrets, `pull_request` (not
      `pull_request_target`), actions pinned to a commit, a time limit per job.
- [ ] A8. Proof on GitHub: green on this PR; red on a throwaway draft PR with one broken rule and one failing
      test, closed afterwards. Links in `CHANGELOG.md`.
- [ ] A9. `main` requires the checks before a merge. A repo setting: only with the user's OK.
- [ ] A10. Docs say how it is now: SESSION-CHECKLIST → Commands, `rules/layer-boundaries.md`, ARCHITECTURE,
      ROADMAP, phase file (`.py`, and rule 7 in e2e), B-DEBT-1 resolved.
- [ ] A11. What users install doesn't change: same 68 files. — `scripts/e2e.sh`
- [ ] No regressions: full `verify.sh` green.

## 2. Edge cases & failure paths
- Each rule broken alone → red, names the file and rule; two at once → both named.
- Input: a vendor name inside a longer word or a path → not a violation; Windows line endings; a marker quoted
  in prose → not a leak.
- Missing: `graph.json` gone or not JSON → a violation, not a Python traceback.
- Environment: started from a subfolder, from a git hook, in a lane worktree.
- CI: a fork's PR runs without secrets; a new push cancels the older run of the same PR, never one on `main`.
- N/A: concurrency, permissions, data (the script only reads).

## 3. E2E scenario(s)
On GitHub: open a PR → checks run → green. Break a rule → red, and the log names the rule and file.

## 4. Plan (thinnest vertical slice)
1. `scripts/test-architecture.sh`: a copy of the repo per rule, broken one way. Red, since the script is missing.
2. `scripts/check-architecture.py`, rule by rule.
3. Wire it into Commands and the docs; drop the doubled checks from `scripts/e2e.sh`.
4. The workflow; `actionlint` locally.
5. Push, green run, then the red proof.
6. With the user's OK: require the checks on `main`.

## 5. Out of scope (parked)
A CI file in what users install: their forge and commands differ, and the setup guide already tells the agent
to add one that runs `verify.sh`. CI across several repos (F006 roots). Releases. `init` and the other scripts in
`scripts/SCRIPTS.md`.

## 6. Budget & fit
- Expected diff: 3 new files (script ~110 lines, its test ~70, workflow ~45), docs +30, `scripts/e2e.sh` -5.
- Neighbors matched: `scripts/check-refs.py`, `scripts/test-hooks.sh`.
- New dependency: `actions/checkout` in CI only (A5). Nothing for users.
- Over budget? Yes: script 152 lines, its test 120, workflow 54. Rules 2 and 3 need a pattern for each of
  the eleven places that give a count, and CI prints the full log of a red check, which wasn't planned.

## 7. Risks
- The runner's `shellcheck` may be older than the local one and disagree. Fix the code, don't loosen the check.
- macOS runners are slower; the suites take about a minute locally.
- Rule 4 and 5 are text checks: they catch a vendor name or a copied rule list, not every way to fork a rule.
