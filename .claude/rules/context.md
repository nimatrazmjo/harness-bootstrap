# Context discipline (Claude Code)

- Send broad searches and commands with long output to a subagent (`Explore` for search). Ask for the
  answer with `file:line` references, not the contents.
- One feature per context: `/clear` once a feature is recorded. The SessionStart hook reprints the
  state from `.harness/`.
