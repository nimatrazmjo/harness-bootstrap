# Parallel Loop — concurrent build lanes (opt-in)

The single-feature loop (`maker-checker-loop.md`, `graph/workflow-graph.md`) is the default.
This file is how you run several of those loops at once **without dropping or double-claiming a
feature, and without lanes breaking each other**. It is off until you set `MAX_LANES > 1` in
`LANES.md` (and update the parallel-mode line in `PROJECT_STATE.md`, which every session reads
first); at `MAX_LANES=1` you can ignore this file.

## What a lane is
A **lane** = one git worktree + a `lane/<FID>` branch + exactly one claimed feature + its own
`CURRENT_TASK.md` / `loop-state.md` / sprint contract on that branch. Lanes run the whole
per-feature loop independently and concurrently (one runtime/agent each is typical). The only
serialized step is integration (`integration-loop.md`). Keep one branch name per feature: here
`lane/<FID>` takes the place of `feat/<FID>`.

## What changes in a lane (on top of `AGENTS.md`)
- **Start**: read `LANES.md` too, and work out which lane you are from your worktree and branch.
- **Rule 2 is per lane**: one `IN PROGRESS` feature, claimed before you build. Never touch a feature
  or a module another lane owns.
- **State**: `LANES.md` and the statuses in `ROADMAP.md` belong to `main`; change them there, in
  short claim / release / enqueue commits. `CURRENT_TASK.md`, `loop-state.md`, the sprint contract
  and `evidence/` live on the lane branch.
- **Stop**: update your `LANES.md` row (round, status, queue position). Release the claim only after
  the merge, then `git worktree remove`. A lane that stops unmerged keeps its claim, so nobody takes
  half-done work, until it is declared orphaned (`failure-modes.md`).

## The two invariants (this is the whole point)
1. **No missing / double-claimed feature.** A feature goes `IN PROGRESS` only via a **claim**,
   and a claim is a commit to `LANES.md` on `main`. Git is the mutex.
2. **No lane breaks another.** Lanes own disjoint modules and never merge ad hoc; the Integrator
   serializes merges and re-runs the full suite on the integrated `main`.

## Coordinator (what picks work for lanes)
```
loop:
  ready = lane ready            # deps merged to main + phase unlocked + unclaimed + module-disjoint
  if free lane slot (active lanes < MAX_LANES) and ready non-empty:
      pick a ready feature (respect phase order; prefer unblockers of the most dependents)
      claim it (below); on success spawn a lane, on race retry with the next ready feature
  else if no ready feature: wait for a lane to merge (which grows the ready set), then recompute
  stop when every feature is COMPLETE and merged
```
The coordinator can be a human assigning lanes, a script, or the lead agent. It owns no code; it
only claims and spawns.

## Claim protocol (the git-mutex)
```
claim <FID>:
  git fetch; git switch main; git pull --rebase
  re-read LANES.md: is <FID> still in the ready set and unclaimed?  no -> abort, pick another
  append the claim line to LANES.md (FID | lane/FID | owner | owned-modules | claimed-at)
  set ROADMAP <FID> -> IN PROGRESS
  commit ("chore(lanes): claim <FID>") and push
    push rejected (someone claimed first) -> pull --rebase, re-check; <FID> taken -> pick another
    push accepted -> the claim is yours
  git worktree add ../wt-<FID> -b lane/<FID> main
```
Two lanes racing for the same feature cannot both win: one push lands, the other is rejected and
backs off. No lock server, no out-of-band coordination — just `main`.

## Running a lane
Each lane runs `graph/workflow-graph.md` on its worktree: read-state -> plan (sprint contract,
incl. §0 owned modules) -> implement -> verify -> evaluate -> record -> push -> PR review. Stay
inside the lane's owned modules. On a clean, CI-green PR the lane **enqueues** for integration
(`integration-loop.md`) instead of merging, then — once merged — releases its claim and either
claims the next ready feature or ends (worktree removed).

## The ready set (what a lane may claim)
A feature is ready when all four hold:
1. **Phase unlocked**: it is in the active phase. Lanes run in parallel within a phase, never
   across phases.
2. **Deps merged**: every `deps:` feature in `ROADMAP.md` is `COMPLETE` **and merged to `main`**. A
   dep that only passed on a branch is not ready.
3. **Unclaimed**: no lane owns it in `LANES.md`.
4. **Module-disjoint**: its owned modules (sprint contract §0) overlap no active lane's. A feature
   that must touch the shared core takes the core lock and runs alone.

## Choosing what parallelizes
- **Parallel**: features with no dependency between them and disjoint modules (the ready set).
- **Sequential**: a dependency chain — `F003 deps: F001` waits until F001 is *merged*, not just
  passed. Declared in `ROADMAP.md`; enforced by the ready set.
- **Serialize alone**: anything that must edit the shared/pure core. Give it the whole floor
  (claim it when no other lane overlaps) rather than racing edits into the core. A wide
  mechanical change (a rename, a migration across modules) is one `par: solo` feature, not
  many lanes.

## Parameters (in `LANES.md`)
- `MAX_LANES` — concurrent lanes (default 1 = off). Keep it <= the number of genuinely
  independent ready features; more lanes than independent work just creates integration churn.
- WIP = active lanes; never exceed `MAX_LANES`.

## Bound it
More lanes is not more throughput past the point where features stop being independent — every
extra lane adds integration/rebase cost and conflict risk. Start at 2–3, raise only if the ready
set is reliably that wide. Abnormal states (claim race, orphaned lane, cross-lane collision) are
handled in `loops/failure-modes.md` → "Parallel lanes".

## Native (Claude Code)
Claim first (above — the ledger stays yours), then open the lane with `claude -w lane-<FID>`:
worktree at `.claude/worktrees/lane-<FID>`, branch `worktree-lane-<FID>` — record that branch
in `LANES.md`. `claude agents` is the lane dashboard; `/rename <FID>` names a session, `/bg`
backgrounds it; hand-offs (lane -> Integrator) go as a cross-session message. A `par: solo`
wide mechanical change runs as `/batch <instruction>` inside its one lane.
