# CHANGELOG — completed implementation, with evidence

Newest first. One entry per feature that reached `COMPLETE`. An entry is not valid without
reproducible evidence (`verification/acceptance-evidence.md`).

## 2026-11-02 — Harness adopted into this repo (existing-repo mode)
This repo was wrapped by its own harness (dogfood). Baseline self-check on the freshly
scaffolded tree:
  - `grep -c '^FILE:' HARNESS-BOOTSTRAP.md` = `grep -c '^<<<BEGIN'` = `grep -c '^END>>>'` → 48 / 48 / 48
  - files: 42 under `.harness/` + 6 root entry-point pointers = 48
  - no generated file contains `<<<BEGIN` / `END>>>` (no leak)
  - `python3 -c "import json;json.load(open('.harness/graph/graph.json'))"` → valid JSON
  - `<<FILL>>` only in requirement + 3 first-run tracking + Commands/Tech-stack (pre-adoption)
Result: **GREEN.** This is the "adopted (pre-harness)" evidence for F001 and F002.

## <pending> — F003 Adopt mode + agnostic pointers + simplicity fix + Claude layer — IN PROGRESS
Branch: `chore/harness-f003-upgrade` (PR #1) — `git log main..` (6fc95ca … round-7 commit).   CI: <F004>
Evidence so far (round 7 Maker, 2026-11-30) — reproduce from the repo root:
  - Suite (`SESSION-CHECKLIST.md` → Test): `[ $(grep -c '^FILE:' HARNESS-BOOTSTRAP.md) = 66 ] &&
    [ $(grep -c '^<<<BEGIN$' HARNESS-BOOTSTRAP.md) = 66 ] && [ $(grep -c '^END>>>$'
    HARNESS-BOOTSTRAP.md) = 66 ] && bash scripts/test-hooks.sh .claude/hooks .harness/githooks`
    → 66/66/66, 39/39: session-start keeps an existing `.git/hooks` hook or a
    foreign `core.hooksPath` (reports "Git gates OFF") and enables the gates otherwise; real `git commit` blocked on a red suite (plain, `-c`/`--no-pager`,
    from a subdir), allowed on green (message mentioning a force push); real pushes to a bare
    remote — new branch, fast-forward, delete pass; `--force`, `+refspec`, `-C . --force-with-
    lease` rewrites blocked; stop/session-start/Edit-Write gates as before.
    `shellcheck .claude/hooks/*.sh scripts/test-hooks.sh && shellcheck -s sh .harness/githooks/*`
    → clean.
  - Lint: `python3 -I -c "import json;json.load(open('.harness/graph/graph.json'))"` → ok.
  - E2E: `d=$(mktemp -d); git -C $d init -q; printf '# my rules\n' > $d/CLAUDE.md;
    python3 -I scripts/scaffold.py HARNESS-BOOTSTRAP.md $d` → created 65, appended 1; again →
    created 0, skipped 66. In `$d`: 66/66 paths, 0 delimiter leaks, 16 `<<FILL:` files,
    githooks `-rwxr-xr-x` + `sh -n` ok, `.claude/` + githooks + loops + conventions byte-identical
    to this repo (`AGENTS.md` differs only by this repo's filled Tech stack); `session-start.sh` set `core.hooksPath=.harness/githooks`;
    `bash scripts/test-hooks.sh .claude/hooks .harness/githooks` there → all pass (same count as
    the suite). Malformed
    fixture → `../escape.md`, `/abs.md`, `b.md` skipped, nothing written outside dest.
  - This repo: `core.hooksPath=.harness/githooks`; commits since 1311c76 passed `pre-commit`.
    Found in use: git hands hooks an absolute `GIT_INDEX_FILE` on `commit -a`, so the suite's
    scratch-repo git wrote into this repo's index (`git commit -am` failed "invalid object";
    HEAD + fsck were intact, index rebuilt with `git reset`). Fixed: `pre-commit` and
    `test-hooks.sh` unset `GIT_DIR`/`GIT_INDEX_FILE`/…; regression test "suite running git
    elsewhere" fails on the 1311c76 hook, passes now.
  - Adopt e2e (round 8): scratch repo with a secret-scanning `.git/hooks/pre-commit` →
    scaffold + `session-start.sh` → `core.hooksPath` stays unset, "Git gates OFF" reported,
    a commit adding `AKIA…` is still blocked by the user's hook. Merges/cherry-picks are
    documented as not gated by pre-commit (conventions Git; integration loop re-runs the suite).
  - Plugin (8ff04d2; `git diff 8ff04d2 -- evals skills .claude-plugin` empty): `claude plugin
    validate .` passed; `claude plugin eval . --ablation none --runs 1` → 1.00 (3/3 regex).
Checker rounds (fresh-context evaluator):
  - R2 REVISE: acceptance=3 correctness=2 boundaries=4 modularity=5 evidence=3 simplicity=4 => 3.5
  - R3 REVISE: acceptance=4 correctness=3 boundaries=5 modularity=5 evidence=3 simplicity=4 => 4.0
    (edge-case rule: plausible failing hook inputs)
  - R5 REVISE: acceptance=4 correctness=2 boundaries=4 modularity=5 evidence=3 simplicity=4 => 3.67
  - R6 REVISE: acceptance=4 correctness=2 boundaries=4 modularity=5 evidence=4 simplicity=4 => 3.83
    → MAX_ROUNDS; escalated; user chose git hooks (DEC-015).
  - R7 REVISE: acceptance=4 correctness=2 boundaries=4 modularity=5 evidence=4 simplicity=5 => 4.0
    (session-start displaced existing .git/hooks; merge/cherry-pick skip pre-commit; contract 64s)
  - R8 REVISE: acceptance=4 correctness=3 boundaries=1 modularity=5 evidence=4 simplicity=4 => 3.5
    (pre-commit needed bash — rule 8; foreign core.hooksPath unreported; loops still rebased
    pushed lanes; CHANGELOG counts)
  - R9: pending.

<!-- entries go above, newest first -->
