# Clean-State Checklist

What `verify.sh` can't decide. A dirty state is how the next session loses hours, so tick every
box. In parallel mode, read "the active feature" as "your lane's feature".

## Before starting work
- [ ] `git status` is clean, or the only changes are ones you understand from the handoff.
- [ ] The baseline is green. If not, fixing it IS your first task.
- [ ] Exactly one feature is `IN PROGRESS`, it matches `PROJECT_STATE.md` and `CURRENT_TASK.md`,
      its phase is unlocked and its deps are merged to main.
- [ ] You have read its sprint contract.

## Before stopping work
- [ ] `sh .harness/scripts/verify.sh` is green, and no row you rely on says `skip`.
- [ ] New behavior has tests, including the applicable `verification/edge-cases.md` battery.
- [ ] The Session-completion protocol is done (`SESSION-CHECKLIST.md`): a cold reader can continue.
- [ ] No secret, `.env`, generated artifact, stray file or debug logging staged or committed.
- [ ] Committed on `feat/<FID>` / `lane/<FID>` (or `docs/<slug>` / `chore/<slug>` for harness-only
      work) with a conventional message.
- [ ] A feature marked `COMPLETE` landed green on `main` through `loops/integration-loop.md`.

## Red flags that mean "not clean"
- Tests skipped or commented out to make the suite pass.
- Work called done on a subset of the tests. A subset is for iterating; a regression can hide in
  the rest.
- An e2e test mocked across the boundary it claims to prove, or quarantined because it's flaky.
- A feature marked `COMPLETE` with no evidence.
- Two active features in one lane, a feature with two owners, or an `IN PROGRESS` feature no live
  lane owns.
- A clean PR merged straight to `main`, bypassing the integration queue.
- Uncommitted changes with no handoff note.
- A TODO that silently expands scope (move it to the parking lot instead).
