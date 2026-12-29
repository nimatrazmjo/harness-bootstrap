# BLOCKERS — what's stuck

Open blockers first. Close a blocker by moving it to Resolved with the fix + date. A parked
out-of-scope temptation (scope-guard) also lands here until it becomes a real ROADMAP feature.

## Open
```
(id | opened | feature | description | what would unblock it)
--- none blocking ---
```

## Parking lot (out of scope now — see scope-guard.md)
```
B-DEBT-2 | 2026-12-27 | - | Claude permission rules: `.env.*` also denies `.env.example`; a force flag or
  `--no-verify` at the end of a command isn't denied. Read in a review, not reproduced. | A test in a live session.
B-DEBT-3 | 2026-12-28 | F008 | Known limits of the `COMPLETE` gate and the gates note, all outside the shipped
  formats: a ROADMAP item that isn't a `- [ ]` / `- [x]` line (a table row, a numbered or plain bullet, `[✓]`), that
  writes `Complete`, or that has its status on a line without indent isn't seen; an item that names another feature
  before its own id counts as that one; `git commit --amend` is compared with the commit it
  replaces, so taking the proof line back out isn't seen; a `Proof:` line inside a multi-line
  comment or code fence counts; a hook that only mentions our folder counts as calling it; a branch ref that can't
  be read looks like a repo without commits (git itself refuses to commit then). Stop asks once
  for `git fsck` when the session's first commit was pruned. | One of them happening for real.
B-EXT-1 | 2026-12-28 | F009 | Codex support needs a real Codex session, and the user has no account. Parked by the
  user. | A Codex account.
B-EXT-2 | 2026-12-29 | F011 | Left unattended, the harness stops to ask before a merge and won't start the next
  feature until then (eval pilot 1, one run). No unattended mode exists. | A user who runs it unattended.
B-IDEA-1 | 2026-12-26 | - | Monorepo: folders as areas with their own commands in one harness (DEC-024). The
  user has several repos instead. | A real monorepo to build it for.
```

## Resolved
```
(id | resolved | how)
B-DEBT-1 | 2026-12-27 | F004: `scripts/check-architecture.py` decides the boundary rules; CI runs on every PR.
```

## B-F003-1 (2026-11-30) — F003 escalated after 6 Checker rounds — RESOLVED (DEC-015)
The PreToolUse Bash gates (commit on red suite, force push) parse shell command text with
regexes; rounds 3–6 each fixed one bypass and opened another. Needs a user decision on the gate
design (see `loops/loop-state.md` → Escalations). Everything else in F003 verifies.
