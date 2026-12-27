#!/usr/bin/env bash
# PreToolUse gate (Edit | Write | MultiEdit). Exit 2 blocks the tool; stderr says why.
#   adding COMPLETE to ROADMAP/phases while boundaries red -> rules 3 + 4
#   editing harness machinery on a feature/lane branch     -> "never edit .harness rules to pass"
# Commit-on-red and force push are gated by git itself: .harness/githooks (any agent).
set -u
input=$(cat)
block() { echo "harness: $1" >&2; exit 2; }
tool=$(printf '%s' "$input" | jq -r '.tool_name // ""')

path=$(printf '%s' "$input" | jq -r '.tool_input.file_path // ""')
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
case "$tool" in
  Edit)      old=$(printf '%s' "$input" | jq -r '.tool_input.old_string // ""')
             new=$(printf '%s' "$input" | jq -r '.tool_input.new_string // ""') ;;
  MultiEdit) old=$(printf '%s' "$input" | jq -r '[.tool_input.edits[]?.old_string] | join("\n")')
             new=$(printf '%s' "$input" | jq -r '[.tool_input.edits[]?.new_string] | join("\n")') ;;
  Write)     old=$(cat "$rel" 2>/dev/null || true)
             new=$(printf '%s' "$input" | jq -r '.tool_input.content // ""') ;;
  *)         exit 0 ;;
esac

case "$(git branch --show-current 2>/dev/null)" in
  feat/* | lane/* | worktree-lane-*)
    case "$rel" in
      .harness/loops/loop-state.md | .harness/verification/sprint-contract.md) ;;  # per-feature files
      .harness/AGENTS.md | .harness/README.md | .harness/SESSION-CHECKLIST.md | .harness/REPOS.md | \
      .harness/RUNTIME-CONTINUITY.md | .harness/loops/* | .harness/graph/* | \
      .harness/verification/* | .harness/rules/conventions.md | .harness/scripts/* | \
      .harness/state/* | .harness/githooks/* | .harness/architecture/ARCHETYPES.md | .harness/architecture/decisions/ADR-template.md | \
      .claude/settings.json | .claude/hooks/* | .claude/agents/* | .claude/skills/* | .claude/rules/*)
        block "$rel is harness machinery; don't change the rules during a feature. Use a chore/harness-<slug> branch." ;;
    esac ;;
esac

case "$rel" in
  .harness/ROADMAP.md | .harness/phases/*.md)
    if [ "$(printf '%s' "$new" | grep -o COMPLETE | wc -l)" -gt "$(printf '%s' "$old" | grep -o COMPLETE | wc -l)" ]; then
      out=$(sh .harness/scripts/verify.sh "Check boundaries") || block "marking a feature COMPLETE blocked — boundaries are red:
$out"
    fi ;;
esac
exit 0
