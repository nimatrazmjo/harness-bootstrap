# ADOPTION — existing-repo discovery

Records how this harness was attached to a pre-existing codebase.

**Adopted work is trusted only as far as the baseline suite proves.** A feature whose evidence says
"adopted (pre-harness)" was not built under the loop. The moment you change it, it goes through the
whole loop (sprint contract → Maker → verify → Checker) and earns real evidence.

## Mode
ADOPTED — the harness was wrapped around this existing repository on 2026-11-02 (dogfood: the
repo's product *is* this harness).

## Discovery
- **Adopted on**: 2026-11-02.
- **Repo**: `harness-bootstrap` — the portable, LLM-agnostic closed-loop build harness.
- **Stack / toolchain**: Markdown (the distributable `HARNESS-BOOTSTRAP.md`) + one JSON twin
  (`graph/graph.json`); POSIX shell + `git` for the loop; `python3` stdlib for extraction and
  the JSON parse. No dependencies, no build, no datastore. (Mirrored in `SESSION-CHECKLIST.md`
  → Commands and at the top of `AGENTS.md`.)
- **Archetype**: **D — docs / tooling / single-artifact distribution** (`ARCHETYPES.md`). The
  product is a spec shipped as one file + the `.harness/` tree it generates; `DATA_MODEL.md` +
  `API_SURFACE.md` are N/A.
- **Baseline at adoption**: the bootstrap's own self-check, run on the freshly scaffolded tree —
  48 files (42 under `.harness/` + 6 root pointers), 48/48/48 delimiters, no leaks,
  `graph.json` valid, `<<FILL>>` only in requirement/tracking (pre-adoption). **GREEN.** This is
  the evidence for the adopted `COMPLETE` features.
- **Module map** (`MODULES.md`): tool entry-points (6 pointers → 1 contract), architecture
  archetypes (A–D), script contracts, modes (greenfield/adopt).
- **Boundaries codified**: 8 grep/JSON-checkable rules, no existing violations found. The current
  rules, and what checks them: `rules/layer-boundaries.md`.
- **Reconstructed roadmap** (`ROADMAP.md`): F001 (one-file bootstrap, commit f538e2e) and F002
  (parallel lanes + integration queue, commit 9728a23) → `COMPLETE`, adopted. F003 (this change:
  Adopt mode + LLM-agnostic) → IN PROGRESS. F004 (runnable scripts + CI) → NOT STARTED.
- **Adopted vs. loop-verified**: F001 + F002 carry evidence "adopted (pre-harness)" — they were
  NOT built under the maker-checker loop, only validated by the baseline self-check.

## Gaps / risks found during adoption
- No runnable test or CI scripts at the time. What is still missing: `B-DEBT-1` (`BLOCKERS.md`).
- The `.harness/` machinery here mirrors `HARNESS-BOOTSTRAP.md` and can drift from it. How to change
  both: `architecture/ARCHITECTURE.md` → What the tree doesn't show.
