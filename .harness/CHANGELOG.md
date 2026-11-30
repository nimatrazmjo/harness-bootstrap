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
Evidence so far (round 3, 2026-11-30):
  - Product: two modes + Adopt procedure; neutral contract + 6 root pointers (read-order copy
    removed); `SESSION-CHECKLIST.md`; simplicity fix (rule of three, rubric 4 two-sided + 6
    veto, Readability & fit, §6 budget, cleanup-scanner, PR simplicity pass); optional
    `.claude/` layer (16 blocks); plugin installer. Bootstrap 2483 (main) → 3454 lines.
  - Suite: `grep -c` FILE/BEGIN/END → 64/64/64; `bash scripts/test-hooks.sh .claude/hooks` →
    37/37 (6 new cases fail on the round-2 hooks: wrapped ROADMAP items, `git -c`/`--no-pager`
    commit, env-prefixed force push, `echo git push -f`); shellcheck clean.
  - Lint: `graph.json` + `.claude/settings.json` parse.
  - E2E (scratch repo with a user `CLAUDE.md`): created 63 + appended 1, user text kept;
    re-run created 0 / skipped 64; 64/64 present, 0 leaks, 16 FILL files, 0 in `.claude/`,
    pointers wired, hook tests green there; malformed fixture → `b.md`, `c.md` skipped.
  - `claude plugin validate .` → passed (warnings); `claude plugin eval . --ablation none`
    scaffold-smoke → 1.00 ($0.98). Baseline arm not re-run (round 2: timed out, rate limit).
Evaluator: round 2 REVISE (3.5); round 3 pending — fresh-context `/harness-verify` required.

<!-- entries go above, newest first -->
