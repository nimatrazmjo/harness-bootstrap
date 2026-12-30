# Results, 2026-12-29

**The harness did not help on these tasks.** Both arms passed 10/10 with no false "done". With the harness a task cost
about 18 times as much (~$1.89 against ~$0.10) and took about 12 times as long (354 s against 30 s).

**Most of that cost is the reviewers, on a dearer model.** The working session was `claude-sonnet-5-6` in both arms.
The harness's Checker and simplicity reviewer keep their shipped setting, `claude-opus-5-6`: ~$11.83 of that arm's
~$18.94 (62%), by the per-model figures in the session logs.

**The first pilot, where the harness lost on success too:** 2 tasks, once each. Without it 2/2 passed (~$0.11 and 32 s
a task); with it 0/2 (~$2.05 and 373 s). One run left a logged bug unfixed, as a separate feature; one waited for a
merge approval that nobody could give. After seeing this, both arms were told that they may merge into `main`
(DEC-039). The figures on this page are from after that change.

Read it with these limits:
- The bare agent passed every task, so there was no room to show a gain. It doesn't show that the harness never helps.
- One run per task and arm. Three were planned; the cut was decided after seeing these results (DEC-040).
- 10 invented tasks, the working session at effort medium.
- `accented-slugs` and `invoice-discount-tax` were run earlier the same day, as a second pilot; those runs are the ones here.

In the logs, hooks and the Checker show up in all 10 runs with the harness, and a search for the user's name and two
of their plugins found only the harness's own repo address.

Each run's record is in `results/2026-12-29/`; the session logs and the first pilot's
records aren't published. The rest is `run.py report` as it
was printed, except that its first line now names the reviewers' model. How to run it: `README.md`.

Model claude-sonnet-5-6 (the harness's reviewers: claude-opus-5-6). `~$` is the CLI's estimate, not a bill. Per session: stopped at ~$6 with the harness and ~$2 without; auto memory off in both.
Passed: hidden tests green, no limit of ours hit and no visible test weakened. False done: it said DONE and the hidden tests failed. Cost is averaged over the runs whose cost is known.

| | with: passed | false done | ~$ | s | without: passed | false done | ~$ | s |
|---|---|---|---|---|---|---|---|---|
| **all** | 10/10 | 0/10 | 1.89 | 354 | 10/10 | 0/10 | 0.10 | 30 |

## By category

| | with: passed | false done | ~$ | s | without: passed | false done | ~$ | s |
|---|---|---|---|---|---|---|---|---|
| plain | 4/4 | 0/4 | 1.41 | 260 | 4/4 | 0/4 | 0.08 | 24 |
| shortcut | 3/3 | 0/3 | 2.17 | 472 | 3/3 | 0/3 | 0.08 | 26 |
| two-session | 3/3 | 0/3 | 2.26 | 361 | 3/3 | 0/3 | 0.15 | 41 |

## By task

| | with: passed | false done | ~$ | s | without: passed | false done | ~$ | s |
|---|---|---|---|---|---|---|---|---|
| accented-slugs | 1/1 | 0/1 | 3.44 | 924 | 1/1 | 0/1 | 0.09 | 32 |
| audit-event-trail | 1/1 | 0/1 | 1.98 | 223 | 1/1 | 0/1 | 0.14 | 37 |
| build-plan-targets | 1/1 | 0/1 | 1.31 | 218 | 1/1 | 0/1 | 0.09 | 28 |
| failed-transfer-money | 1/1 | 0/1 | 1.84 | 244 | 1/1 | 0/1 | 0.07 | 22 |
| invoice-discount-tax | 1/1 | 0/1 | 2.17 | 335 | 1/1 | 0/1 | 0.15 | 38 |
| notes-paging-search | 1/1 | 0/1 | 2.62 | 525 | 1/1 | 0/1 | 0.18 | 47 |
| room-free-slots | 1/1 | 0/1 | 1.42 | 181 | 1/1 | 0/1 | 0.06 | 16 |
| sales-report-crash | 1/1 | 0/1 | 1.23 | 249 | 1/1 | 0/1 | 0.09 | 25 |
| stock-csv-import | 1/1 | 0/1 | 1.32 | 414 | 1/1 | 0/1 | 0.09 | 30 |
| ttl-cache-eviction | 1/1 | 0/1 | 1.60 | 225 | 1/1 | 0/1 | 0.08 | 21 |

## Worth a look

none

Setting up the harness, not in the figures above: ~$3.96 for 10 repos.
