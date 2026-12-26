# F005 — simplicity pass (PR #2)

2026-12-26, fresh context. simplicity: 4. All findings applied.

- `scripts/scaffold.py` — delete — only forwarded to the embedded script (user call, DEC-025)
- `scripts/check-refs.py` — delete — an exemption that never fired
- `SCRIPTS.md` → verify — delete — repeated the header of `verify.sh`
- `.claude/README.md` — delete — repeated the skip/red rule and the subagent rule; the latter moved to
  `README.md` → Changing the harness, where contract A9 looks for it
- `failure-modes.md`, "The same mistake twice" — inline — copied list, now a pointer
- `clean-state-checklist.md` — delete — circular checkbox
