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
Branch: `chore/harness-f003-upgrade` (PR #1) — commits 6fc95ca, 54a10da, 8ff04d2 + round-6
fixes (`git log main..`).   CI: <F004>
Evidence so far (round 6 Maker, 2026-11-30) — reproduce from the repo root:
  - Suite: `[ $(grep -c '^FILE:' HARNESS-BOOTSTRAP.md) = 64 ] && [ $(grep -c '^<<<BEGIN$'
    HARNESS-BOOTSTRAP.md) = 64 ] && [ $(grep -c '^END>>>$' HARNESS-BOOTSTRAP.md) = 64 ] &&
    bash scripts/test-hooks.sh .claude/hooks` → 64/64/64, 56/56 hook tests. 7 of the newest
    cases fail on the 8ff04d2 hooks (multi-line / mixed quotes hiding a force push or commit;
    heredoc message mentioning a force push; `timeout N` / `xargs` prefixes).
    `shellcheck .claude/hooks/*.sh scripts/test-hooks.sh` → clean.
  - Lint: `python3 -I -c "import json;json.load(open('.harness/graph/graph.json'))"` → ok.
  - E2E: `d=$(mktemp -d); git -C $d init -q; printf '# my rules\n' > $d/CLAUDE.md;
    python3 -I scripts/scaffold.py HARNESS-BOOTSTRAP.md $d` → created 63, appended 1 (user
    text kept); again → created 0, skipped 64. In `$d`: 64/64 FILE paths, 0 standalone
    delimiter lines, 16 `<<FILL:` files, `diff -rq` vs this repo's `.claude/`, loops, graph,
    rubric, `AGENTS.md` → identical; `bash scripts/test-hooks.sh $d/.claude/hooks` → pass.
    Malformed fixture (no `<<<BEGIN`, no `END>>>`, header inside a body) → `b.md c.md d.md`
    skipped and reported; the good block is created.
  - Plugin (8ff04d2): `claude plugin validate .` → passed (warning: no icon);
    `claude plugin eval . --ablation none --runs 1` scaffold-smoke regex graders 3/3 → 1.00.
  - Size: bootstrap 2483 (main) → 3430 lines.
Checker rounds (fresh-context evaluator):
  - R2 REVISE: acceptance=3 correctness=2 boundaries=4 modularity=5 evidence=3 simplicity=4 => 3.5
  - R3 REVISE: acceptance=4 correctness=3 boundaries=5 modularity=5 evidence=3 simplicity=4 => 4.0
    (edge-case rule: plausible failing hook inputs)
  - R5 REVISE: acceptance=4 correctness=2 boundaries=4 modularity=5 evidence=3 simplicity=4 => 3.67
  - R6: pending.

<!-- entries go above, newest first -->
