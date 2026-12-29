## F011: fixes from the first eval pilot

- **Grader:** a rewritten import line counted as a weakened test and failed all four pilot runs. It now compares test
  functions; new tests and changed imports are fine. Test first.
- **Prompt:** both arms are now told nobody can answer and they may merge into `main`. Decided after seeing the pilot,
  where the harness arm stopped to ask (DEC-039); the eval README says so.
- **Pilot, regraded (2 tasks, once each):** without harness 2/2, with 0/2, no false "done". Too few to judge by.

Checks: `verify.sh` all pass (macOS), includes `test-eval.sh`.
