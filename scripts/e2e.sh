#!/usr/bin/env bash
# End-to-end tests for HARNESS-BOOTSTRAP.md: drop it into a repo and run the command it documents, as
# a user would. Also checks that this repo's own copies of the shipped files haven't drifted.
# Usage: bash scripts/e2e.sh   (one line per check; exit 1 if any failed)
# shellcheck disable=SC2016  # single quotes are deliberate: sh -c bodies
set -u
cd "$(dirname "$0")/.." || exit 1
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX GIT_OBJECT_DIRECTORY  # e.g. run from a git hook
export GIT_CONFIG_GLOBAL=/dev/null GIT_{AUTHOR,COMMITTER}_NAME=t GIT_{AUTHOR,COMMITTER}_EMAIL=t@example.com
here=$PWD
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fails=0

check() {  # check <name> <command...>: the command must succeed
  local name=$1; shift
  if "$@" >/dev/null 2>&1; then echo "ok   $name"
  else echo "FAIL $name"; fails=$((fails + 1)); fi
}

# --- what an agent is told to read ----------------------------------------------------------------
banner=$(grep -n '^ *MACHINERY$' HARNESS-BOOTSTRAP.md | cut -d: -f1)
for f in HARNESS-BOOTSTRAP.md skills/bootstrap/SKILL.md; do
  told=$(sed -n 's/.*[Rr]ead the first \([0-9]*\) lines.*/\1/p' "$f")
  check "$f: the lines to read ($told) end at the banner ($banner)" \
    [ "$told" -gt "$banner" -a "$told" -lt $((banner + 10)) ]
done

documented=$(grep -m 1 "^sed -n .*scaffold:begin" HARNESS-BOOTSTRAP.md)
new_repo() { mkdir "$tmp/$1" && cd "$tmp/$1" && git init -q && cp "$here/HARNESS-BOOTSTRAP.md" . || exit 1; }
scaffold() {  # scaffold <want: created appended skipped refused malformed exit> <name> [option]
  local want=$1 name=$2 got; shift 2
  sh -c "$documented $*" > "$tmp/report" 2>&1; got=$?
  got="$(awk '{printf "%s ", $2}' "$tmp/report")$got"
  if [ "$got" = "$want" ]; then echo "ok   $name"
  else echo "FAIL $name (want $want, got $got)"; sed 's/^/     /' "$tmp/report"; fails=$((fails + 1)); fi
}
reported() { check "$1" grep -qxF -e "$2" "$tmp/report"; }
count() { find "$1" -type f | wc -l | tr -d ' '; }

# --- an empty repo ------------------------------------------------------------------------------
new_repo empty
scaffold "67 0 0 0 0 0" "empty repo: 67 created"
check "45 under .harness/, 16 under .claude/, so 6 at the root" [ "$(count .harness) $(count .claude)" = "45 16" ]
git add -A && git commit -qm scaffold
scaffold "0 0 67 0 0 0" "again: nothing created"
check "again: nothing changed" [ -z "$(git status --porcelain)" ]
git rm -q HARNESS-BOOTSTRAP.md  # the last step it documents
check "nothing shipped refers to the deleted bootstrap" sh -c '! git grep -q HARNESS-BOOTSTRAP'
check "no delimiter leaked into a file" sh -c '! git grep -qE "^(<<<BEGIN|END>>>)$"'
check "every pointer resolves" python3 -I "$here/scripts/check-refs.py" .
echo .claude/worktrees/ >> .git/info/exclude; mkdir -p .claude/worktrees/lane && echo 'See `gone.md`.' > .claude/worktrees/lane/x.md
check "a lane worktree doesn't break the pointer check" python3 -I "$here/scripts/check-refs.py" .
rm -r .claude/worktrees
check "16 files left to fill in" [ "$(git grep -l '<<FILL:' | wc -l)" -eq 16 ]
check "none left to fill in here" sh -c '! grep -rqE "(^|[^\`])<<FILL:" "$1/.harness"' _ "$here"
check "the contract is within 60 lines, shipped and filled in here" \
  sh -c '[ "$(wc -l < .harness/AGENTS.md)" -le 60 ] && [ "$(wc -l < "$1/.harness/AGENTS.md")" -le 60 ]' _ "$here"
check "JSON files parse" sh -c 'jq -e . .harness/graph/graph.json && jq -e . .claude/settings.json'
check "verify.sh before anything is filled in: five skips, not red" \
  sh -c 'sh .harness/scripts/verify.sh > "$1" && [ "$(grep -c "^skip" "$1")" = 5 ]' _ "$tmp/verify"
if bash "$here/scripts/test-hooks.sh" .claude/hooks .harness/githooks > "$tmp/hooks" 2>&1; then
  echo "ok   the scaffolded hooks work ($(grep -c '^ok' "$tmp/hooks") checks)"
else echo "FAIL the scaffolded hooks"; grep -A 3 '^FAIL' "$tmp/hooks"; fails=$((fails + 1)); fi

# --- this repo's copies: all but the filled-in ones, the logs and the active sprint contract ------
drift=""
for f in $(git ls-files); do
  case $f in
    .harness/ADOPTION.md | .harness/BLOCKERS.md | .harness/CHANGELOG.md | .harness/DECISIONS.md | \
    .harness/LANES.md | .harness/RUNTIME-SWITCHES.md | .harness/verification/sprint-contract.md) continue ;;
  esac
  grep -q '<<FILL:' "$f" || cmp -s "$f" "$here/$f" || drift="$drift $f"
done
check "this repo's copies match their blocks${drift:+ — not:$drift}" [ -z "$drift" ]
check "this repo's contract differs only in its project lines" sh -c '
  rules() { sed -n "/^The one contract/,\$p" "$1"; }
  [ -n "$(rules .harness/AGENTS.md)" ] && [ "$(rules .harness/AGENTS.md)" = "$(rules "$1/.harness/AGENTS.md")" ]' _ "$here"

# --- a repo that has its own files --------------------------------------------------------------
new_repo own
printf '# my rules\nno tabs' > CLAUDE.md  # no newline at the end
mkdir .claude && echo '{"mine": 1}' > .claude/settings.json
printf '#!/bin/sh\nexit 1\n' > .git/hooks/pre-commit && chmod +x .git/hooks/pre-commit
scaffold "65 1 1 0 0 0" "own files: nothing overwritten"
reported "own CLAUDE.md: reported as appended" "appended 1 CLAUDE.md"
reported "own settings.json: reported as skipped" "skipped 1 .claude/settings.json"
check "own CLAUDE.md: text kept, import on a line of its own" \
  sh -c 'grep -qx "no tabs" CLAUDE.md && grep -qx "@.harness/AGENTS.md" CLAUDE.md'
check "own settings.json: untouched" [ "$(cat .claude/settings.json)" = '{"mine": 1}' ]
echo '{"source":"startup"}' | bash .claude/hooks/session-start.sh > "$tmp/start"
check "own git hook: still in charge, and said so" \
  sh -c '! git config core.hooksPath && grep -q "Git gates OFF" "$1"' _ "$tmp/start"
scaffold "0 0 67 0 0 0" "again: the pointer isn't appended twice"

# The README's own commands, on a repo with private files and a .gitignore without a last newline.
readme() { sed -n '/^### 3/,/^### 4/p' "$here/README.md" | sed -n '/^```bash/,/^```/p' | grep -v '^```'; }
staged() { git diff --cached --name-only | grep -vE '^(\.harness/|\.claude/(README|settings\.json|hooks|rules|skills|agents)|(AGENTS|CLAUDE|GEMINI)\.md$)'; }
for opt in "" --no-claude; do
  new_repo "readme$opt"
  printf .env > .gitignore; echo SECRET > .env; mkdir .cursor; echo token > .cursor/mcp.json; echo wip > mine.txt
  sh -c "$documented $opt" > /dev/null
  readme | grep -v '^git commit' > "$tmp/readme.sh"; sh "$tmp/readme.sh" > "$tmp/out" 2>&1
  staged > "$tmp/staged"
  check "README commands${opt:+ after $opt}: harness staged, private files not" sh -c '
    [ -n "$(git diff --cached --name-only .harness)" ] && git check-ignore -q .env && git check-ignore -q .claude/settings.local.json &&
    printf "%s\n" .cursor/rules/harness.mdc .github/copilot-instructions.md .gitignore .windsurf/rules/harness.md |
    cmp - "$1"' _ "$tmp/staged"
done

new_repo links
echo '# mine' > AGENTS.md && ln -s AGENTS.md CLAUDE.md && ln -s /nonexistent/x GEMINI.md
scaffold "64 1 1 1 0 1" "symlinks: one pointer for two names, no write through a dangling link"
reported "symlinks: the dangling link is named" "refused 1 GEMINI.md (No such file or directory)"

# --- options, refusals, bad input ----------------------------------------------------------------
new_repo no-claude
scaffold "51 0 0 0 0 0" "--no-claude: 51 created" --no-claude
check "--no-claude: no .claude/" [ ! -e .claude ]

new_repo refused
touch .claude  # a file, so nothing can be written below it (a read-only dir wouldn't stop root)
scaffold "51 0 0 16 0 1" "unwritable .claude/: the other 51 are written, exit 1"
check "unwritable .claude/: refused files are named" grep -q '^refused 16 .claude/settings.json (' "$tmp/report"

new_repo malformed
sed -n '/^# scaffold:begin/,/^# scaffold:end/p' "$here/HARNESS-BOOTSTRAP.md" > HARNESS-BOOTSTRAP.md
printf '%s\n' 'FILE: a.md' '<<<BEGIN' a 'END>>>' 'FILE: ../up.md' '<<<BEGIN' b 'END>>>' "FILE: $tmp/abs.md" \
  '<<<BEGIN' c 'END>>>' 'FILE: no-begin.md' d 'FILE: no-end.md' '<<<BEGIN' e 'FILE: ' '<<<BEGIN' f 'END>>>' \
  'FILE: z.md' '<<<BEGIN' z 'END>>>' >> HARNESS-BOOTSTRAP.md
scaffold "2 0 0 0 5 1" "malformed blocks: the good ones are written, exit 1"
reported "malformed blocks: named" "malformed 5 ../up.md $tmp/abs.md no-begin.md no-end.md "
check "nothing is written outside the repo" sh -c '[ -f a.md ] && [ -f z.md ] && [ ! -e ../up.md ] && [ ! -e ../abs.md ]'

new_repo cut-off
sed -n '/^# scaffold:begin/,/^# scaffold:end/p' "$here/HARNESS-BOOTSTRAP.md" > HARNESS-BOOTSTRAP.md
scaffold "0 0 0 0 0 1" "a download cut off before the files: exit 1"

new_repo full-disk
(ulimit -f 8; sh -c "$documented") > "$tmp/report" 2>&1  # no file may grow past a few KB
check "full disk: the large files are refused" grep -q '^refused [1-9]' "$tmp/report"
sh -c "$documented" > "$tmp/report" 2>&1
check "full disk, then again: every file is complete" sh -c 'diff -r .harness "$1/.harness" && diff -r .claude "$1/.claude"' _ "$tmp/empty"

new_repo crlf
awk '{printf "%s\r\n", $0}' "$here/HARNESS-BOOTSTRAP.md" > HARNESS-BOOTSTRAP.md
scaffold "67 0 0 0 0 0" "Windows line endings: 67 created"
check "Windows line endings: not in the files" sh -c '! grep -rqI "$(printf "\r")" .harness .claude'

# --- the command the plugin's skill gives: the bootstrap stays outside the repo ---------------------
mkdir "$tmp/plugin"; cd "$tmp/plugin" || exit 1
sed -n '/^```sh$/,/^```$/p' "$here/skills/bootstrap/SKILL.md" | grep -v '^```' > "$tmp/skill.sh"
check "the plugin's command writes the same files" sh -c '
  CLAUDE_PLUGIN_ROOT=$1 sh "$2/skill.sh" && rm -rf "$2/empty/.git" && diff -r "$2/empty" "$2/plugin"' _ "$here" "$tmp"

echo
if [ "$fails" = 0 ]; then echo "all e2e checks passed"; else echo "$fails e2e check(s) failed"; exit 1; fi
