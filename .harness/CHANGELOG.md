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

## 2026-11-30 — F003 Adopt mode + agnostic pointers + simplicity fix + Claude layer — COMPLETE
Branch: `chore/harness-f003-upgrade` (PR #1) — `git log main..` (6fc95ca … the round-10 commit).
CI: <F004>
Evidence: (round 10–11 Maker, 2026-11-30) — reproduce from the repo root:
  - Suite (`SESSION-CHECKLIST.md` → Test): `[ $(grep -c '^FILE:' HARNESS-BOOTSTRAP.md) = 66 ] &&
    [ $(grep -c '^<<<BEGIN$' HARNESS-BOOTSTRAP.md) = 66 ] && [ $(grep -c '^END>>>$'
    HARNESS-BOOTSTRAP.md) = 66 ] && bash scripts/test-hooks.sh .claude/hooks .harness/githooks`
    → 66/66/66, 43/43. Covers: session-start keeps an existing `.git/hooks` hook or a foreign
    `core.hooksPath` (reports "Git gates OFF"), treats an absolute path to the gates as on, and
    enables the gates otherwise; real `git commit` blocked on a red suite (plain, `-c` /
    `--no-pager`, from a subdir), allowed on green, skipped for an `n/a` row; a suite running
    git elsewhere doesn't leak into the repo's index on `commit -a`; real pushes to a bare
    remote — new branch, fast-forward, delete pass; `--force`, `+refspec`, `-C .
    --force-with-lease` blocked; stop / session-start / Edit-Write gates.
    `shellcheck .claude/hooks/*.sh scripts/test-hooks.sh && shellcheck -s sh .harness/githooks/*`
    → clean.
  - Lint: `python3 -I -c "import json;json.load(open('.harness/graph/graph.json'))"` → ok.
  - E2E: `d=$(mktemp -d); git -C $d init -q; printf '# my rules\n' > $d/CLAUDE.md;
    python3 -I scripts/scaffold.py HARNESS-BOOTSTRAP.md $d` → created 65, appended 1 (user text
    kept); again → created 0, skipped 66. In `$d`: 66/66 paths, 0 delimiter leaks, 16
    `<<FILL:` files, githooks `-rwxr-xr-x` + `sh -n` ok; `.claude/`, `.harness/githooks/`, and
    the loop/graph/rules machinery are byte-identical to this repo's copies (tracking files
    such as `loops/loop-state.md`, and `AGENTS.md`'s filled Tech stack, differ by design);
    `session-start.sh` set `core.hooksPath=.harness/githooks`; from the repo root,
    `bash scripts/test-hooks.sh $d/.claude/hooks $d/.harness/githooks` → all pass.
  - Adopt e2e: same, but the scratch repo first gets a secret-scanning `.git/hooks/pre-commit`
    → `core.hooksPath` stays unset, "Git gates OFF" printed, a commit adding `AKIA…` is still
    blocked by the user's hook.
  - Malformed: `printf 'FILE: a.md\n<<<BEGIN\nx\nEND>>>\nFILE: ../escape.md\n<<<BEGIN\ny\nEND>>>\nFILE: /abs.md\n<<<BEGIN\nz\nEND>>>\nFILE: b.md\nno begin\nFILE: \n<<<BEGIN\nq\nEND>>>\n' > $f;
    python3 -I scripts/scaffold.py $f $(mktemp -d)` → created 1, malformed `../escape.md`,
    `/abs.md`, `b.md`, `''`; nothing written outside dest.
  - Found in use (round 7): git hands hooks an absolute `GIT_INDEX_FILE` on `commit -a`; the
    suite's scratch-repo git wrote into this repo's index. Fixed by unsetting `GIT_*` in
    `pre-commit` + `test-hooks.sh`; HEAD + fsck were intact, index rebuilt with `git reset`.
  - Merges / cherry-picks are not gated by pre-commit (documented in conventions → Git; the
    integration loop re-runs the suite on the merged result). Pushed lanes are never rebased:
    roles, SCRIPTS `integrate`, workflow graph (md + json), LANES, integration loop and failure
    modes all say "merge main into the lane".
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
  - R9 REVISE: acceptance=4 correctness=3 boundaries=5 modularity=5 evidence=4 simplicity=5 => 4.33
    (roles / SCRIPTS / graph / LANES still rebased pushed lanes; minor: n/a row, absolute
    hooksPath, empty FILE path, CHANGELOG labels)
  - R10 PASS: acceptance=4 correctness=4 boundaries=5 modularity=5 evidence=4 simplicity=5 => 4.5
    (non-blocking: uppercase `N/A` row; stale PROJECT_STATE / contract labels; e2e command form)
  - R11: stopped unfinished — the user asked to merge with the work so far (DEC-016). F003 is
    COMPLETE on 1 of 2 required passes, and the PR's `/code-review` pass was skipped.

<!-- entries go above, newest first -->
