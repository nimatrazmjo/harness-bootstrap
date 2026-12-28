# Sprint Contract — F007: install as a skill (skills.sh)

Feature: F007 — install as a skill with `npx skills`
Phase: Phase 02 — Distribution
Lane: single
Depends on: F004 (merged, PR #6)
Date: 2026-12-27
Status: approved by the user, 2026-12-27

Why: the skills CLI copies only the skill's own folder. Our skill reads `HARNESS-BOOTSTRAP.md` from the repo
root through `CLAUDE_PLUGIN_ROOT`, so installed that way it writes 0 files and exits 0. The CLI also offers the
five daily skills, which do nothing without the harness.

Decided with the user: the CLI offers the setup skill only. Proposed after three independent studies: the root
file stays the source, with an identical copy in the skill folder. Tested with skills 1.12.2: a copy works from
a local path and a git URL; a link in the skill folder is dropped for local paths; a link in the root breaks
the README's `curl`.

## 1. Acceptance
- [ ] A1. `skills/bootstrap/assets/HARNESS-BOOTSTRAP.md` is byte-identical to the root file. A difference is red
      and says how to fix it. — `scripts/e2e.sh`
- [ ] A2. The skill's command, run from a copy of `skills/bootstrap/` alone, with no `CLAUDE_*` variable set and
      a space in the path, writes the same 68 files as the documented install. — `scripts/e2e.sh`
- [ ] A3. If the file isn't found, the command writes nothing, says so and exits 1. — `scripts/e2e.sh`
- [ ] A4. `SKILL.md` works for any agent: it says how to find its own folder, and what is only for Claude Code is
      marked so. The plugin uses the same command. — A2, `claude plugin validate .`, A7
- [ ] A5. `npx skills add <repo> --list` shows `bootstrap` only: the five daily skills carry
      `metadata.internal: true`, in their blocks and in the copies here. — run by hand, CLI version in CHANGELOG
- [ ] A6. README → Install it: `npx skills use nimatrazmjo/harness-bootstrap@bootstrap` (one-time run, leaves no
      skill behind) for any agent; how to remove the skill after `npx skills add`; the plugin and `curl` stay.
- [ ] A7. Real runs before we announce it, from GitHub: `skills use` and `skills add` in empty repos give the 68
      files; one Claude Code session follows the skill from start to finish. — CHANGELOG
- [ ] A8. What users install stays the same 68 files; only the five skills' front matter changes. — e2e, `git diff`
- [ ] A9. The repo has an MIT license (the user asked for it, 2026-12-27), named in the README, the plugin and the
      skill. — `claude plugin validate .` no longer reports LICENSE_MISSING
- [ ] No regressions: full `verify.sh` green, CI green on all three systems.

## 2. Edge cases & failure paths
- file missing, or the folder not filled in -> A3
- the copy is forgotten after an edit -> A1
- a space in the path, no variables -> A2
- a repo with its own `.claude/settings.json` or `CLAUDE.md` -> covered by the existing "own files" e2e checks
- the skill was installed in the repo, then `.claude/skills` is committed -> README tells how to remove it first
- N/A: Windows without WSL (README promises macOS, Linux and WSL)

## 3. E2E scenario
A2 and A3 in `scripts/e2e.sh`, offline. The CLI itself needs Node and the network, so A5 and A7 are run by hand;
CI doesn't get a new dependency.

## 4. Plan
1. Tests first: A1, A2 and A3 red.
2. The copy, the new `SKILL.md`, `.gitattributes` (`linguist-generated`, so GitHub folds the copy in diffs).
3. `metadata.internal` in the five blocks, then the copies here.
4. README, ARCHITECTURE, plugin version, a new decision (replaces "FILE blocks are never duplicated" in DEC-007).
5. A5 from the branch, the Checker twice, PR, `/code-review`, merge.
6. A7 from `main`, then `COMPLETE`.

## 5. Out of scope
- Generating the bootstrap from the 47 files here that are identical to their blocks: later, own feature.
- Splitting it into real template files; daily skills for other agents; an npm package of our own.

## 6. Budget & fit
- Expected diff: about 14 files, 100 lines with the license (A9), plus the 3,550-line copy.
- New dependency: none. New file users see: the copy.

## 7. Risks
- The skills CLI can change. It's a third install route: the plugin and `curl` don't depend on it.
- Every change to the root file needs a `cp`. A1 catches a forgotten one.
- skills.sh lists skills from install telemetry, so whether and when ours shows up isn't in our hands.
