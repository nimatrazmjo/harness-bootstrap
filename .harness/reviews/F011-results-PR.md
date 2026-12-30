Publishes the F011 results: harness vs bare agent, 10 tasks, one run each.

- Both 10/10, no false "done". With harness: ~18x cost, ~12x time.
- 62% of harness-arm cost: reviewers on `claude-opus-5-6`.
- Pilot 1: harness 0/2, bare 2/2; merge permission added after (DEC-039).
- Acceptance changed from 3 runs to 1, decided after seeing results (DEC-040).
- Page: `evals/value/RESULTS.md`; per-run records in `evals/value/results/`.

Checker: R2 PASS 4.7. `verify.sh` green locally.
