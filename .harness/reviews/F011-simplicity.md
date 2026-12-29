# F011 — simplicity pass (fresh context): 4

1. Unused extra test run in the grader -> cut.
2. `turns`, never reported -> cut.
3. Git identity set twice -> set once, in the repo.
4. Adopt's staged folder moved -> built in place.
5. `hooks` parameter -> moved to the one caller.
6. Redundant "nothing checks your code" test -> cut.
7. Two Python paths -> one.
8. `changed()` branches -> one body.
9. Test command spelled twice -> kept: the failing-run cases must not go through the success helper.
10. The resume test could not fail -> fixed.
11. One-value set in the proxy -> kept: an allow list reads as one.
