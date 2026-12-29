# Layer Boundaries

The enforceable rules behind `architecture/ARCHITECTURE.md`. Each is phrased so a grep/JSON
check can decide it. `scripts/check-architecture.py` decides all but rule 7, `scripts/e2e.sh` decides
that one, and a violation blocks "done".

> Real rules, written at adoption from the structure the code already follows (archetype D).
> check-architecture is therefore an **enforcing gate** here, not a no-op.

## Allowed dependency direction
```
HARNESS-BOOTSTRAP.md (artifact)  ->  format + invariants (pure core)  ->  (nothing)
extraction / scaffold (I/O edge) ->  may read the artifact + write the tree
                                     the core may NOT import the edge
```
The pure core — the FILE-block grammar, the delimiter contract, the file inventory, the FILL
discipline, the agnostic wiring — depends on nothing (no tool, no filesystem, no network).
Everything else depends on it.

## The rules (each checkable)
1. **Delimiter integrity.** In `HARNESS-BOOTSTRAP.md`, `count('^FILE: ') == count('^<<<BEGIN$') ==
   count('^END>>>$')`. No generated file under `.harness/` or any root pointer contains a
   **standalone** `<<<BEGIN` / `END>>>` line — grep `'^<<<BEGIN$'` / `'^END>>>$'` (no
   transcription leak). A backticked mention of the token in prose — e.g. this very file
   documenting the format — is not a leak.
2. **File inventory.** Scaffolding yields exactly 38 files under `.harness/` + 6 root
   entry-point pointers = 44, or 58 with the optional `.claude/` layer's 14. `--full` adds 9 = 67.
3. **FILL discipline.** No file contains an unfilled `<<FILL`-colon placeholder (the blank the
   bootstrap leaves for the requirement files, the three first-run tracking files, and the
   `SESSION-CHECKLIST.md` Commands / `AGENTS.md` top lines holes — 15 files in greenfield, and
   `RUNTIME-CONTINUITY.md` with `--full`) outside that set. In this
   adopted repo they are all filled, so a scan for the colon-form marker returns nothing. A
   backticked mention of the token in prose — like this rule — is documentation, not a marker.
4. **Canonical contract is vendor-neutral.** `.harness/AGENTS.md` names no single vendor's tool
   as *the* tool; vendor names appear only in the root pointer files and the agnostic
   explanation. No rule inside the contract is tool-exclusive.
5. **Pointers don't fork the contract.** Every root entry-point file references
   `.harness/AGENTS.md` and contains no rule the contract doesn't — they are redirects, not
   copies.
6. **The default stands alone.** No file of the default install names a file that only `--full` adds, except
   `README.md`, the contract's one row about them, and scripts and settings, which work without them.
7. **Idempotent + non-clobbering.** Re-running the bootstrap never overwrites an existing file
   (it skips and reports); re-extraction is safe.
8. **No new runtime dependency.** The artifact stays runnable with only git + a POSIX shell +
   python3 (stdlib). Adding a dependency is a violation unless justified in the sprint contract. The programs in
   `evals/value/tasks/` are test data, not checked.
9. **Context budget.** `.harness/AGENTS.md` is at most 60 lines, as shipped and as filled. It holds
   only what applies to every session; the rest sits behind its "Read when" table (DEC-018).

## Rationale
The one boundary that matters most: **the format + invariants are the single source of truth,
and they are tool-free.** Every leak of a vendor assumption into the contract, or of content
into a machinery file, forks that truth and breaks portability.

## How to check
`python3 -I scripts/check-architecture.py` names the file and the rule of each violation. It is the Check
boundaries row of `verify.sh`, so it runs in CI and before a feature is marked `COMPLETE`. Its own tests:
`scripts/test-architecture.sh`. Change a rule here and there together.
