# F006 — simplicity pass (PR #4, 2026-12-27)

Fresh-context pass at 171a9c6. Score 4 of 5, no structural problems. The user decided on the cuts.

| # | Cut | Result |
|---|---|---|
| 1 | `verify.sh`: no separate branch for a broken list | done; the repos it does name are still checked, with a test |
| 2 | 16 infra deny rules → 8 with a `*` inside the word | declined: harder to read, and they match unrelated words |
| 3 | `stop.sh`: `common()` → `[ -d "$root/.git" ]` | done; with a broken list, Stop in a lane of a child checks that lane but doesn't mention the list |
| 4 | `stop.sh`: no "In the root:" heading | declined: the root's findings read as a child's (Checker R6) |
| 5 | `session-start.sh`: `tee` instead of a copy; one message for "not a git repo" and "no harness" | first half done; the messages stay apart, since the fixes differ |
| 6 | a list check that ran twice per case in `scripts/test-hooks.sh` | done, 6 fewer runs |
