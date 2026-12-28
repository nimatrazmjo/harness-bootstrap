#!/usr/bin/env bash
# SessionStart (startup | resume | clear | compact): print harness state into Claude's context,
# so a fresh or compacted session starts from disk, not memory (AGENTS.md rule 1).
# Also records the commit and working tree this session started from (for stop.sh) and turns on
# the harness git hooks.
set -u
unset CDPATH  # it can send `cd <child>` to another folder
here=$(cd "$(dirname "$0")" && pwd)
input=$(cat)
root=$(bash "$here/stop.sh" root)
[ -n "$root" ] || exit 0
cd "$root" || exit 0
[ -f .harness/PROJECT_STATE.md ] || exit 0

# Turn on the harness git gates (.harness/githooks) — unless this clone already has hooks
# (core.hooksPath, or any non-sample hook in .git/hooks: pre-commit framework, lefthook, a
# secret scanner, …). Displacing those would silently disable them; report instead.
hooks_dir=$(git rev-parse --git-path hooks)
own_hooks=$(find "$hooks_dir" -maxdepth 1 ! -type d ! -name '*.sample' 2>/dev/null | head -n 1)
hooks_path=$(git config core.hooksPath)
if [ -d .harness/githooks ] && [ -z "$hooks_path$own_hooks" ]; then
  chmod +x .harness/githooks/* 2>/dev/null
  git config core.hooksPath .harness/githooks
fi
gates_note=$(CI='' sh "$here/../../.harness/scripts/verify.sh" --gates)
[ -z "$gates_note" ] || gates_note="Git gates OFF: ${hooks_path:+core.hooksPath is $hooks_path — }$gates_note"

source=$(printf '%s' "$input" | jq -r '.source // "startup"' 2>/dev/null || echo startup)
state_dir="$(git rev-parse --git-dir)/harness${HARNESS_CHILD:+/root}"  # as in stop.sh
mkdir -p "$state_dir"
# resume/compact continue the same session: keep its original base.
if [ "$source" = startup ] || [ "$source" = clear ] || [ ! -s "$state_dir/base" ]; then
  git rev-parse HEAD 2>/dev/null > "$state_dir/base" || : > "$state_dir/base"
  # Edits already there aren't this session's to answer for.
  bash "$here/stop.sh" tree | tee "$state_dir/start" > "$state_dir/checked"
fi

{
  echo "# Harness state at $source: .harness/PROJECT_STATE.md (first 40 lines)"
  sed -n '/^## /,$p' .harness/PROJECT_STATE.md | head -n 40
  echo "# .harness/CURRENT_TASK.md (first 25 lines)"
  head -n 25 .harness/CURRENT_TASK.md
  echo "# git"
  echo "branch $(git branch --show-current 2>/dev/null), $(git status --porcelain | wc -l | tr -d ' ') uncommitted path(s)"
  [ -n "$gates_note" ] && echo "$gates_note"
  # Child repos (.harness/REPOS.md): the same start in each, but only its git lines in this context.
  [ -n "${HARNESS_CHILD:-}" ] || sh .harness/scripts/verify.sh --repos 2>&1 | while IFS='	' read -r repo _; do
    case "$repo" in
      "FAIL  .harness/REPOS.md"*) echo "$repo"; continue ;;
      FAIL*) continue ;;  # a verify.sh older than the list
    esac
    [ -e "$repo/.git" ] || { echo "$repo: not a git repo here"; continue; }
    [ -f "$repo/.harness/PROJECT_STATE.md" ] || { echo "$repo: no harness in it, so nothing guards it"; continue; }
    echo "$repo: $(cd "$repo" && printf '%s' "$input" | HARNESS_CHILD=1 bash "$here/session-start.sh" |
      grep -E '^(branch|Git gates OFF)' | paste -s -d ' ' -)"
  done
  echo "Start checks and repair: /harness-start."
}
exit 0
