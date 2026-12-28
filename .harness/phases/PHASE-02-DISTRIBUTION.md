# Phase 02 — Distribution

Acceptance-criteria home for Phase 02.

## F007 — install as a skill (skills.sh)
**Status**: IN REVIEW
**Depends on**: F004
### Acceptance criteria
- [ ] `npx skills use` and `npx skills add` give a setup skill that writes the same 68 files as the other
      installs, in any agent.
- [ ] The CLI offers only that skill.
- [ ] CI fails if the skill's copy of the bootstrap differs from the root file.

## Phase completion criteria
F007 `COMPLETE` with evidence and `sh .harness/scripts/verify.sh` green.
