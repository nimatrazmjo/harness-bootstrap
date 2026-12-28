# F010 — simplicity pass (fresh context): 4

1. `KNOW_THEM`, one entry -> inlined.
2. `if extras else set()` -> kept: without it a broken bootstrap gives a traceback, not a rule message.
3. Counts checked in `API_SURFACE.md` and the diagram line -> kept: the numbers stay, so their check stays.
4. e2e's default pointer check -> kept: the one direct check of what a user gets.
5. Two arms in `stop.sh` -> one.
6. Lane bullets said elsewhere -> cut; "the earlier claim wins" moved to Claim protocol.
7. "No-op when `MAX_LANES=1`" -> cut.
8. Integrator role bullets -> cut.
9. Merge sentence in harness-record -> cut.
10. "The next feature starts after that" -> cut.
11. Boundary sentence in the workflow page -> cut.
12. `COMPLETE` rule repeated in `roles.md` -> cut.
