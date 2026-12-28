# Parallel Loop — concurrent build lanes (opt-in)

The single-feature loop (`maker-checker-loop.md`, `graph/workflow-graph.md`) is the default.
This file is how you run several of those loops at once **without dropping or double-claiming a
feature, and without lanes breaking each other**. It is off until you set `MAX_LANES > 1` in
`LANES.md`; at `MAX_LANES=1` you can ignore this file. Say in `PROJECT_STATE.md` that it's on.

## What a lane is
A **lane** = one git worktree + a `lane/<FID>` branch + exactly one claimed feature + its own
`CURRENT_TASK.md` / `loop-state.md` / sprint contract on that branch. Lanes run the whole
per-feature loop independently and concurrently (one runtime/agent each is typical). The only
serialized step is integration (`integration-loop.md`). Keep one branch name per feature: here
`lane/<FID>` takes the place of `feat/<FID>`.

## What changes in a lane (on top of `AGENTS.md`)
- **Start**: read `LANES.md` too, and work out which lane you are from your worktree and branch.
- **Rule 2 is per lane**: one `IN PROGRESS` feature, claimed before you build. So "more than one `IN PROGRESS`"
  in `failure-modes.md` means more than one in your lane: never reset another lane's status. Never touch a feature
  or a module another lane owns.
- **State**: `LANES.md` and the statuses in `ROADMAP.md` belong to `main`; change them there, in
  short claim / release / enqueue commits. `CURRENT_TASK.md`, `loop-state.md`, the sprint contract
  and `evidence/` live on the lane branch.
- **Plan**: each feature in `ROADMAP.md` also gets a `par:` tag. The same tag means: may run at the same time, if
  there is no `deps:` between them and their modules don't overlap. `par: solo` means it touches the shared core and
  runs alone. The sprint contract lists the modules the lane owns; `CURRENT_TASK.md` and `loop-state.md` name the lane.
- **Merge**: a clean PR isn't merged but enqueued. `integration-loop.md` replaces `pr-review-loop.md` → Merge.
- **Stop**: update your `LANES.md` row (round, status, queue position). Release the claim only after
  the merge, then `git worktree remove`. A lane that stops unmerged keeps its claim, so nobody takes
  half-done work, until it is declared orphaned (see When lanes go wrong).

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
incl. the owned modules) -> implement -> verify -> evaluate -> record -> push -> PR review. Stay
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
4. **Module-disjoint**: its owned modules (sprint contract) overlap no active lane's. A feature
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
handled below.

## When lanes go wrong
- **Claim race (two lanes grabbed the same feature)**: the claim is a commit to `LANES.md` on
  `main`, so one lane's push wins and the other is rejected non-fast-forward. The loser does
  `git pull --rebase`, sees the feature now claimed, drops it, and claims another from the
  ready set. If both somehow recorded a claim, the earlier commit wins; the later lane aborts,
  resets its worktree, and re-claims. Never two owners.
- **Orphaned lane (a runtime died mid-feature)**: a lane in `LANES.md` with no commit on its
  branch for a long gap and no live runtime. Inspect its branch: if there is salvageable work,
  a new lane adopts the branch and continues; otherwise release the claim (feature back to the
  ready set) and remove the worktree. Record it. An abandoned claim must never pin a feature.
- **Cross-lane module collision**: a lane edited a file another active lane owns (ownership in
  `LANES.md` / the sprint contract). Stop — this is how lanes break each other. Revert the
  stray edit; if the feature genuinely needs that shared/core module, it is **not** parallel-
  safe: serialize it (claim the core lock / run it alone) rather than editing across lanes.
- **Integration regression (a lane greens its own PR but reds the integrated `main`)**: the
  merge exposed a cross-feature conflict the per-lane suite couldn't see. The **integrating
  lane owns the fix** on its branch (current main merged in), re-runs the full suite on the integrated
  result, and only then does the merge land. It does not go in red. See `integration-loop.md`.
- **Merge conflict at integrate**: the integrating lane merges current `main` in and resolves,
  re-running the full suite + e2e after. Lanes merge one at a time, so only one merge is ever
  in flight. Persisting past `MAX_INTEGRATE_ROUNDS` escalates to a human, like the hard stops in `AGENTS.md`.
- **Dependency not yet merged**: a ready-set feature's dep is `COMPLETE` on a branch but not on
  `main`. It is **not** ready — "done" means merged. Wait for the dep to clear the queue, or
  pick another ready feature. Building on an unmerged dep is building on sand.

## Scripts to build when you turn this on
Contracts, like those in `scripts/SCRIPTS.md`.

### lane
- **Purpose**: manage build lanes (git worktrees) and the claim ledger in `LANES.md`.
  Implements the claim git-mutex so no feature is dropped or double-claimed
  (`loops/parallel-loop.md`).
- **Subcommands**:
  - `lane ready` — print the ready set (deps merged to main + phase unlocked + unclaimed +
    module-disjoint from active lanes), derived from `ROADMAP.md` + `LANES.md`.
  - `lane claim <FID>` — append the claim line to `LANES.md` **on `main`**, commit, and push.
    On a rejected push (race lost), pull --rebase, re-check, and exit non-zero so the caller
    picks another ready feature. On success, create the worktree `lane/<FID>` and print its path.
  - `lane list` — the live lanes: FID, branch, worktree path, status, owned modules, queue pos.
  - `lane release <FID>` — remove the feature's claim line on `main` (after it merged) and
    print the worktree to remove.
  - `lane remove <FID>` — `git worktree remove` for a merged/abandoned lane.
- **Behavior**: never overrides an existing claim; refuses to claim a feature not in the ready
  set; treats `LANES.md` on `main` as the single source of truth and always rebases before a
  claim/release commit.
- **Exit**: `0` on success; non-zero (with reason) on a lost race, a non-ready feature, or an
  overlap conflict.
- **Used by**: the parallel loop; the coordinator.
- **No-op when `MAX_LANES=1`**: `claim`/`release` are trivial (the single lane is the main
  tree); `ready` still reports the next feature.

### integrate
- **Purpose**: the merge queue — land queued lanes on `main` one at a time with a full re-run,
  the cross-feature regression gate (`loops/integration-loop.md`).
- **Inputs**: the integration queue in `LANES.md`.
- **Behavior**: take the head lane; merge current `main` into its branch (never rebase a pushed
  lane — pre-push blocks it); on conflict, hand back
  to the lane to resolve (don't resolve blindly). Merge to a staging ref, run the FULL suite +
  e2e **on the integrated result**. Green → fast-forward/merge `main`, mark the feature
  `COMPLETE`, `lane release` it, advance the queue. Red → do not merge; hand the lane back to
  fix on its branch (`integrateRound++`); past `MAX_INTEGRATE_ROUNDS` exit non-zero to escalate.
  One lane in flight at a time; never force-push `main`.
- **Output**: per-lane merged/blocked status + the integrated-main verify result.
- **Exit**: `0` when the queue drains green; non-zero naming the lane that blocked and why.
- **Used by**: the Integrator role; CI on `main`.
- **No-op when `MAX_LANES=1`**: a single clean lane fast-forwards; there is no queue to serialize.

## Native (Claude Code)
Claim first (above — the ledger stays yours), then open the lane with `claude -w lane-<FID>`:
worktree at `.claude/worktrees/lane-<FID>`, branch `worktree-lane-<FID>` — record that branch
in `LANES.md`. `claude agents` is the lane dashboard; `/rename <FID>` names a session, `/bg`
backgrounds it; hand-offs (lane -> Integrator) go as a cross-session message. A `par: solo`
wide mechanical change runs as `/batch <instruction>` inside its one lane.
