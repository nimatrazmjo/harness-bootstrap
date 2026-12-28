# API SURFACE

**N/A — no served API.** Archetype D (docs/tooling). The harness exposes no HTTP/RPC surface.

Its closest thing to a "contract" is the **consumption interface** of the distributable
(detailed in `architecture/ARCHITECTURE.md`):
- **Input**: `HARNESS-BOOTSTRAP.md` at a repo root + the scaffold command at its top (`python3`), or
  an agent copying the blocks by hand.
- **Output**: the `.harness/` tree (38 files, 9 more in all with `--full`) + 6 root entry-point pointers, a report of what was
  created / appended / skipped / refused / malformed, and exit 1 if anything was refused or malformed,
  or no block was found.
- **Invariants that must hold on output**: the self-check in `HARNESS-BOOTSTRAP.md`, codified in
  `rules/layer-boundaries.md`.

If a CLI is ever added (e.g. `harness init`), document its commands / flags / exit codes here.
