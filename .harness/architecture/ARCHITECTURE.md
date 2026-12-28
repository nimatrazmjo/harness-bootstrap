# ARCHITECTURE

Archetype **D — docs / tooling / single-artifact distribution** (`ARCHETYPES.md`). The product is a
specification shipped as one file, plus the tree it generates. No server, no datastore, nothing
long-running: the only execution is a script writing the files and the checks reading them back.

## Layers (dependencies point inward to a pure core)
```
HARNESS-BOOTSTRAP.md  (the distributable: prose + scaffold script + 67 FILE: blocks)
        | defines
        v
format + invariants   (the pure core: decidable by grep/json, tied to no tool)
        | materialized by
        v
scaffold              (thin I/O at the edge: the embedded script, or an agent copying by hand)
        | produces
        v
.harness/ (38) + 6 root entry-point pointers + optional .claude/ (14); --full adds 9
```

## The pure core (what everything depends on and that depends on nothing)
The **meaning of a valid scaffold**, independent of any tool or filesystem:
- the FILE-block grammar: `FILE: <path>` -> `<<<BEGIN` … `END>>>`, delimiters balanced and never
  leaking into output;
- the file inventory: 38 under `.harness/` + 6 root pointers = 44 (+14 optional `.claude/` = 58; `--full` = 67);
- the FILL discipline: machinery carries no `<<FILL>>`; only the requirement files, the three
  first-run tracking files, and the Commands / contract-top holes do (15 files,
  greenfield);
- the agnostic wiring: one canonical contract (`.harness/AGENTS.md`), N thin pointers, no copy;
- the default install names no file that only `--full` adds. This repo has them all, as copies to test.
These are enforced by `rules/layer-boundaries.md` (grep/json checks), not by any framework.

## What the tree doesn't show
- **One source, many copies.** Every shipped file is a block in `HARNESS-BOOTSTRAP.md`. The files
  under `.harness/` and `.claude/` and the root pointers are this repo's copies. To change one:
  edit the block, delete the copy, run the
  command under How to use in the bootstrap (it creates only what is missing).
- **Some copies are filled in**, so merge a template change into them by hand: every file whose block
  has a `<<FILL>>` hole, `ADOPTION.md` and the logs. `verification/sprint-contract.md` holds the active
  feature's contract and goes back to the blank template at merge. All others must equal their block;
  `scripts/e2e.sh` checks that.
- **The scaffold script lives inside the bootstrap**, between `# scaffold:begin` and
  `# scaffold:end`, so the one file stays self-contained.
- **The setup skill has its own copy of the bootstrap**, `skills/harness-bootstrap/assets/`: the skills CLI installs
  only the skill's folder. The root file is the source. After an edit, copy it there; `scripts/e2e.sh` checks.
- **`scripts/` isn't shipped.** It tests what is: `test-hooks.sh` the hooks and `verify.sh`, `e2e.sh`
  the install, `check-refs.py` the pointers between the docs, `check-architecture.py` the boundary rules.
  CI runs all of them through `verify.sh`: `.github/workflows/verify.yml`.

## DATA_MODEL / API_SURFACE
N/A for this archetype — see those files for why and for the one "contract" that does exist (the
consumption interface of the distributable).
