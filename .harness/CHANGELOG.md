# CHANGELOG — completed implementation, with evidence

Newest first. One entry per feature that reached `COMPLETE`. An entry is not valid without
reproducible evidence (`verification/acceptance-evidence.md`).

## 2026-12-29 — F011 does the harness help — COMPLETE
Proof: F011 PASS
  - PR #20 squash-merged (566ac9a); CI on `main` green (run 52676779052)
  - Checker R2 PASS 4.7; PR review no blockers (`reviews/F011-results-review.md`)
  - User merged the PR and asked to close F011

## 2026-12-29 — F011 results published — IN REVIEW
Branch: `feat/F011`
Evidence:
  - User ran `adopt`, `run`, `report` (10 tasks, once per arm) → `evals/value/RESULTS.md`; raw runs stay in the
    gitignored `evals/value/out/`, so only that machine can reprint it with `python3 evals/value/run.py report`
  - With 10/10 passed, ~$1.89, 354 s; without 10/10, ~$0.10, 30 s; no false "done" in either
  - Each run's record: `evals/value/results/2026-12-29/`
  - Budget: the ceiling was stated in `evals/value/README.md` ($30 pilot, $342 full set, CLI estimate) before the user
    started the runs; no separate approval line was written then
Checker (fresh context): R1 REVISE: acceptance=3 correctness=2 boundaries=5 modularity=5 evidence=3 simplicity=5 => 3.8.
  Opus reviewers not disclosed; ratio 19 should be 18; pilot 1 losses and the 3-to-1 cut not on the results page; run
  records not published; README cost text stale; ROADMAP count wrong → fixed
  R2 PASS: acceptance=4 correctness=5 boundaries=5 modularity=5 evidence=4 simplicity=5 => 4.7. Open, minor: budget
  approval rests on the user starting the runs; the per-model cost can be checked only from the local logs

## 2026-12-28 — F011 does the harness help — IN PROGRESS
Branch: `chore/harness-f011-evals`
Evidence: reproduce from the repo root
  - `scripts/test-eval.sh` → the runner and grader with a stand-in agent; each of the 10 tasks fails its hidden tests
    on the seed and passes them with its solution
  - `python3 evals/value/run.py check` (Docker, no token) → git works in the mounted repo, `example.com` refused (403),
    the API reached (401), no route to the Docker host, CLI 2.1.358
  - Changed boundary rule 8: the eval's task programs are test data, not checked. The runner still is
  - No pilot yet: no real session has run
Checker rounds (fresh-context evaluator):
  - R1 REVISE: acceptance=2 correctness=1 boundaries=5 modularity=5 evidence=3 simplicity=5 => 3.5. git refused the
    mounted repo (which switched the harness's Stop hook off); the second session could read the first's transcript;
    work on a branch was graded as the seed once tests had run; a timeout could stop the set; the resume test asserted
    nothing; limit-stopped runs counted as passed; uneven pairs compared; the container reached the host's services;
    a hidden test demanded something unstated → fixed, tests first
  - R2 REVISE: acceptance=3 correctness=1 boundaries=5 modularity=5 evidence=4 simplicity=5 => 3.8. A setup cut off
    half way was used as the harness; an old setup was reused and labelled new; a second branch was graded as missing;
    a hidden test demanded one spelling; Docker errors were silent → fixed, tests first. Branch grading failed twice,
    so it was replaced, not patched: an unmerged branch at least as new as what is checked out, when nothing is uncommitted
  - R3 REVISE: acceptance=3 correctness=1 boundaries=5 modularity=5 evidence=4 simplicity=5 => 3.83. A finished run
    whose first session hit a limit counted as a false done; a hidden test enforced an unstated rule; the report hid
    limits and unmerged work; `run.py` over its line budget with no reason → fixed, tests first
  - R4 PASS: acceptance=4 correctness=4 boundaries=5 modularity=5 evidence=5 simplicity=4 => 4.5
  After R4 (user's choice, test first, not re-scored): a weakened visible test now counts as not passed, as the contract says
  Open, minor: 137 from memory would read as
  a timeout; no `.dockerignore`; `SCRIPTS.md` still calls the plugin eval gap the harness's value
Simplicity pass (fresh context): 4, applied (`reviews/F011-simplicity.md`)
Pilot 1 (user ran it, 2026-12-28; `accented-slugs`, `invoice-discount-tax`, once each, ~$5 with setup, CLI estimate):
  - The grader failed all four runs for a rewritten import line → the rule now compares test functions, test first;
    saved runs regraded: without the harness 2/2 passed, with it 0/2; no false "done"
  - With harness: a logged bug left unfixed (stay in scope); session 2 waited for a merge approval nobody could give
  - User's choice after seeing this: both arms are told that nobody answers and they may merge (DEC-039)

## 2026-12-28 — F012 faster verification — COMPLETE
Proof: F012 PASS
- PR #16 and its review fixes in PR #17 (fixes not re-reviewed), both merged. CI on `main` at 9a07933: Ubuntu, Alpine
  and macOS green (macOS on a rerun: GitHub had dropped the first without running it)
Branch: `chore/harness-f012-faster-verify`
Evidence: reproduce from the repo root
  - `sh .harness/scripts/verify.sh` → ok Lint, Test (full suite), Check boundaries, E2E; skip Typecheck (`n/a`)
  - Measured on this machine (macOS), the same checks: one at a time 214 s, in parallel 109 s
    (to repeat the first: set the `Run in parallel` row to `n/a`)
  - `scripts/test-hooks.sh` → two checks that wait for each other pass only when rows run at once
  - Hook and install suites also in `python:3.12-alpine` and `python:3.12.16-slim-trixie`
Checker rounds (fresh-context evaluator):
  - R1 REVISE: acceptance=3 correctness=2 boundaries=5 modularity=5 evidence=4 simplicity=4 => 3.8. The "off by
    default" test passed even with parallel mode forced on; no case without the row; a dead line in the test; the
    README hid that `yes` needs backticks → fixed; the new cases fail when parallel mode is forced on
  - R2 PASS: acceptance=4 correctness=5 boundaries=5 modularity=5 evidence=4 simplicity=5 => 4.67
Merged: PR #16 (squash d25fd5a). Simplicity pass: 4. `/code-review`: two important, three nits, all fixed in PR #17

## 2026-12-28 — F010 a smaller default — COMPLETE
Branch: `chore/harness-f010-smaller-default`, PR #15 (squash 911cb9f)
Proof: F010 PASS
Merged with admin bypass while macOS was waiting; GitHub then never gave the `main` run a macOS machine. macOS passed
on d25fd5a (PR #16), which holds all of F010: all three systems green there on `main`
Evidence: reproduce from the repo root
  - `sh .harness/scripts/verify.sh` → ok Lint, Test (full suite), Check boundaries, E2E; skip Typecheck (`n/a`)
  - `scripts/e2e.sh` → default 58 files (44 with `--no-claude`), `--full` 67 (51); adding `--full` later gives the
    same tree as `--full` at once; a mistyped flag writes nothing; the default has no pointer to a missing file but the
    few allowed ones; a root with `--full` over default children works
  - `scripts/test-architecture.sh` → boundary rule 6 (the default stands alone), each way to break it is caught
  - `scripts/test-hooks.sh` → Stop leaves a small change on `fix/`, `docs/`, `chore/` alone, not on `chore/harness-*`
  - Both suites also in Docker: `python:3.12-alpine`, `python:3.12.16-slim-trixie`

Checker rounds (fresh-context evaluator):
  - R1 REVISE: acceptance=3 correctness=2 boundaries=4 modularity=5 evidence=4 simplicity=5 => 3.8. Stop asked for
    the active feature's tracking files once a small change was merged; the one-page workflow recorded after the
    merge while the PR loop records before the PR; a stale pointer in `LANES.md`; "permissions" missing from the
    two-pass rule in two places; rule 6 exempted the whole contract and README; a wrong block count → fixed, tests first
  - R2 REVISE: acceptance=3 correctness=1 boundaries=5 modularity=5 evidence=4 simplicity=4 => 3.7. The R1 fix for
    Stop only worked for a session started on `main`, and it stopped checking feature code committed on `main`; the
    Merge steps wrote `COMPLETE` before looking at CI on `main`; old text in the bootstrap's intro, the branch list and
    `ADOPTION.md`; no reason for going over the file budget → fixed, tests first. Stop now counts what isn't committed
    plus commits made here since the session's start, without merges and the small-change branches
  - R3 REVISE: acceptance=3 correctness=1 boundaries=5 modularity=5 evidence=4 simplicity=4 => 3.67. That rule
    missed a squash merge where `origin/HEAD` isn't set, and it let feature code pushed on `main` through. Three
    rounds failed on guessing from history, so the guess is gone: Stop only leaves out the small change's own
    branch, as A4 says. Known limit: in that session it may still ask after the merge, each turn, until `/clear` (documented). Also:
    branch from `main`, and "one `IN PROGRESS`" is per lane
  - R4 PASS: acceptance=4 correctness=4 boundaries=5 modularity=5 evidence=4 simplicity=5 => 4.50. Open: a green CI run
    on all three systems with these fixes
PR review: `/code-review` on PR #15, three important, one nit
  - Fixed: the merge steps let a lane skip the queue; the contract and Session-completion had no exception for a small
    change; adding `--full` later could install `.claude/` on a repo that left it out
  - Not fixed (nit): Stop may ask again after a small change is merged: the known limit above
Simplicity pass (fresh context): 4; repeated lane and merge text cut (`reviews/F010-simplicity.md`)

## 2026-12-28 — simpler install and a context map (no feature id)
Branch: `docs/easy-install`, on top of F008's
Evidence:
  - The setup skill is `harness-bootstrap` (DEC-034); README: add the skill, tell the agent, commit
  - `docs/context.svg`: what loads into the context, and when. Sizes measured in a fresh install: 105 lines,
    5,547 characters before the first message (about 4 per token), of 139,650 in `.harness/`
  - `sh .harness/scripts/verify.sh` → all ok; `npx skills add` + `remove` from a local clone → 68 files set up

## 2026-12-28 — F008 gates that can't be passed by accident — COMPLETE
Branch: `chore/harness-f008-gates`, PR #11 (squash eec530f); its last review fixes in PR #12 (squash 3d0a414)
Proof: F008 PASS
Evidence: reproduce from the repo root
  - `sh .harness/scripts/verify.sh` → ok Lint, Test (full suite), Check boundaries, E2E; skip Typecheck (`n/a`)
  - `scripts/test-hooks.sh .claude/hooks .harness/githooks` → all ok; the new ones were red before their fix
  - `scripts/e2e.sh` → a repo without the Claude layer: adopted features commit, a new `COMPLETE` is blocked
    without its proof line and with a red suite, and commits with both
  - Both suites also in Docker: `python:3.12-alpine`, `python:3.12.16-slim-trixie`
  - A9, one live `claude -p` setup in auto mode, small JavaScript repo with tests (131 s, $0.88): Adopt mode, 68
    created, app code untouched, Commands table filled without a prompt, Lint, Test and Check boundaries ok. On a
    copy: the setup commits, a red test blocks a commit, and so does `COMPLETE` without a clear status and proof
  - In that run Claude didn't warn about `.claude/` before writing, though the skill told it to. With the warning
    as the skill's first step and its exact words, a second run ($0.46) skipped it too. So the script prints it
    now, before it writes (DEC-035); `scripts/e2e.sh` checks that. No third live run
  - Not tried live: the prompt before a filled-in Commands table changes on `chore/harness-*`
Checker rounds (fresh-context evaluator):
  - R1 REVISE: acceptance=1 correctness=1 boundaries=5 modularity=5 evidence=4 simplicity=4 => 3.33 (the gate took
    any "PASS" text, another feature's record, and a status word in a comment; Stop lost its checks for a child
    with an older `verify.sh`; the guard blocked users' own files; two leftovers of the same-session Checker)
    → fixed, tests first
  - R2 REVISE: acceptance=1 correctness=1 boundaries=5 modularity=5 evidence=4 simplicity=4 => 3.33 (a reopened
    feature passed on its old record; a second status in an item still switched the gate off; hooks that aren't
    executable gave no note; a third same-session Checker, in the goal loop) → fixed, tests first: the newest
    record counts, a reopened feature needs a new one, two statuses are an error instead of a guess
  - R3 REVISE: acceptance=2 correctness=1 boundaries=5 modularity=5 evidence=4 simplicity=4 => 3.50 (a sentence
    that quotes the verdict passed; own hooks that call one of our two gates counted as both; SessionStart
    disagreed with `verify.sh`; five small ones) → fixed, tests first: a verdict is a line of its own
  - R4 REVISE: acceptance=2 correctness=1 boundaries=5 modularity=5 evidence=4 simplicity=4 => 3.50 (a reopened
    feature passed on its old entry once that entry was edited; hooks linked to ours counted as off; two small
    ones) → fixed, tests first
  - After R4 the user chose one fixed `Proof:` line over reading the entry's text (DEC-032)
  - R5 PASS: acceptance=4 correctness=4 boundaries=5 modularity=5 evidence=4 simplicity=4 => 4.33, 1 of 2 (five
    small ones: other lefthook file names, a hook called through a variable, `deps:` text, linked ids, the PR
    review's context) → fixed
  - Found while testing that: on Alpine (git 2.54) the suite failed in about 4 of 170 runs. In two of them the gate
    took an old proof for a new one, because it read "git can't read the last commit" as "nothing there". Now it
    tries again, then blocks; 50 more runs passed, and 50 with git's background maintenance off. One failure was git's own `could not parse HEAD`; its cause
    isn't proven (that git repacks in the background after commits)
  - R6 REVISE: acceptance=3 correctness=1 boundaries=5 modularity=5 evidence=4 simplicity=4 => 3.67. Open: a hook
    config that names our gates counts as on though no installed hook calls them; an awk error on a ROADMAP.md
    that isn't UTF-8 opens the gate; SessionStart is silent when our hooks aren't executable. MAX_ROUNDS reached
  - The user allowed up to three more rounds. All three fixed, tests first, plus a read through the gates for the
    same mistake (an error read as "nothing there"), which found four more: an unreadable ROADMAP.md in the working
    tree, the edit guard when git can't read a file, `pre-commit`'s own start, and one tool's hook vouching for another's
  - R7 PASS: acceptance=4 correctness=4 boundaries=5 modularity=5 evidence=4 simplicity=4 => 4.33, 1 of 2. Fixed: the
    guard leaves the user's own `settings.json` alone until our hooks are in it; a ticked item with a symbol before
    its id. The other limits it found are B-DEBT-3
  - R8 REVISE: acceptance=2 correctness=1 boundaries=5 modularity=5 evidence=4 simplicity=4 => 3.50 (the guard blocked
    a user's own file under a name we use too, such as `.claude/rules/tests.md`; four small ones) → fixed, tests
    first: under `.claude/` it guards only files whose committed version names `.harness/`, as all of ours do
  - R9 PASS: acceptance=4 correctness=4 boundaries=5 modularity=5 evidence=4 simplicity=4 => 4.33. Enough here by the
    user's decision (DEC-033). After it only documents changed: the integration loop names the `Proof:` line, two more
    limits are in B-DEBT-3
PR review (PR 11, CI green on Ubuntu, macOS, Alpine):
  - `/code-review`: 7 findings, all fixed, tests first. The gates stopped legitimate work: status words in a title,
    ticked sub-tasks, a merge or pull that brings in features finished without a proof line, a rebase conflict on
    `chore/harness-*`, and texts that still named other branches for harness files. `/harness-record` wrote the proof
    line before the merge. A commands table with a leftover hole wasn't guarded
  - `/code-review` again: 8 findings, 7 fixed, tests first. Four came from guessing at roadmap prose: now the status
    is the one in backticks and sub-tasks never set it. Also a table with only `n/a` was locked, the commands table
    could change without a prompt on `chore/harness-*`, and the plugin version stayed 0.6.0. Not fixed:
    `git commit --amend` is compared with the commit it replaces (hint in the message, B-DEBT-3). PR 11 was
    merged (eec530f) before these; they came in with PR 12
  - Simplicity review: 4 of 5; all five cuts taken (SessionStart asks `--gates` instead of testing by itself)

## 2026-12-27 — F007 install as a skill (skills.sh) — COMPLETE
Branch: `chore/harness-f007-skill-install`, PR #9 (squash c49b611); every check green again on `main`
CI: green on all three on `main`: https://github.com/nimatrazmjo/harness-bootstrap/actions/runs/52205830648
Evidence: reproduce from the repo root
  - `sh .harness/scripts/verify.sh` → ok Lint, Test (full suite), Check boundaries, E2E; skip Typecheck (`n/a`)
  - `scripts/e2e.sh`, five new checks, red before the change: the skill's copy equals the bootstrap; its command
    writes the same files from the skill folder alone (path with a space, no `CLAUDE_*` set); with the folder not
    filled in it exits 1 and writes nothing; `--no-claude` works; the five daily skills are internal
  - `claude plugin validate .` → passed with warnings (no icon); LICENSE_MISSING is gone with the MIT license
  - By hand, skills CLI 1.12.2, in an empty git repo, R = `file://<a clone of this branch>` (the README's
    `@bootstrap` form is for GitHub names only), each with `npx -y skills`:
    `add R --list` → `bootstrap` only (was 6); `use R --skill bootstrap` → nothing left in the repo; the skill's
    command from the folder it prints → 68 created; `add R --skill bootstrap -a claude-code -a codex -y`, then
    the command → 68 created; `remove bootstrap -y` → leaves an empty `skills-lock.json`
  - Linux: `scripts/e2e.sh` and `scripts/test-hooks.sh .claude/hooks .harness/githooks` on a copy of the repo in
    `python:3.12-alpine` (plus git, bash, jq) and `python:3.12.16-slim-trixie` (plus git, jq) → all ok
  - From GitHub, `main`: `npx -y skills use nimatrazmjo/harness-bootstrap@bootstrap`, and `add
    nimatrazmjo/harness-bootstrap -a claude-code -a codex -y` → one skill found; its command → 68 created, same
    files both ways; the README's `curl` gives the same file as the skill's copy
  - Two real Claude Code 2.1.358 sessions, `claude -p` in auto mode, asked to "Set up the build harness":
    - empty repo, the prompt from `skills use`: found the files, named the `.claude/` changes first, 68 created,
      self-check run; the result equals a plain scaffold plus a `.gitignore` (30 s, $0.44)
    - small Python app with tests, `CLAUDE.md` and settings, after `skills add`: Adopt mode; 66 created, 1 appended,
      settings merged with the app's rule kept; app code untouched; two real features recorded as adopted, one
      proposal marked as unconfirmed (132 s, $1.06). It didn't clearly announce the `.claude/` changes first. The
      Commands table stayed open: the merged settings ask before that edit, and nobody was there to say yes. With
      the rows it proposed (filled in by hand on a copy): Test and Check boundaries ok, and a red test blocks a commit
Not tested: another agent than Claude Code following the skill; an interactive `--agent claude-code` start
Checker rounds (fresh-context evaluator):
  - R1 REVISE: acceptance=1 correctness=1 boundaries=5 modularity=5 evidence=4 simplicity=5 => 3.5 (the skill's
    missing-file check exited 2 on GNU systems, so E2E was red on Ubuntu; README's first route didn't say what to
    tell the agent; `effort` dropped without a reason) → fixed; both suites now also run in Debian and Alpine
    containers before a round
  - R2 PASS: acceptance=4 correctness=5 boundaries=5 modularity=5 evidence=4 simplicity=5 => 4.67 (not blocking:
    evidence without exact commands → added; then the license, A9)
  - R3 PASS: acceptance=4 correctness=5 boundaries=5 modularity=5 evidence=5 simplicity=5 => 4.83, 2 of 2
  - Proof: F007 PASS
Review of PR #9: `/code-review` → `--no-claude` at the end of the skill's command was a syntax error, from the R1
  fix → fixed, test first
  Simplicity review (4) → three cuts made. Kept: the clear not-found message, the skill's requirements line,
  `.gitattributes`, and the corrected reason in F004's entry (GitHub's own message confirms it)

## 2026-12-27 — F004 boundary check + CI — COMPLETE
Branch: `chore/harness-f004-boundary-ci`, PR #6 (squash 9d522d7); every check green again on `main`
CI: `.github/workflows/verify.yml`; https://github.com/nimatrazmjo/harness-bootstrap/pull/6. Green on all three:
  https://github.com/nimatrazmjo/harness-bootstrap/actions/runs/52185973709 (817fefc, the merged commit; macOS on a
  second try: GitHub had no free macOS runner for the first). On `main`:
  https://github.com/nimatrazmjo/harness-bootstrap/actions/runs/52188816690
Required on `main`: ruleset "CI checks on main", the three `verify` jobs; admins can bypass it
Evidence: reproduce from the repo root
  - `sh .harness/scripts/verify.sh` → ok Lint, Test (full suite), Check boundaries, E2E; skip Typecheck
    (`n/a`); exit 0
  - `python3 -I scripts/check-architecture.py` → "8 boundary rules hold"; also with macOS' own Python 3.9
  - `scripts/test-architecture.sh` → 55 checks: every rule broken in a copy of the repo is red and names the
    file and the rule; quotes, paths and Windows line endings are not violations
  - `scripts/e2e.sh` → 48 checks; four static ones moved to the boundary check
  - The real Claude hook here, for an edit that adds `COMPLETE` to `ROADMAP.md`: exit 0; with README's "(68
    total)" changed to 67: exit 2, and it names README.md and rule 2
  - Found by it: `graph.json` had a `stop` node that the table in `graph/workflow-graph.md` left out → added
  - The Alpine job's own command, run locally → 3 rows ok. Its first run found a pointer that only macOS
    resolved (`agents.md`, wrong case) → reworded
  - First CI run on PR #6: Ubuntu and Alpine green, macOS red: Homebrew's Python has its standard library
    behind a symlink, which rule 8 took for a dependency → fixed
  - Red proof: draft https://github.com/nimatrazmjo/harness-bootstrap/pull/7 (closed) with one broken rule and one failing test → red on Ubuntu, macOS and Alpine,
    and the log names the file and the rule. It didn't name the test: `verify.sh` shows the last 40 lines, and
    the full log stayed on the runner → CI prints it when a check is red
    (proved with the workflow's commands on a broken local clone, not yet by a red run on GitHub)
Checker rounds (fresh-context evaluator):
  - R1 REVISE: acceptance=3 correctness=1 boundaries=5 modularity=5 evidence=3 simplicity=4 => 3.5 (rule 8
    missed `import re, yaml` and imports inside a function; a queued run on `main` could be replaced; two
    vendors missing; over budget without a reason; stale handoff files) → fixed, tests first
  - R2 REVISE: acceptance=3 correctness=1 boundaries=5 modularity=5 evidence=4 simplicity=5 => 3.83 (two more
    vendors and one more file count missing; two unclear messages; stale PR text) → fixed, tests first, after a
    search of all docs for tool names and counts: two needless numbers removed, three more places checked
  - R3 REVISE: acceptance=3 correctness=1 boundaries=5 modularity=5 evidence=4 simplicity=4 => 3.67 (rule 8
    didn't look at shipped Python files, subfolders or manifests outside the root; an installed package could
    pass as standard library; one more count; two tracebacks) → fixed, tests first: it now reads every file git
    knows and every shipped block
  - R4 PASS: acceptance=4 correctness=4 boundaries=5 modularity=5 evidence=4 simplicity=4 => 4.33 (not
    blocking: rule 6 skipped a table row in another notation → fixed before R5)
  - R5 PASS: acceptance=4 correctness=4 boundaries=5 modularity=5 evidence=4 simplicity=4 => 4.33, 2 of 2
Known limits (R5, not blocking): an absurdly nested `graph.json` ends in a traceback (still red); renamed
  scaffold markers are caught by `scripts/e2e.sh`, not by rule 8; the count in `product/PRODUCT.md` isn't checked
Not run on PR #6: `/code-review` and the simplicity review; the user asked to merge after two Checker passes

## 2026-12-27 — F006 root orchestrator for several git repos — COMPLETE
Branch: `chore/harness-f006-orchestrator`, PR #4 (squash 3df75d1); Lint, Test and E2E green again on `main`
CI: <F004>
Evidence: reproduce from the repo root
  - `sh .harness/scripts/verify.sh` → ok Lint, Test (full suite), E2E; skip Typecheck (`n/a`), Check
    boundaries (F004); exit 0
  - `scripts/test-hooks.sh` → 196 checks, 115 of them new: a check that runs itself; a root over two repos
    (order, commit, skipped rows, red / missing / harness-less / commit-less child, bad lists, a child that
    lists its root); Stop, SessionStart and the machinery block across repos, also after a `cd`. The older
    81 now run with the empty list that ships.
  - `scripts/e2e.sh` → 52 checks, 10 of them new: a root with backend, frontend, platform and k8s, scaffolded
    with the documented command. A broken backend stops the root session by name; an API change the frontend
    missed turns the combined check red while every repo is green; a child cloned alone still works.
  - Linux: both suites also pass on Alpine and on Debian (`python:3.12.16-slim-trixie`, `apt-get install git
    jq` instead of `apk`): `docker run --rm -v "$PWD:/src:ro" python:3.12-alpine sh -c 'apk add -q git bash
    jq; cp -R /src /w; cd /w; bash scripts/test-hooks.sh .claude/hooks .harness/githooks && bash
    scripts/e2e.sh'`
  - The tests can fail. In a copy, each of these turns `scripts/test-hooks.sh` red: in `verify.sh`, drop the
    circle message, the `d[i] in done` test, `red=1` for a missing child, the skipped rows, `+ changes`, or
    the `$# -eq 0` condition; in `stop.sh`, drop `In $repo:` or `root=$main`; in `session-start.sh`, don't
    start the children; in `pre-tool.sh`, `git rev-parse` without `-C "$dir"`.
  - Not tried: a live Claude session in a root, and an agent following the setup steps.
  - Known limit: after a `cd` into a worktree of a child, Stop checks that worktree only, not the root.
  - Known limit: a child that is itself a root: Stop in the top root doesn't check its children; the full
    `verify.sh` does.
  - Known limit: a full root run from the user's own git hook inherits git's `GIT_*` variables, so the commit
    and `+ changes` on the child lines are wrong there. The shipped git hooks don't do this.
Checker rounds (fresh-context evaluator):
  - R1 REVISE: acceptance=1 correctness=1 boundaries=5 modularity=5 evidence=4 simplicity=5 => 3.5 (Stop
    left the other repos unguarded after a `cd` into a child; a mistake in the list switched the gates off
    without a word; missing edge tests; over budget without a reason) → fixed, tests first
  - R2 REVISE: acceptance=1 correctness=1 boundaries=5 modularity=5 evidence=4 simplicity=5 => 3.5 (R1's `cd`
    fix also caught repos that aren't roots, since the file ships with every install; merge order not tied to
    `Depends on`; clone command broke on a space; a child without a harness not named at start) → fixed,
    tests first, and the older tests now run with the shipped file
  - R3 REVISE: acceptance=1 correctness=1 boundaries=5 modularity=5 evidence=4 simplicity=5 => 3.5 (Stop
    nagged about a child left unfinished before the session; an exported `CDPATH` led to another folder, so
    a red child showed green; stale phase header) → fixed, tests first
  - R4 REVISE: acceptance=2 correctness=2 boundaries=5 modularity=5 evidence=4 simplicity=5 => 3.8 (a child's
    long output hid which check failed; its log path pointed into the root; budget reason covered one file;
    lanes in a root undocumented; two cosmetic) → fixed, tests first
  - R5 REVISE: acceptance=2 correctness=2 boundaries=5 modularity=5 evidence=4 simplicity=5 => 3.8 (Stop blocked
    without a reason in a repo whose `verify.sh` is older than these hooks; a row with a missing cell lost its
    dependency; no branch name on a detached child; a root without a commit untested) → fixed, tests first.
    Two passes in a row no longer fit in MAX_ROUNDS: the user allowed up to four more rounds (R6–R9)
  - R6 PASS: acceptance=4 correctness=4 boundaries=5 modularity=5 evidence=5 simplicity=4 => 4.5 (not
    blocking: Stop didn't tell the root's findings from a child's; setup didn't say the root is greenfield)
    → both fixed before R7
  - R7 PASS: acceptance=5 correctness=4 boundaries=5 modularity=5 evidence=4 simplicity=4 => 4.5 (not
    blocking: the last two known limits above) → PASS 2 of 2
PR review: PR #4, `reviews/F006-review.md` and `reviews/F006-simplicity.md`; these changes came after R7 and
were not scored by the Checker

## 2026-12-26 — F005 context-efficient harness — COMPLETE
Branch: `chore/harness-f005-context-budget`, PR #2 (squash 6711bea); follow-up `chore/harness-f005-followup`
CI: <F004>
Evidence: reproduce from the repo root
  - `sh .harness/scripts/verify.sh` → ok Lint (JSON + shellcheck), Test (full suite), E2E; skip Typecheck
    (`n/a`), Check boundaries (F004); exit 0. By row:
  - Test: `scripts/check-refs.py .` → 0 broken pointers; `scripts/test-hooks.sh` → 81 checks. New:
    `verify.sh` (4,000 green lines → one; red → last 40, full log on disk; `n/a` skips whatever follows
    it; a missing or reformatted row is red; escaped pipe; subdirectory; no stdin), the Stop hook
    (silent when green, red blocks with the error, tree unchanged since session start or the last
    green run not re-checked; an edit made during the checks is; a new file renamed, edited or a line moved to the next one is re-checked, and so is an
    edit the user's own diff tool hides) and the SessionStart banner (state with its notes, next step,
    short even when the state file isn't).
  - E2E: `bash scripts/e2e.sh` → 42 checks on the command the document gives:
    - empty repo → 67 created (45 + 16 + 6), hooks work; again → 0 created, 67 skipped, tree unchanged
    - own `CLAUDE.md`, `.claude/settings.json`, git hook → 65 created, 1 appended, 1 skipped; user text
      kept, user hook still in charge
    - `--no-claude` → 51; unwritable `.claude/` → 51 created, 16 refused by name, exit 1
    - malformed input → 2 created, 5 named, nothing outside the repo, exit 1; a download cut off before
      the files → exit 1
    - symlinked and dangling entry files; Windows line endings
    - every unfilled copy in this repo equals its block; both contracts within 60 lines; the lines an
      agent is told to read end at the MACHINERY banner
  - Linux: both suites also pass on Alpine (busybox) and on Debian (`python:3.12.16-slim-trixie`: dash,
    mawk; `apt-get install git jq`), without a git identity: `docker run --rm -v "$PWD:/src:ro"
    python:3.12-alpine sh -c 'apk add -q git bash jq; cp -R /src /w; cd /w; bash scripts/test-hooks.sh
    .claude/hooks .harness/githooks && bash scripts/e2e.sh'`
  - The tests can fail. In a copy of the repo each of these turns E2E red: `if not
    os.path.lexists(target):` → `if True:` in the scaffold script; dropping its `".." not in
    path.split("/")` guard; making `--no-claude` a no-op; adding a line to `.claude/hooks/stop.sh`.
  - Context cost, lines / bytes: `cat <files> | wc -lc` in a fresh scaffold of `main` and of this branch.
    Read at start, before: `PROJECT_STATE LANES CURRENT_TASK ROADMAP phases/* DECISIONS BLOCKERS
    SESSION-CHECKLIST`; after: `PROJECT_STATE CURRENT_TASK SESSION-CHECKLIST phases/*`
    | | before | after |
    |---|---|---|
    | loaded every session (`CLAUDE.md` + contract + `rules/context.md`) | 177 / 12,081 | 69 / 4,098 |
    | SessionStart hook output (now the whole state file, was parts) | 36 / 1,586 | 35 / 1,362 |
    | read at session start | 8 files, 279 / 13,581 | 4 files, 106 / 5,039 |
    | bootstrap an agent reads to scaffold | 3,480 / 193,640 | 315 / 18,428 |
    | a green suite that prints 4,000 lines | 4,000 / 30,893 | 1 / 24 |
  - Found in use: with Windows line endings the scaffold command matched nothing and exited 0; the Stop
    hook missed a renamed new file. Both fixed, both tested.
  - Not measured: whether agents follow the shorter contract better (`claude plugin eval` with and
    without costs usage; ask first).
Checker rounds (fresh-context evaluator):
  - R1 REVISE: acceptance=3 correctness=3 boundaries=5 modularity=5 evidence=3 simplicity=4 => 3.83
    (install cases untested in the repo and unrecorded; copies could drift unnoticed; also a
    reformatted Commands row silently skipped a gate) → `scripts/e2e.sh`, `verify.sh` fails closed
  - R2 REVISE: acceptance=3 correctness=1 boundaries=5 modularity=5 evidence=4 simplicity=4 => 3.67
    (an `n/a` row with a backticked note ran the note; the Stop hook re-ran after an auto-fixing lint;
    read order copied in RUNTIME-CONTINUITY; ADOPTION stale) → fixed, tests first
  - R3 PASS: acceptance=4 correctness=4 boundaries=5 modularity=5 evidence=4 simplicity=4 => 4.33
    (non-blocking: a new file named `-…` hid edits to other new files from the Stop hook; the start
    banner left out the state file's notes; PROJECT_STATE hinted at its own next step; one stale
    number here) → all fixed, tests first
  - R4 PASS: acceptance=5 correctness=4 boundaries=5 modularity=5 evidence=4 simplicity=4 => 4.50
    (non-blocking: a line moved from one new file to the next escaped the Stop hook; the scaffold
    exited 0 when it found no block; `scripts/scaffold.py` only forwards) → first two fixed, tests
    first; the wrapper is the user's call
  - After R4, so not scored by a Checker: those two fixes, `--no-ext-diff` in the Stop hook, and test
    portability (git identity, busybox `diff`). For the PR review to look at.
PR review: round 1, 7 findings, all fixed → `reviews/F005-review.md`. Simplicity pass: 4 of 5, all
  cuts made → `reviews/F005-simplicity.md`
  Round 2 ran after the merge: 6 findings, fixed in the follow-up, together with the simplicity cuts, which
  missed the merge.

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
