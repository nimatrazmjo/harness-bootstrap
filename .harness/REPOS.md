# REPOS — a root harness over several git repos

Only for a root repo: one folder that holds several git repos. **No rows below = not a root**, and nothing
here applies. Folders of one git repo don't belong here.

The root is a small git repo with its own harness, and each child is its own git repo with its own harness.
The root holds only what no child can: this list, features that span repos, and checks of the repos
together. Everything about one repo stays in that repo.

## Repos
`Depends on` names the paths that have to be merged first, separated by commas.

| Path | Remote | Depends on |
|---|---|---|

## What the scripts do with it
- `verify.sh` without arguments runs each child's own `verify.sh`, then the root's rows. The root's `E2E` row
  is the place to check the repos together.
- In Claude Code, a session in the root also guards the children: their git gates are on, their machinery
  is protected, and Stop checks each child that changed.
- Nothing clones, pulls or pushes. Git in the root ignores the children (`.gitignore`), so commit in each.
- Keep `MAX_LANES=1` in the root: a lane worktree of the root has no children in it, so its full run is red.
  Lanes inside a child work as usual.

## A feature that spans repos
It is one feature in the root's `ROADMAP.md`. Its section in the root's phase file lists the parts,
what others depend on first (the order in which `verify.sh` prints the repos):

    repo | feature there | PR | merged commit

1. Agree on the interface between the repos first, and write it into the root's sprint contract.
2. Build each part as a feature of its repo, under that repo's contract, with its own Checker and PR.
3. Merge the parts in that order. If a part has to wait, everything after it waits too, so each
   part must be safe to have on its default branch without the next one.
4. Update every child to its default branch and run the root's `verify.sh`. Red: fix it in the child that
   broke, as a new PR there.
5. The root's feature is `COMPLETE` when all parts are merged and that run is green. Its output is the
   evidence: it names the commit of every repo that was tested together.
