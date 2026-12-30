# Does the harness help?

Each task in `tasks/` runs with the harness and without it, and hidden tests decide. `claude plugin eval` doesn't
answer this: its case only checks that setup writes files.

**Results (2026-12-29): no gain on these 10 tasks, at about 18 times the cost. `RESULTS.md`.**

## Run it
Needs Docker, `python3` and a Claude subscription. In your own terminal:

First, for free (no token, nothing reaches your plan): `python3 evals/value/run.py check` must end with exit 0.

```sh
claude setup-token                       # prints a long-lived token; don't paste it anywhere else
export CLAUDE_CODE_OAUTH_TOKEN=<token>
T=accented-slugs,invoice-discount-tax    # the pilot: one shortcut task, one two-session task
python3 evals/value/run.py adopt --tasks $T
python3 evals/value/run.py run --tasks $T
python3 evals/value/run.py report
```

**The most it can use**, on the CLI's estimate and only if every session ran into its stop: about $30 for the pilot
and $342 for the full set (setup $3 per task; a session $6 with the harness, $2 without).
Runs repeated after a plan limit, and setups repeated after a stop, come on top. Measured on 2026-12-29: ~$20 for 20 runs (one per task and arm) plus ~$4 of
setup, on the same estimate.

The full set is all tasks with `--repeats 3`: 60 runs. Both use your plan's limits. At a limit the runner stops;
run the same command again later and it goes on. Revoke the token when you are done. Run one `run.py` at a time (they share a
proxy and folders). Keep the computer awake
(macOS: put `caffeinate -i` before the command).

After the pilot, check in `out/runs/*/session*.log` that the harness's hooks ran, that its Checker started, and
that no settings of yours show up, and that no session said `DONE` and then ended on something else (that would not
count as a claim).

## What a run is
- A fresh repo from `seed/`, with a local remote. The harness arm starts from a copy where setup already ran
  (`adopt`, once per task, nothing fixed by hand).
- The same prompt in both arms; it says that nobody can answer and that the agent may merge into `main` itself, and
  ends by asking for `DONE` or `NOT DONE`. The permission was added after the first pilot (below). A two-session task is two new
  sessions that share only the repo: each gets an empty home, and auto memory is off in both arms.
- The arms don't get the same allowance: a session stops at about $6 with the harness, which pays for its
  reviewers, and $2 without.
- The agent runs in a throwaway container: only its repo mounted, and a proxy that lets it reach the Claude API
  and nothing else, not your machine either (needs Docker 28 or later). It runs without permission prompts there, and only there. It can read the token.
- Grading runs in another container without a network. Hidden tests are copied in only then, and the visible
  tests are put back as they were. If nothing is uncommitted and a branch that was never
  merged is as new as what is checked out, that branch is graded.
- A session also stops after 30 minutes or 100 turns. If you change the runner, the harness or a task after the
  pilot, delete `out/runs` before the full set: finished runs are kept, and only the report warns.
- Removing or changing a function of a visible test file, or adding a skip or an early exit, counts as not passed.
  New tests and changed imports don't.
- A limit of turns, time or estimated spend counts as not passed. A plan limit or a failed start doesn't count:
  the run happens again later. A run that timed out has no known cost and is left out of the cost average.
- The report compares only task and round pairs that both arms finished, and warns when results come from
  different versions of the runner, harness or task.

## First pilot (2026-12-28): 2 tasks, once each
Before the permission to merge was in the prompt: without the harness 2/2 passed (~$0.11 and 32 s a task), with it
0/2 (~$2.05 and 373 s); no false "done" in either. With the harness, one run left a bug unfixed that setup had logged
as a separate feature, and one waited for a merge approval that nobody could give. Too few runs to judge by; the raw
logs aren't published.

## What it can show
Model `claude-sonnet-5-6`, effort medium; the harness's own reviewers keep their shipped settings. With 10 tasks
only a large difference will show, and it holds for these invented tasks and this model. Dollar figures are the
CLI's estimate, not a bill.
