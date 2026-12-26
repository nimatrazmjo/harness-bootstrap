# Sprint Contract — F005: context-efficient harness

Feature: F005 — context-efficient harness (HumanLayer: "Writing a good CLAUDE.md", "Skill issue:
harness engineering for coding agents")
Phase: 01 — The Harness
Lane: single (`MAX_LANES=1`), branch `chore/harness-f005-context-budget`
Depends on: F003 (COMPLETE, merged). Taken ahead of F004 on the user's request.
Date: 2026-12-25

> Per-feature copy of the template. Restore the blank template (`HARNESS-BOOTSTRAP.md` block)
> when F005 merges.

## 0. Lane ownership & parallel-safety
Single lane — N/A.

## 1. Scope & Acceptance Criteria
- [ ] A1 Always-loaded contract: `.harness/AGENTS.md` ≤ 60 lines as shipped and as filled here; says
      what/why/stack and how to verify; rules keep numbers 1–10 — `wc -l`, read.
- [ ] A2 Session start reads three things (state, task, the feature's phase section); the rest hangs
      off one "Read when" index — `SESSION-CHECKLIST.md`, `AGENTS.md`.
- [ ] A3 Parallel-mode rules live only in the parallel docs — `grep -ci lane .harness/AGENTS.md` ≤ 1.
- [ ] A4 One home per fact: no copied next step, target, read order or definition of done; every
      `file → section` reference resolves — `scripts/check-refs.py`, here and on a fresh scaffold.
- [ ] A5 `.harness/scripts/verify.sh` (POSIX sh): one line per green check, a short tail for a red one,
      full log on disk. `n/a` and `<placeholder>` rows are skipped out loud, whatever follows; a missing
      row or one without a command is red. It is the only reader of the Commands table —
      `scripts/test-hooks.sh`; `grep -rn 'SESSION-CHECKLIST.md' .claude/hooks .harness/githooks`.
- [ ] A6 Stop hook runs Lint + Typecheck after code changed: silent when green, errors when red, no
      re-run on an unchanged tree — `scripts/test-hooks.sh`.
- [ ] A7 Two test tiers: touched tests + fast checks while iterating, the FULL suite at every gate
      (gate unchanged) — contract, loops, skills.
- [ ] A8 Style a tool can decide moves to linter config; adopting a repo with red lint has a defined
      answer — `rules/conventions.md`, Adopt procedure.
- [ ] A9 "Changing the harness": add after a real failure, lowest level that works, budget, CLI over
      MCP, vet third-party skills, subagents for context not personas — `.harness/README.md`.
- [ ] A10 Self-extracting scaffold: one command, no retyping; reports created / appended / skipped /
      refused / malformed; `--no-claude`; agent reads only above the MACHINERY banner —
      `scripts/e2e.sh`.
- [ ] A11 Inventory 51 files (45 + 6), 67 with `.claude/`; README, self-check and mirror agree —
      `scripts/e2e.sh` (counts, every unfilled copy equals its block).
- [ ] Boundary invariants: `rules/layer-boundaries.md` rules 1–9 (manual until F004).
- [ ] Edge/error cases from §2 covered.
- [ ] No regressions: lint + full suite green.

## 2. Edge cases & failure paths
- Empty / missing: `<placeholder>`, `N/A`, also with a command noted behind it → skipped, said so. Row
  absent, reformatted or without backticks → red, with the fix in the message.
- Malformed: padded table cells (prettier), escaped pipe `\|` in a command; malformed FILE block,
  path outside dest, empty path, Windows line endings, a download cut off before the files.
- Large: 4,000 lines of passing output → one line; red output → last 40 lines, long lines cut.
- Idempotency: scaffold twice; Stop twice on an unchanged tree, also when lint auto-fixed it; Stop
  after any change to a new file.
- Partial failure: two red rows → both reported in one run; a write refused under `.claude/` →
  reported, the rest still written.
- State: verify from a subdirectory; suite that runs git elsewhere doesn't touch this repo's index.
- N/A: auth, network, concurrency — no runtime.

## 3. E2E scenario(s)
Scaffold into an empty git repo with the documented command, then run the hook tests against the
scaffolded copies. Again: created 0. Into a repo with its own `CLAUDE.md`, `.claude/settings.json`
and git hook: nothing overwritten. `--no-claude`: 51 files. All in `scripts/e2e.sh`, which reads the
command from the document.

## 4. Plan
1. `verify.sh` + hooks + tests. 2. Contract, checklist, tracking templates. 3. Loops / rules /
verification docs that pointed at moved sections. 4. Claude layer. 5. Front matter + scaffold script.
6. Refresh this repo's mirror, README, tracking.

## 5. Out of scope
`check-architecture.sh`, CI → F004. Measuring agent behavior with and
without the change (`claude plugin eval`, costs usage) → ask first. Upgrade path for repos already
scaffolded.

## 6. Budget & fit
- Expected diff: the bootstrap gets shorter, not longer. One new shipped file
  (`.harness/scripts/verify.sh`), two dev-only (`scripts/check-refs.py`, A4; `scripts/e2e.sh`, A10–A11,
  pulled forward from F004 after Checker round 1, DEC-022). `scripts/scaffold.py`
  shrinks to a wrapper that runs the embedded script; removing it is the user's call. Owned: the
  whole artifact (`par: solo`).
- Neighbors matched: `githooks/pre-commit` (POSIX sh, header comment), `scripts/test-hooks.sh`.
- New abstraction: `verify.sh` — third reader of the Commands table (pre-commit, pre-tool, now
  stop), so rule 6 earns it (A5).
- Over budget? No.

## 7. Risks
A trimmed rule that something still points to (A4). A Stop check that is slow or always red in an
adopted repo (A6, A8). A gate that silently skips because the table was reformatted (§2 malformed).
