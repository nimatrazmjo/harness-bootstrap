# Sprint Contract — F006: root orchestrator for several git repos

Feature: F006 — root orchestrator for several git repos
Phase: 01 — The Harness
Lane: single (`MAX_LANES=1`), branch `chore/harness-f006-orchestrator`
Depends on: F005 (COMPLETE, merged)
Date: 2026-12-26
Status: approved by the user on 2026-12-26 with the defaults of DEC-028; built

> Reasons and the experiment behind this: DEC-026. Restore the blank template (`HARNESS-BOOTSTRAP.md`
> block) when F006 merges.

## 0. Lane ownership & parallel-safety
Single lane — N/A.

## 1. Scope & Acceptance Criteria
"Root" is the orchestrator repo, "child" a repo listed in it. Checks are in `scripts/test-hooks.sh`
(behavior) and `scripts/e2e.sh` (a real root with four children) unless another is named.
- [ ] A1 One new shipped file, `REPOS.md`: a table (path, remote, depends on) and the protocol for
      cross-repo features. No rows = every script and hook behaves as today.
- [ ] A2 In a root, `verify.sh` without arguments first runs each child's own `verify.sh` inside the child,
      then the root's rows. One line per child with its commit, `ok    backend (main a1b2c3d)`, its skipped rows, and `+ changes`
      if uncommitted. A red child shows its error and doesn't hide the next one. A child that is missing or
      has no harness is red, with the clone
      command or a link to the setup steps.
- [ ] A3 A check that ends up calling itself is red at once, with the reason, instead of never ending.
- [ ] A4 A session started in the root: SessionStart records each child's start; Stop runs the Stop gate of
      each child that changed and names the child. Children that didn't change cost nothing.
- [ ] A5 The machinery-edit block follows the edited file's repo, not the session's: a child's rules are
      protected from the root too.
- [ ] A6 A cross-repo feature lists its parts (repo, feature id, PR, merged commit) in the root's phase file.
      Parts merge in "depends on" order. It is `COMPLETE` when all parts are merged and the root's `verify.sh`
      is green on the children's default branches; the evidence is its output, commits included.
- [ ] A7 The root copies nothing from a child. When both contracts apply, the child's governs work in the
      child — `.harness/AGENTS.md`, still within 60 lines.
- [ ] A8 A child works the same when cloned without the root.
- [ ] A9 Setup recognizes a folder holding several git repos, proposes the table, asks how the API contract
      between them is protected (none = a gap in `BLOCKERS.md`), makes the root's git ignore the children,
      and installs a harness in each child only after the user agreed to that child — front matter, read.
- [ ] A10 Claude settings deny `terraform apply|destroy`, `kubectl apply|delete` and
      `helm install|upgrade|uninstall`; the docs say infra checks are offline only.
- [ ] A11 Inventory 52 files (46 + 6), 68 with `.claude/`; README says how to set up a root.
- [ ] Edge/error cases from §2 covered by tests.
- [ ] No regressions: `verify.sh` green here; both suites green on Debian and Alpine.

## 2. Edge cases & failure paths
- Empty / missing: no rows; child not cloned; child without a harness; child with no commit yet.
- Malformed: a path outside the root or with spaces; the same child twice; a "depends on" that names no
  child, or a cycle → red, named.
- Partial failure: first child red, second green → both reported, exit 1.
- State: child on a feature branch or dirty → said so in its line; commit in a child during a root session.
- Idempotency: Stop twice without a change runs nothing twice; scaffold twice in a root.
- Recursion: a root row that calls a child's `verify.sh` without entering the child; a child that lists
  its root.
- N/A: auth, network — the scripts never clone, fetch or push.

## 3. E2E scenario(s)
Build a root with `backend`, `frontend`, `platform` and `k8s` repos (stub commands), all scaffolded with the
documented command. Green run. Break the backend from a root session: Stop blocks and names it. Fix it.
Change its API without the frontend: the root's combined check is red though every child is green.

## 4. Plan
1. `verify.sh`: recursion guard, then children. 2. `pre-tool.sh`: repo of the edited file. 3. SessionStart
and Stop over the children. 4. `REPOS.md`, contract row, phase template, integration docs. 5. Setup guide,
deny rules, README. 6. e2e with four children, inventory, this repo's copies.
Steps 1 and 2 are useful in any repo and come first; each step starts with a failing test.

## 5. Out of scope (parked)
Folders as areas in one repo (B-IDEA-1). CI across repos → F004. Cloning or updating children. Running
children's checks in parallel. Parallel lanes that span repos. Merging a set of PRs as one.

## 6. Budget & fit
- Expected diff: 1 new shipped file; `verify.sh` +35 lines, hooks +35, docs +70, tests +150.
- Neighbors matched: `LANES.md` (table + protocol), `stop.sh`, `verify.sh`.
- New abstraction: none. The root calls the children's own scripts. New config: the `REPOS.md` table (A1).
- Over budget? Yes, net lines: `verify.sh` +71, hooks +49, tests +223. The estimate had no room for the list's
  parser, which has to sort by dependency (A6) and name every malformed list (§2) instead of skipping it; for
  finding the root again after a `cd` into a child (A4); nor for a test per §2 case and per Checker finding.

## 7. Risks
- A root run takes as long as all children together. Stop checks only changed children; the full run is
  for "done".
- Two contracts in one context when Claude works in a child from the root (A7).
- The deny rules reach every new install, also repos that apply to a local cluster on purpose; they match
  command text, so they stop accidents only.
