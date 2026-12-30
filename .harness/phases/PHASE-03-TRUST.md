# Phase 03 — Gates that hold, in any agent

Acceptance-criteria home for Phase 03. Approved by the user on 2026-12-27.

Source: two reviews of `main` (c49b611) on 2026-12-27, by subagents that applied Anthropic's and OpenAI's
published guidance. "Reproduced" = repeated by the maker in a scratch repo.

| Finding | Anthropic lens | OpenAI lens | Reproduced |
|---|---|---|---|
| A feature can be marked `COMPLETE` with a red suite and no Checker verdict | yes | yes | red suite: yes |
| Git gates are off in a fresh clone; only the Claude hook turns them on | - | yes | yes |
| Adopt can end with every check unset, and `verify.sh` exits 0 | yes | - | yes, also in the live test |
| Rubric and `roles.md` contradict the rules (missing e2e = 3 or fail; same-session Checker "acceptable") | yes | yes | yes |
| The machinery guard works on `feat/*` only, blocks a user's own new skill, and is open without `jq` | yes | - | yes |
| `verify.sh` names an old log when `.git` is read-only | - | yes | yes, simulated |
| Codex can miss the contract: pointer past 32 KB, or shadowed by an AGENTS override file | - | yes | placement: yes |
| Too much process and too many files for small work | yes | yes | judgment |
| No proof that the harness improves results: one eval, install only | yes | yes | yes |

## F008 — gates that can't be passed by accident
**Status**: COMPLETE (PR #11, #12)
**Depends on**: F007
### Acceptance criteria
- [x] Marking a feature `COMPLETE` runs every check, needs a green Test row and a recorded Checker PASS. The rule
      sits in a script that pre-commit also runs, so it holds in every agent.
- [x] `verify.sh` says so when git gates are off, in the root and in each child repo, and says how to turn them on.
- [x] Adopt can fill the Commands table without a prompt, and isn't done while Test is unset.
      `verify.sh` says "nothing checks your code yet" when every row is unset.
- [x] The rubric and `roles.md` agree with rule 7 and with each other.
- [x] The machinery guard covers every branch but `chore/harness-*`, only shipped files, and blocks without `jq`.
- [x] `verify.sh` names a log only if this run wrote it, and works with a read-only `.git`.
- [x] Setup always tells the user about the `.claude/` changes before it writes: the script prints it (DEC-035).

## F009 — Codex as a full citizen
**Status**: BLOCKED (no Codex account; parked by the user on 2026-12-28)
**Depends on**: F008
### Acceptance criteria
- [ ] Root `AGENTS.md` carries the few rules that matter most, in at most 15 lines, not only a pointer.
- [ ] In a repo with its own `AGENTS.md` they go near the top; an AGENTS override file is handled; past 32 KB it warns.
- [ ] The docs name which steps need approval in a sandbox (commit, push, `gh`), and how to run the Checker there.
- [ ] One real Codex session sets up a repo and is stopped by a red test. Needs Codex and an account.
- [ ] Decide after that session: ship `.codex/` hooks and an evaluator agent, or not.

## F010 — a smaller default
**Status**: COMPLETE
**Depends on**: F008
### Acceptance criteria
- [x] Small changes take a short path: verify, one independent review, PR.
- [x] One Checker pass by default, two for risky features (data, auth, public API). In F004 and F007 the second
      pass found nothing that blocked, while `/code-review` afterwards did find a bug in F007.
- [x] Parallel lanes, timer loop and runtime failover become an opt-in (a flag of the script), with their skill
      and agent. The default install loses at least 10 files.
- [x] The workflow graph is one short file; `graph.json` is gone.

## F012 — faster verification, same score
**Status**: COMPLETE
**Depends on**: F010
### Acceptance criteria
- [x] Rows can run at once, opt-in; off for existing installs.
- [x] Measured here, both ways.
- [x] The loop: simplify after the same part fails twice; don't repeat what CI runs.

## F011 — prove it helps
**Status**: IN REVIEW
**Depends on**: F010
### Acceptance criteria
- [ ] The README stops saying that today's eval measures value.
- [ ] About 10 small tasks in seeded repos, each with hidden tests, run with and without the harness, once (DEC-040).
- [ ] Success rate, cost and time are published as they are, also where the harness loses.
- [ ] A budget the user approved before the first run.

## Not taken over from the reviews
- Dropping `loop-state.md` and `PERSONAS.md`: little gain for a migration.
- `.codex/` hooks right away: untested code for a tool we can't run here yet.

## Phase completion criteria
F008–F012 `COMPLETE` with evidence and `sh .harness/scripts/verify.sh` green.
