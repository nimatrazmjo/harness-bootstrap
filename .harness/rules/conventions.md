# Conventions

Naming, structure, tests and git: the rules that take judgment.

**Style is the linter's job.** Whatever a formatter, linter or compiler can decide goes in its
config, behind the `Lint` and `Typecheck` rows (`SESSION-CHECKLIST.md` → Commands), and never in
this file: formatting, import order, strict mode, no untyped escape hatches, return types on
exports, file length (~400 lines).

## Ids
Stable, opaque, type-prefixed and immutable once assigned (define the prefixes for your
domain in `architecture/DATA_MODEL.md`). Used identically in DB, API, URLs, logs, and AI
references. Feature ids in the tracking system are `F001`, `F002`, … and never reused.

## Structure
Follow `architecture/ARCHITECTURE.md`. One module per domain area. Shared domain types live in one
place and are imported everywhere else; never redefine a model type in a consumer.

## Testing
- Unit/integration tests colocated (`*.test.*`); **e2e** tests in a top-level `e2e/`
  directory, named for the flow they drive. Tag the critical ones `@smoke`.
- Every feature covers the applicable `verification/edge-cases.md` battery; user-facing
  features add at least one e2e flow (`verification/acceptance-evidence.md`).
- Tests assert real behavior — no `assert true`, no test edited to pass.
- **Flaky is broken.** A test that isn't deterministic is fixed at the root, not retried or
  quarantined (`loops/failure-modes.md`).

## Git
- One feature per branch: `feat/<feature-id>` matching the `id` in `ROADMAP.md`. For
  tooling/docs not tied to a ROADMAP feature id, use a descriptive `fix/<slug>`, `docs/<slug>`
  or `chore/<slug>` branch instead of forcing a fake `feat/<FID>` — the same PR-review-loop
  discipline still applies. The harness's own files change on `chore/harness-<slug>` only.
- Conventional commits: `feat(scope): add X`, `fix(scope): stop Y`. Reference the feature id
  in the body.
- Commit only when the FULL suite is green (not a subset) and the step has evidence. No "wip"
  on main. Never force push. `githooks/pre-commit` + `pre-push` enforce both for every agent on
  `git commit` / `git push` (`git config core.hooksPath .harness/githooks`); a clean merge or
  cherry-pick skips pre-commit, so re-run the suite after one. `--no-verify` only with a reason
  in CHANGELOG. A pushed branch is never rebased — merge the default branch in.
- Never commit secrets, `.env`, or generated artifacts.

## Logging
Structured logs (json) with `level`, `event`, `correlationId`, and relevant ids. Log at:
process start, each layer boundary crossing (API in/out, job start/end), and every caught
error with cause. See `scripts/SCRIPTS.md` → logger contract.

## Comments & docs
Comment *why*, not *what*. Update the affected `.harness` doc in the same change that makes
it stale (e.g. new endpoint -> update API_SURFACE.md). Stale docs are worse than none.

## Readability & fit
- New code matches the files around it: naming, layout, error handling, test style. Don't
  bring in a pattern the repo doesn't already use for one feature.
- Read 2–3 neighboring files before writing a new one; name them in sprint contract §6.
- A longer function with a clear name beats three indirected ones.
- No new dependency, abstraction layer, or config surface without a §6 line tying it to an
  acceptance item.
- Delete-first: if the change can be made by removing code, do that.
- Extension points: use the ones in `architecture/MODULES.md`; add one only on the third
  occurrence (`AGENTS.md` rule 6).
