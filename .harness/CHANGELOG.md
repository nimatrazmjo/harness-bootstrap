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
Branch/commit: `chore/harness-f003-upgrade` @ 6fc95ca + round-3 fixes   PR: #1   CI: <F004>
Evidence so far (round 4, 2026-11-30) — reproduce from the repo root:
  - Suite: `[ $(grep -c '^FILE:' HARNESS-BOOTSTRAP.md) = 64 ] && [ $(grep -c '^<<<BEGIN$'
    HARNESS-BOOTSTRAP.md) = 64 ] && [ $(grep -c '^END>>>$' HARNESS-BOOTSTRAP.md) = 64 ] &&
    bash scripts/test-hooks.sh .claude/hooks` → 64/64/64, 48/48 hook tests (new: wrapped
    ROADMAP items; `-fu`/`-uf`; sudo/time/if/env-prefix/`/usr/bin/git`; `-C 'my dir'`; quoted
    text after `;`/`&&` no longer blocks). `shellcheck .claude/hooks/*.sh scripts/test-hooks.sh`
    → clean.
  - Lint: `python3 -I -c "import json;json.load(open('.harness/graph/graph.json'))"` → ok.
  - E2E: `d=$(mktemp -d); git -C $d init -q; printf '# my rules\n' > $d/CLAUDE.md;
    python3 -I scripts/scaffold.py HARNESS-BOOTSTRAP.md $d` → created 63, appended 1 (user
    text kept); run again → created 0, skipped 64; then in `$d`: 64/64 FILE paths present,
    0 standalone delimiter lines, 16 `<<FILL:` files, 6 pointers name `.harness/AGENTS.md`,
    `bash scripts/test-hooks.sh .claude/hooks` (repo copy) green on the scaffolded hooks.
    Malformed fixture (no `<<<BEGIN` / no `END>>>`) → skipped and reported by path.
  - Plugin: `claude plugin validate .` → passed (warning: no icon). `claude plugin eval .
    --ablation none --runs 1` scaffold-smoke: regex graders (CLAUDE.md → `.harness/AGENTS.md`;
    AGENTS.md has "Rule of three"; ROADMAP keeps `<<FILL:`) → 3/3, score 1.00 ($1.06).
  - Size: bootstrap 2483 (main) → 3426 lines (`wc -l`).
Evaluator: round 2 REVISE (3.5); round 3 pending — fresh-context `/harness-verify` required.

<!-- entries go above, newest first -->
