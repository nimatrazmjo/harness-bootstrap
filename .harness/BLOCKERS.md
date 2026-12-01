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
B-DEBT-1 | 2026-11-02 | F004 | No runnable self-check / check-architecture / e2e scripts or CI
  yet; the baseline is an inline self-check run by hand. | Implement F004 (scripts + CI).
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
