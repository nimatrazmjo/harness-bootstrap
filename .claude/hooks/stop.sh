#!/usr/bin/env bash
# Stop gate: lint + typecheck on the code this session changed, the session-completion protocol
# (rule 8) and "no victory without evidence" (rule 3). Silent when all is well. Exit 2 blocks the
# stop; stderr tells Claude exactly what is wrong.
# One nudge per stop: if Claude is already continuing because of this hook, let it stop.
# For session-start.sh: `stop.sh root` prints the repo this session belongs to, `stop.sh tree` the
# fingerprint of its working tree.
set -u
unset CDPATH  # it can send `cd <child>` to another folder
here=$(cd "$(dirname "$0")" && pwd)
root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
# After a `cd` into a child repo (.harness/REPOS.md) this is still the root's session. Any other repo, and
# a lane worktree, answers for itself.
common() { git -C "$1" rev-parse --path-format=absolute --git-common-dir; }
unlisted=""  # the list is broken and leaves out the repo Claude is in
if [ -z "${HARNESS_CHILD:-}" ] && main=$(git -C "${CLAUDE_PROJECT_DIR:-.}" rev-parse --show-toplevel 2>/dev/null) && [ "$main" != "$root" ]; then
  while IFS='	' read -r repo _; do
    case "$repo" in
      "FAIL  .harness/REPOS.md"*)
        [ "${root#"$main"/}" != "$root" ] && [ "$(common "$main")" != "$(common "$root")" ] || continue
        unlisted=${root#"$main"/} ;;
      *) [ "$main/$repo" -ef "$root" ] || continue ;;
    esac
    root=$main; break
  done < <(cd "$main" && [ -f .harness/REPOS.md ] && sh .harness/scripts/verify.sh --repos 2>&1)
fi
[ "${1:-}" = root ] && { echo "$root"; exit; }
cd "$root" || exit 0
[ -f .harness/PROJECT_STATE.md ] || exit 0
tree() {
  { git rev-parse HEAD; git diff --no-ext-diff HEAD
    git ls-files -z --others --exclude-standard | xargs -0 cksum --  # each new file: checksum, size, name
  } 2>&1 | git hash-object --stdin
}
[ "${1:-}" = tree ] && { tree; exit; }
[ "$(jq -r '.stop_hook_active // false' 2>/dev/null)" = true ] && exit 0

# A root session keeps its own record of a child: another session can be open in there.
state=$(git rev-parse --git-dir)/harness${HARNESS_CHILD:+/root}
base=$(cat "$state/base" 2>/dev/null || true)
children=""
problems=""
finish() {
  [ -z "$children$problems" ] && exit 0
  [ -z "$children" ] || [ -z "$problems" ] || children="${children}In the root:
"
  printf 'harness: not ready to stop.\n%s%s' "$children" "$problems" >&2
  exit 2
}

# Child repos (.harness/REPOS.md): the same gate in each; one that didn't change passes at once.
if [ -z "${HARNESS_CHILD:-}" ]; then
  wrong=$(sh .harness/scripts/verify.sh --repos 2>&1 >/dev/null)  # empty for a verify.sh older than the list
  [ -z "$wrong" ] || problems="$wrong
"
  while read -r repo; do
    [ -e "$repo/.git" ] || continue
    out=$(cd "$repo" && HARNESS_CHILD=1 bash "$here/stop.sh" 2>&1 </dev/null) || children="${children}In $repo:
${out#*$'\n'}
"
  done < <({ sh .harness/scripts/verify.sh --repos 2>/dev/null | cut -f 1; echo "$unlisted"; } | sort -u)
fi
# What a child had unfinished before this session is not this session's to answer for.
[ -n "${HARNESS_CHILD:-}" ] && [ "$(tree)" = "$(cat "$state/start" 2>/dev/null)" ] && exit 0
[ -n "$base" ] || base=$(git rev-parse HEAD 2>/dev/null) || finish   # no commits yet: nothing to diff

# Everything that differs from the session's start: commits since base, uncommitted, untracked.
changed=$( { git diff --name-only "$base" 2>/dev/null; git ls-files --others --exclude-standard; } | sort -u)

# ROADMAP items, one "<FID> <STATUS>" line each. An item is its "- [ ]" line plus indented
# continuation lines; its status is the last status word in it (items wrap, so never grep lines).
items() {
  awk 'function out() {
         if (it != "" && match(it, /F[0-9][0-9][0-9]+/)) {
           id = substr(it, RSTART, RLENGTH); st = ""; s = it
           while (match(s, /NOT STARTED|IN PROGRESS|BLOCKED|IN REVIEW|COMPLETE|DEPRECATED/)) {
             st = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH) }
           print id, st }
         it = "" }
       /^[[:space:]]*- \[[ xX]\]/ { out(); it = $0; next }
       /^[[:space:]]+[^[:space:]]/ && it != "" { it = it " " $0; next }
       { out() }
       END { out() }'
}
now=$(items < .harness/ROADMAP.md 2>/dev/null)

# 1. Code changed this session for an in-progress feature, but the tracking files didn't.
code_changed=$(printf '%s\n' "$changed" | grep -v -e '^\.harness/' -e '^\.claude/' -e '^$' || true)
if [ -n "$code_changed" ] && printf '%s\n' "$now" | grep -q ' IN PROGRESS$'; then
  stale=""
  for f in PROJECT_STATE.md CURRENT_TASK.md; do
    printf '%s\n' "$changed" | grep -qx ".harness/$f" || stale="$stale .harness/$f"
  done
  if [ -n "$stale" ]; then
    problems="${problems}- Code changed this session but not updated:${stale}. Run SESSION-CHECKLIST.md → Session-completion protocol.
"
  fi
fi

# 2. A feature newly COMPLETE (vs. the session's base) needs a CHANGELOG entry with Evidence:.
was=$(git show "$base:.harness/ROADMAP.md" 2>/dev/null | items | awk '$2 == "COMPLETE" {print $1}')
for fid in $(printf '%s\n' "$now" | awk '$2 == "COMPLETE" {print $1}'); do
  printf '%s\n' "$was" | grep -qx "$fid" && continue
  if ! awk -v id="$fid" '/^## /{e=(index($0, id) && index($0, "COMPLETE"))} e && /^Evidence:/{ok=1} END{exit !ok}' .harness/CHANGELOG.md; then
    problems="${problems}- $fid is marked COMPLETE in ROADMAP.md but .harness/CHANGELOG.md has no '## … $fid … COMPLETE' entry with an Evidence: line (verification/acceptance-evidence.md).
"
  fi
done

# 3. Tools find lint and type errors, not a later review. Skipped while the tree is the same as at the
# session's start or the last green run, so a turn that only answers a question costs nothing.
checked=$state/checked
now_tree=$(tree)  # taken before the run: an edit made meanwhile hasn't been checked
if [ -n "$code_changed" ] && [ "$now_tree" != "$(cat "$checked" 2>/dev/null)" ]; then
  if out=$(sh .harness/scripts/verify.sh Lint Typecheck); then
    echo "$now_tree" > "$checked"
  else
    problems="${problems}- Lint or typecheck is red:
$out
"
  fi
fi

finish
