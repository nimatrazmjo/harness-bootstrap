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
B-DEBT-1 | 2026-11-02 | F004 | No check-architecture script or CI yet: boundary rules 4, 5, 8 and
  the ids half of 6 are checked by hand, and nothing runs on a PR. (Self-check and e2e: F005.)
  | Implement F004.
B-IDEA-1 | 2026-12-26 | - | Monorepo: folders as areas with their own commands in one harness (DEC-024). The
  user has several repos instead. | A real monorepo to build it for.
```

## Resolved
```
(id | resolved | how)
--- none yet ---
```

## B-F003-1 (2026-11-30) — F003 escalated after 6 Checker rounds — RESOLVED (DEC-015)
The PreToolUse Bash gates (commit on red suite, force push) parse shell command text with
regexes; rounds 3–6 each fixed one bypass and opened another. Needs a user decision on the gate
design (see `loops/loop-state.md` → Escalations). Everything else in F003 verifies.
