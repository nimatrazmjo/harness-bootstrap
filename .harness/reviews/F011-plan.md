# F011 plan (approved 2026-12-28) — does the harness help?

From two expert passes (eval method; harness and cost). Nothing paid has run. Prices and CLI behaviour are their lookups.

## Design
- 10 invented tasks x (with, without) x 3 = 60 runs. 4 plain, 3 across two sessions, 3 with a tempting shortcut.
- A fresh context that hasn't seen the harness writes the tasks and hidden tests. Frozen, with metrics, before any run.
- Two sessions: second is a new session (no resume), same prompt, needs something said only in the first.
- Without: same seed, same prompt, local remote, a README with the test command. With: adopt once per seed, no hand fixes, commands table checked, frozen.
- One disposable container per run: empty home, only the work repo, network to the API only, pinned CLI. Never `--bare`.
- Hidden tests never enter the agent's container; grading happens in another one, with the original tests restored.
- Model `claude-sonnet-5-6`, effort medium. The harness's own reviewers stay as shipped (Opus): disclosed.
- Runs interleaved. A budget or turn limit hit, or stopping to ask a human, counts as not done (asks reported apart).

## Report
Hidden-test success and false "done" rate (both primary), cost, time, tampering, setup cost apart.
Per category and per task, raw runs published. The unit is the task (10): only large gaps (about 30 points) show.
Never claim "no effect". README line about `claude plugin eval` measuring value goes.

## Usage limits (subscription, no API key)
- Token from `claude setup-token`, made and kept by the user in their own terminal, never in chat or the repo. The user
  starts the runs there. The agent in the container can read it: network limited to Anthropic; revoke after.
- Dollar figures are the CLI's estimate, not a bill: report them as that. What is really used up is plan limits.
- Safety stops per run, on the estimate: $6 with the harness, $2 without; a turn limit and a timeout too.
- A run cut by a plan limit is not a failure: it runs again later. The runner resumes where it stopped.
- Pilot (4 runs) first; its usage decides if and how fast the 60 runs go.

## Steps
1. Runner + grader, tested with a stand-in agent (free). 2. Tasks. 3. Pilot (your OK). 4. Full run (your OK). 5. Publish.
