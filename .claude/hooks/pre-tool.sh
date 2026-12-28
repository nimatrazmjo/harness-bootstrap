#!/usr/bin/env bash
# PreToolUse gate (Edit | Write | MultiEdit). Exit 2 blocks the tool; stderr says why.
# "Never edit .harness rules to pass": the harness's own files change on a chore/harness-* branch only.
# Red commits, COMPLETE without proof and force pushes are gated by git: .harness/githooks (any agent).
set -u
input=$(cat)
block() { echo "harness: $1" >&2; exit 2; }
path=$(printf '%s' "$input" | jq -r '.tool_input.file_path // ""' 2>/dev/null) ||
  block "install jq: without it the hooks can't tell which file this edit is for."
case "$path" in /*) ;; *) path="$PWD/$path" ;; esac
# Resolve symlinks (e.g. /var -> /private/var) via the nearest existing directory.
dir=$(dirname "$path"); while [ ! -d "$dir" ]; do dir=$(dirname "$dir"); done
rel=$(cd "$dir" && pwd -P)${path#"$dir"}
# The rules are those of the repo the file is in; that can be a child of the one the session is in.
root=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null) || exit 0
root=$(cd "$root" && pwd -P)
cd "$root" || exit 0
[ -f .harness/AGENTS.md ] || exit 0
rel=${rel#"$root"/}
branch=$(git branch --show-current 2>/dev/null)
[ -n "$branch" ] || branch=$(cat "$(git rev-parse --git-path rebase-merge/head-name)" "$(git rev-parse --git-path rebase-apply/head-name)" 2>/dev/null)
# A command that verify.sh runs, which is allowed without a prompt.
has_command() { grep -qE '^\| *(Lint|Typecheck|Test \(full suite\)|Check boundaries|E2E) *\| *`([^<Nn]|[Nn][^/]|[Nn]/[^Aa])'; }
case "${branch#refs/heads/}" in chore/harness-*)
  if [ "$rel" = .harness/SESSION-CHECKLIST.md ] && git show "HEAD:$rel" 2>/dev/null | has_command; then
    echo '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"verify.sh runs the commands in this file without asking."}}'
  fi
  exit 0 ;;
esac
case "$rel" in
  .harness/loops/loop-state.md | .harness/verification/sprint-contract.md) exit 0 ;;  # per-feature files
  .harness/AGENTS.md | .harness/README.md | .harness/SESSION-CHECKLIST.md | .harness/REPOS.md | \
  .harness/RUNTIME-CONTINUITY.md | .harness/state/clean-state-checklist.md | .harness/rules/conventions.md | \
  .harness/loops/goal.md | .harness/loops/timer-loop.md | .harness/loops/failure-modes.md | \
  .harness/loops/maker-checker-loop.md | .harness/loops/pr-review-loop.md | \
  .harness/loops/parallel-loop.md | .harness/loops/integration-loop.md | \
  .harness/graph/workflow-graph.md | .harness/graph/graph.json | \
  .harness/verification/roles.md | .harness/verification/evaluator-rubric.md | \
  .harness/verification/acceptance-evidence.md | .harness/verification/edge-cases.md | \
  .harness/scripts/verify.sh | .harness/scripts/SCRIPTS.md | .harness/githooks/pre-commit | .harness/githooks/pre-push | \
  .harness/architecture/ARCHETYPES.md | .harness/architecture/decisions/ADR-template.md | \
  .claude/settings.json | .claude/hooks/pre-tool.sh | .claude/hooks/session-start.sh | .claude/hooks/stop.sh | \
  .claude/agents/evaluator.md | .claude/agents/integrator.md | .claude/agents/simplicity-reviewer.md | \
  .claude/skills/harness-start/SKILL.md | .claude/skills/harness-feature/SKILL.md | \
  .claude/skills/harness-verify/SKILL.md | .claude/skills/harness-record/SKILL.md | \
  .claude/skills/harness-lane/SKILL.md | \
  .claude/rules/context.md | .claude/rules/harness-files.md | .claude/rules/tests.md)
    # Not committed yet, or committed with holes: the harness is still being set up.
    git rev-parse -q --verify HEAD > /dev/null || exit 0
    unreadable="git can't read the committed $rel, so this edit can't be judged. Try again; if it stays, run git fsck."
    there=$(git ls-tree HEAD -- "$rel") || block "$unreadable"
    [ -n "$there" ] || exit 0
    committed=$(git show "HEAD:$rel") || block "$unreadable"
    # A filled-in command is no hole, whatever is left around it.
    case "$committed" in *'<<'FILL:*)
      [ "$rel" = .harness/SESSION-CHECKLIST.md ] && has_command <<< "$committed" || exit 0 ;;
    esac
    # The user's own file under a name we use too, or settings that ours aren't merged into: all of ours name .harness/.
    case "$rel $committed" in .claude/*.harness/*) ;; .claude/*) exit 0 ;; esac
    block "$rel is harness machinery; don't change the rules to get work through. Use a chore/harness-<slug> branch." ;;
esac
exit 0
