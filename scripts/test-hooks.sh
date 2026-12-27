#!/usr/bin/env bash
# Behavior tests for the executable files shipped by HARNESS-BOOTSTRAP.md: verify.sh, the git
# hooks and the optional Claude Code hooks.
# Usage: scripts/test-hooks.sh <.claude/hooks dir> <.harness/githooks dir>
# (verify.sh is taken from ../scripts next to the githooks dir.)
# Builds a throwaway git repo with a minimal .harness/, runs each script for real, and asserts
# exit code and output. Exit 0 = all pass.
# shellcheck disable=SC2016  # single quotes are deliberate: markdown backticks, sh -c bodies
set -u
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX GIT_OBJECT_DIRECTORY  # e.g. run from a git hook
export GIT_CONFIG_GLOBAL=/dev/null GIT_{AUTHOR,COMMITTER}_NAME=t GIT_{AUTHOR,COMMITTER}_EMAIL=t@example.com
hooks=$(cd "${1:?usage: $0 <claude-hooks-dir> <githooks-dir>}" && pwd)
githooks=$(cd "${2:?usage: $0 <claude-hooks-dir> <githooks-dir>}" && pwd)
verify="$githooks/../scripts/verify.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fails=0

expect() {  # expect <exit code> <name> <hook> <json>
  local want=$1 name=$2 hook=$3 json=$4 got
  printf '%s' "$json" | bash "$hooks/$hook" >"$tmp/out" 2>"$tmp/err"; got=$?
  if [ "$got" = "$want" ]; then echo "ok   $name"
  else echo "FAIL $name (want $want, got $got)"; sed 's/^/     /' "$tmp/err"; fails=$((fails + 1)); fi
}

check() {  # check <name> <command...>: the command must succeed
  local name=$1; shift
  if "$@" >/dev/null 2>&1 </dev/null; then echo "ok   $name"
  else echo "FAIL $name"; fails=$((fails + 1)); fi
}

# --- no .harness: every hook is a no-op ---------------------------------------------------
mkdir "$tmp/plain" && cd "$tmp/plain" && git init -q && git commit -q --allow-empty -m init
echo x > dirty.txt
expect 0 "no .harness: stop no-op"      stop.sh     '{"stop_hook_active":false}'
expect 0 "no .harness: pre-tool no-op"  pre-tool.sh '{"tool_name":"Write","tool_input":{"file_path":"x.md","content":"COMPLETE"}}'

# --- harness repo fixture -----------------------------------------------------------------
r="$tmp/repo"; mkdir -p "$r/.harness/phases" "$r/.harness/scripts" && cd "$r" && git init -q -b main
cp "$verify" .harness/scripts/verify.sh
cp "$githooks/../REPOS.md" .harness/  # as shipped: the file is there, the list is empty
cat > .harness/AGENTS.md <<'EOF'
# AGENTS
EOF
cat > .harness/PROJECT_STATE.md <<'EOF'
## Where we are
- **Active feature(s)**: F001
## Notes for the next agent
mind the gap
EOF
printf '# CURRENT TASK\n**Feature**: F001\n## Exact next step\ndo the thing\n' > .harness/CURRENT_TASK.md
echo '- [ ] **F001** — thing — IN PROGRESS' > .harness/ROADMAP.md
printf '# CHANGELOG\n' > .harness/CHANGELOG.md
cat > .harness/SESSION-CHECKLIST.md <<'EOF'
| Typecheck | n/a |
| Lint | `<lint>` |
| Test (full suite) | `test -f ../green` |
| Check boundaries | `test -f ../arch-ok` |
EOF
git add -A && git commit -q -m init

# --- verify.sh: quiet when green, short when red, no gate off by accident -----------------------
cp .harness/SESSION-CHECKLIST.md "$tmp/checklist"
vexpect() {  # vexpect <exit code> <name> <rows...>; output lands in $tmp/out
  local want=$1 name=$2 got; shift 2
  sh .harness/scripts/verify.sh "$@" >"$tmp/out" 2>&1 <<< "for the caller"; got=$?
  if [ "$got" = "$want" ]; then echo "ok   $name"
  else echo "FAIL $name (want $want, got $got)"; sed 's/^/     /' "$tmp/out"; fails=$((fails + 1)); fi
}
printf '%s\n' '| Action | Command |' '|---|---|' '| Typecheck | `seq 4000` (4,000 passing lines) |' \
  '| Lint   | `seq 3 \| grep -q 2` |' '| Test (full suite) | `true` |' '| Check boundaries | N/A, `false` is red today |' \
  '| E2E | `<e2e>`, later `false` |' '| Prose | no command yet |' > .harness/SESSION-CHECKLIST.md
vexpect 0 "verify: every check green or unset"
printf '%s\n' "ok    Lint" "ok    Typecheck" "ok    Test (full suite)" \
  "skip  Check boundaries (not set in .harness/SESSION-CHECKLIST.md)" \
  "skip  E2E (not set in .harness/SESSION-CHECKLIST.md)" > "$tmp/want"
check "verify: green output is one line per row, unset rows named" cmp "$tmp/want" "$tmp/out"
vexpect 1 "verify: a missing row or one without a command is red, not skipped" Nope Prose Lint
check "verify: it says how to fix the row, and still runs the others" \
  sh -c '[ "$(grep -c "^FAIL .*n/a" "$1")" = 2 ] && grep -qx "ok    Lint" "$1"' _ "$tmp/out"
printf '%s\n' '| Typecheck | `seq 4000; false` |' '| Lint | `printf "%05000d" 7; exit 3` |' \
  '| Test (full suite) | `[ -z "$(cat)" ]` (a check gets no stdin) |' > .harness/SESSION-CHECKLIST.md
vexpect 1 "verify: red checks exit 1"
check "verify: every red row is reported in one run, green ones still run" \
  sh -c 'grep -q "^FAIL  Typecheck: seq 4000; false" "$1" && grep -q "^FAIL  Lint: " "$1" && grep -q "^ok    Test" "$1"' _ "$tmp/out"
check "verify: red output is the last lines, long lines cut" \
  sh -c 'grep -qx 4000 "$1" && ! grep -qx 3960 "$1" && [ "$(wc -c < "$1")" -lt 1500 ]' _ "$tmp/out"
check "verify: full red output is on disk" grep -qx 1 .git/harness/verify.log
mkdir -p sub/dir
check "verify: works from a subdirectory" sh -c 'cd sub/dir && sh ../../.harness/scripts/verify.sh "Test (full suite)"'
printf '%s\n' '| E2E | `sleep 8 & echo started` |' > .harness/SESSION-CHECKLIST.md
SECONDS=0; vexpect 0 "verify: a check that leaves a server running" E2E
check "verify: doesn't wait for that server" [ "$SECONDS" -lt 5 ]
rm -r sub; cp "$tmp/checklist" .harness/SESSION-CHECKLIST.md

# session-start: turns the git gates on, but never displaces hooks the clone already has
mkdir -p .harness/githooks && printf '#!/bin/sh\n' > .harness/githooks/pre-commit
printf '#!/bin/sh\nexit 1\n' > .git/hooks/pre-commit && chmod +x .git/hooks/pre-commit
expect 0 "session-start with own .git/hooks" session-start.sh '{"source":"startup"}'
if [ -z "$(git config core.hooksPath)" ] && grep -q "Git gates OFF" "$tmp/out"; then
  echo "ok   session-start keeps existing .git/hooks + reports"
else echo "FAIL session-start displaced existing .git/hooks"; fails=$((fails + 1)); fi
rm .git/hooks/pre-commit
expect 0 "session-start without own hooks" session-start.sh '{"source":"startup"}'
if [ "$(git config core.hooksPath)" = .harness/githooks ]; then echo "ok   session-start enabled git gates"
else echo "FAIL session-start did not enable git gates"; fails=$((fails + 1)); fi
git config core.hooksPath "$r/.harness/githooks"
expect 0 "session-start with absolute core.hooksPath to the gates" session-start.sh '{"source":"startup"}'
if grep -q "Git gates OFF" "$tmp/out"; then echo "FAIL session-start: absolute gates path reported OFF"; fails=$((fails + 1))
else echo "ok   session-start: absolute gates path counts as on"; fi
git config core.hooksPath .husky
expect 0 "session-start with foreign core.hooksPath" session-start.sh '{"source":"startup"}'
if [ "$(git config core.hooksPath)" = .husky ] && grep -q "Git gates OFF: core.hooksPath is .husky" "$tmp/out"; then
  echo "ok   session-start keeps core.hooksPath + reports"
else echo "FAIL session-start foreign core.hooksPath"; fails=$((fails + 1)); fi
git config --unset core.hooksPath; rm -r .harness/githooks
expect 0 "session-start prints state" session-start.sh '{"source":"startup"}'
check "session-start output: the state with its notes, and the next step" \
  sh -c 'grep -q "Active feature" "$1" && grep -q "mind the gap" "$1" && grep -q "do the thing" "$1"' _ "$tmp/out"
cp .harness/PROJECT_STATE.md "$tmp/state" && seq 500 >> .harness/PROJECT_STATE.md
expect 0 "session-start with an overgrown state file" session-start.sh '{"source":"startup"}'
check "session-start output: stays short, next step still in it" \
  sh -c '[ "$(wc -l < "$1")" -le 75 ] && grep -q "do the thing" "$1"' _ "$tmp/out"
cp "$tmp/state" .harness/PROJECT_STATE.md
if [ -s .git/harness/base ]; then echo "ok   session-start wrote base"
else echo "FAIL base not written"; fails=$((fails + 1)); fi

expect 0 "stop: nothing changed" stop.sh '{"stop_hook_active":false}'
echo code > app.txt
expect 2 "stop: code changed, tracking stale" stop.sh '{"stop_hook_active":false}'
expect 0 "stop: stop_hook_active lets it stop" stop.sh '{"stop_hook_active":true}'
for f in PROJECT_STATE CURRENT_TASK; do echo "updated" >> ".harness/$f.md"; done
expect 0 "stop: dirty but tracking updated" stop.sh '{"stop_hook_active":false}'
sed -i.bak 's/IN PROGRESS/COMPLETE/' .harness/ROADMAP.md && rm .harness/ROADMAP.md.bak
expect 2 "stop: COMPLETE without evidence" stop.sh '{"stop_hook_active":false}'
printf '## 2026-01-01 — F001 thing — COMPLETE\nEvidence:\n  - test -> ok\n' >> .harness/CHANGELOG.md
expect 0 "stop: COMPLETE with evidence" stop.sh '{"stop_hook_active":false}'

# stop: ROADMAP items that wrap (status on a continuation line, like this repo's own ROADMAP)
printf -- '- [ ] **F002** — wrapped\n      item — `deps: F001` —\n      `IN PROGRESS`\n' >> .harness/ROADMAP.md
git add -A && git commit -q -m wrapped && git rev-parse HEAD > .git/harness/base
echo more > app2.txt
expect 2 "stop: wrapped IN PROGRESS item, tracking stale" stop.sh '{"stop_hook_active":false}'
for f in PROJECT_STATE CURRENT_TASK; do echo "again" >> ".harness/$f.md"; done
expect 0 "stop: wrapped item, tracking updated" stop.sh '{"stop_hook_active":false}'
sed -i.bak 's/`IN PROGRESS`/`COMPLETE`/' .harness/ROADMAP.md && rm .harness/ROADMAP.md.bak
expect 2 "stop: wrapped item COMPLETE without evidence" stop.sh '{"stop_hook_active":false}'
printf '## 2026-01-02 — F002 wrapped — COMPLETE\nEvidence:\n  - test -> ok\n' >> .harness/CHANGELOG.md
expect 0 "stop: wrapped item COMPLETE with evidence" stop.sh '{"stop_hook_active":false}'
git add -A && git commit -q -m finished

# stop: typecheck + lint, only after code changed, only when the tree moved, silent when green
git rev-parse HEAD > .git/harness/base
printf '%s\n' '| Typecheck | `echo run >> ../typecheck-runs` |' \
  '| Lint | `test ! -f bad.txt \|\| { echo "bad.txt: no"; exit 1; }` |' > .harness/SESSION-CHECKLIST.md
expect 0 "stop: only harness files changed" stop.sh '{"stop_hook_active":false}'
check "stop: no checks run without a code change" test ! -f ../typecheck-runs
echo code > app3.txt
expect 0 "stop: code changed, checks green" stop.sh '{"stop_hook_active":false}'
check "stop: silent when green" sh -c '[ ! -s "$1" ] && [ ! -s "$2" ]' _ "$tmp/out" "$tmp/err"
expect 0 "stop: same tree again" stop.sh '{"stop_hook_active":false}'
check "stop: unchanged tree is not re-checked" sh -c '[ "$(wc -l < ../typecheck-runs)" -eq 1 ]'
mv app3.txt app4.txt  # same content, new name: imports of it can break
expect 0 "stop: renamed new file" stop.sh '{"stop_hook_active":false}'
check "stop: a rename is re-checked" sh -c '[ "$(wc -l < ../typecheck-runs)" -eq 2 ]'
echo x > bad.txt
expect 2 "stop: lint red blocks" stop.sh '{"stop_hook_active":false}'
check "stop: Claude gets the lint error, and little else" \
  sh -c 'grep -q "bad.txt: no" "$1" && [ "$(wc -l < "$1")" -le 7 ]' _ "$tmp/err"
expect 2 "stop: still red, blocks the next stop too" stop.sh '{"stop_hook_active":false}'
rm bad.txt && sed -i.bak 's/| Lint |/| **Lint** |/' .harness/SESSION-CHECKLIST.md && rm .harness/SESSION-CHECKLIST.md.bak
expect 2 "stop: a reformatted row blocks, it doesn't switch the check off" stop.sh '{"stop_hook_active":false}'
printf '%s\n' '| Typecheck | n/a |' \
  '| Lint | `! grep -q BAD app4.txt \|\| exit 1; [ -f ../edited ] \|\| { touch ../edited; echo BAD > app4.txt; }` |' \
  > .harness/SESSION-CHECKLIST.md
expect 0 "stop: file edited by someone else while the checks run" stop.sh '{"stop_hook_active":false}'
expect 2 "stop: that edit is checked at the next stop" stop.sh '{"stop_hook_active":false}'
expect 0 "stop: new session on a dirty, red tree" session-start.sh '{"source":"startup"}'
expect 0 "stop: a session that changed nothing isn't checked" stop.sh '{"stop_hook_active":false}'
echo "BAD too" > app4.txt
expect 2 "stop: its first edit is checked" stop.sh '{"stop_hook_active":false}'
expect 0 "stop: compacted while red" session-start.sh '{"source":"compact"}'
expect 2 "stop: compaction doesn't wave a red tree through" stop.sh '{"stop_hook_active":false}'
git config --unset core.hooksPath
printf '%s\n' '| Typecheck | n/a |' '| Lint | `! grep -q BAD app4.txt` |' > .harness/SESSION-CHECKLIST.md
echo fine > app4.txt; echo x > ./-n.txt  # a name that reads like an option
expect 0 "stop: new file with a leading dash" stop.sh '{"stop_hook_active":false}'
echo BAD > app4.txt
expect 2 "stop: edits to the other new files are still seen" stop.sh '{"stop_hook_active":false}'
printf '1\nBAD\n' > app3.txt; echo 3 > app4.txt
expect 0 "stop: two new files" stop.sh '{"stop_hook_active":false}'
echo 1 > app3.txt; printf 'BAD\n3\n' > app4.txt
expect 2 "stop: a line moved from one new file to the next is seen" stop.sh '{"stop_hook_active":false}'
printf '%s\n' '| Typecheck | n/a |' '| Lint | `! grep -q BAD app.txt` |' > .harness/SESSION-CHECKLIST.md
git config diff.external true  # a diff tool that shows less than git does
echo more >> app.txt
expect 0 "stop: a committed file edited" stop.sh '{"stop_hook_active":false}'
echo BAD >> app.txt
expect 2 "stop: an edit the user's own diff tool hides is seen" stop.sh '{"stop_hook_active":false}'
git config --unset diff.external; git checkout -q app.txt
rm ./-n.txt app3.txt app4.txt ../typecheck-runs ../edited && cp "$tmp/checklist" .harness/SESSION-CHECKLIST.md

# --- git gates (.harness/githooks): real commits and pushes, however they are typed ----------
git config core.hooksPath "$githooks"
gitexpect() {  # gitexpect <ok|fail> <name> <command...>
  local want=$1 name=$2 got; shift 2
  if "$@" >"$tmp/out" 2>"$tmp/err"; then got=ok; else got=fail; fi
  if [ "$got" = "$want" ]; then echo "ok   $name"
  else echo "FAIL $name (want $want, got $got)"; sed 's/^/     /' "$tmp/err"; fails=$((fails + 1)); fi
}
echo a > g.txt && git add g.txt
gitexpect fail "pre-commit: suite red blocks commit"        git commit -q -m x
gitexpect fail "pre-commit: global options still gated"     git -c user.name=x --no-pager commit -q -m x
gitexpect fail "pre-commit: from a subdirectory"            sh -c 'cd .harness && git commit -q -m x'
touch ../green
gitexpect ok   "pre-commit: suite green allows commit"      git commit -q -m "$(printf 'x\n\nwhy: git push --force is banned')"
# a suite that runs git in its own scratch repo must not write into this repo's index
mkdir ../scratch && git -C ../scratch init -q && echo s > ../scratch/leak.txt
sed -i.bak 's#`test -f ../green`#`test -f ../green \&\& git -C ../scratch add -A`#' .harness/SESSION-CHECKLIST.md
rm .harness/SESSION-CHECKLIST.md.bak  # `commit -a` hands hooks an absolute GIT_INDEX_FILE
gitexpect ok   "pre-commit: suite running git elsewhere"    git commit -q -a -m suite-git
if { git ls-files; git ls-tree -r --name-only HEAD; } 2>&1 | grep -q leak.txt || ! git status --porcelain >/dev/null 2>&1; then
  echo "FAIL pre-commit: suite's git leaked into this repo's index"; fails=$((fails + 1))
else echo "ok   pre-commit: repo index untouched by the suite's git"; fi
sed -i.bak 's#`test -f ../green \&\& git -C ../scratch add -A`#`N/A` (no suite yet)#' .harness/SESSION-CHECKLIST.md
rm ../green .harness/SESSION-CHECKLIST.md.bak
gitexpect ok   "pre-commit: N/A suite row skips the gate"   git commit -q -a -m na
sed -i.bak 's#`N/A` (no suite yet)#`test -f ../green`#' .harness/SESSION-CHECKLIST.md && rm .harness/SESSION-CHECKLIST.md.bak
touch ../green && git commit -q -a -m restore 2>/dev/null
git init -q --bare ../remote.git && git remote add origin ../remote.git
gitexpect ok   "pre-push: new branch"                       git push -q origin HEAD:refs/heads/main
echo b >> g.txt && git commit -q -am y 2>/dev/null
gitexpect ok   "pre-push: fast-forward"                     git push -q origin HEAD:main
git reset -q --hard HEAD~1 && echo c >> g.txt && git commit -q -am z 2>/dev/null
gitexpect fail "pre-push: --force rewrite blocked"            git push -q --force origin HEAD:main
gitexpect fail "pre-push: +refspec rewrite blocked"         git push -q origin +HEAD:main
gitexpect fail "pre-push: -C + --force-with-lease blocked"    git -C . push -q --force-with-lease origin HEAD:main
git push -q origin HEAD:refs/heads/side 2>/dev/null
gitexpect ok   "pre-push: branch delete"                    git push -q origin :side
rm ../green
git config --unset core.hooksPath

# pre-tool: COMPLETE gate (boundaries = `test -f ../arch-ok`)
edit_complete="{\"tool_name\":\"Edit\",\"tool_input\":{\"file_path\":\"$r/.harness/ROADMAP.md\",\"old_string\":\"IN PROGRESS\",\"new_string\":\"COMPLETE\"}}"
expect 2 "pre-tool: COMPLETE while boundaries red" pre-tool.sh "$edit_complete"
touch ../arch-ok
expect 0 "pre-tool: COMPLETE while boundaries green" pre-tool.sh "$edit_complete"
sed -i.bak 's#`test -f ../arch-ok`#`n/a` (F004)#' .harness/SESSION-CHECKLIST.md && rm .harness/SESSION-CHECKLIST.md.bak
rm ../arch-ok
expect 0 "pre-tool: COMPLETE with n/a boundaries row skips" pre-tool.sh "$edit_complete"
sed -i.bak 's#`n/a` (F004)#`test -f ../arch-ok`#' .harness/SESSION-CHECKLIST.md && rm .harness/SESSION-CHECKLIST.md.bak
touch ../arch-ok
expect 0 "pre-tool: unrelated ROADMAP edit" pre-tool.sh "{\"tool_name\":\"Edit\",\"tool_input\":{\"file_path\":\"$r/.harness/ROADMAP.md\",\"old_string\":\"a\",\"new_string\":\"b\"}}"

# pre-tool: machinery guard
edit_rules="{\"tool_name\":\"Write\",\"tool_input\":{\"file_path\":\"$r/.harness/rules/conventions.md\",\"content\":\"x\"}}"
git switch -q -c feat/F001
expect 2 "pre-tool: machinery edit on feat/*" pre-tool.sh "$edit_rules"
expect 0 "pre-tool: sprint contract on feat/*" pre-tool.sh "{\"tool_name\":\"Write\",\"tool_input\":{\"file_path\":\"$r/.harness/verification/sprint-contract.md\",\"content\":\"x\"}}"
git switch -q -c chore/harness-x
expect 0 "pre-tool: machinery edit on chore/harness-*" pre-tool.sh "$edit_rules"

# --- a check that runs itself ends -------------------------------------------------------------
echo '| Lint | `[ "$(echo x >> ../depth; wc -l < ../depth)" -lt 9 ] && sh .harness/scripts/verify.sh Lint` |' > .harness/SESSION-CHECKLIST.md
vexpect 1 "verify: a check that runs itself is red" Lint
check "verify: it says so, after one level" sh -c 'grep -q "runs itself" "$1" && [ "$(wc -l < ../depth)" -eq 1 ]' _ "$tmp/out"

# --- a root repo over child repos (.harness/REPOS.md) --------------------------------------------
mkrepo() {  # mkrepo <dir>: a harness whose Lint and Test want "good" in app.txt; each Lint run is counted
  mkdir -p "$1/.harness/scripts" "$1/.harness/phases" "$1/.harness/githooks" "$1/.harness/rules"
  cp "$verify" "$1/.harness/scripts/verify.sh"; cp "$githooks"/* "$1/.harness/githooks/"
  printf '## Where we are\n' > "$1/.harness/PROJECT_STATE.md"
  for f in AGENTS CURRENT_TASK ROADMAP CHANGELOG; do echo "# $f" > "$1/.harness/$f.md"; done
  printf '%s\n' '| Lint | `echo run >> .git/lint-runs; grep -q good app.txt` |' '| Typecheck | n/a |' \
    '| Test (full suite) | `grep -q good app.txt` |' '| Check boundaries | n/a |' '| E2E | n/a |' > "$1/.harness/SESSION-CHECKLIST.md"
  echo good > "$1/app.txt"
  git -C "$1" init -q -b main && git -C "$1" add -A && git -C "$1" commit -q -m init
}
repos() { printf '%s\n' '# Repos' '## Repos' '| Path | Remote | Depends on |' '|:---|---|---|' "$@" > .harness/REPOS.md; }
mkrepo "$tmp/one"; mkrepo "$tmp/two"; mkrepo "$tmp/one/inner"; cp "$githooks/../REPOS.md" "$tmp/one/.harness/"
cd "$tmp/two" && echo bad > app.txt; echo bad > "$tmp/one/inner/app.txt"
CLAUDE_PROJECT_DIR=$tmp/one expect 2 "no root: stop after a cd into another repo checks that repo" stop.sh '{"stop_hook_active":false}'
cd "$tmp/one/inner" || exit 1
CLAUDE_PROJECT_DIR=$tmp/one expect 2 "no root: also when that repo is inside this one" stop.sh '{"stop_hook_active":false}'
# A repo or lane whose verify.sh is older than these hooks: `--repos` is a row it doesn't have.
mkrepo "$tmp/old"; cp "$githooks/../REPOS.md" "$tmp/old/.harness/"; cd "$tmp/old" || exit 1
printf '%s\n' 'echo "FAIL  $1: no command in .harness/SESSION-CHECKLIST.md."; exit 1' > .harness/scripts/verify.sh
git add -A && git commit -q -m old
expect 0 "older verify.sh: Stop is silent on a clean tree" stop.sh '{"stop_hook_active":false}'
expect 0 "older verify.sh: session start" session-start.sh '{"source":"startup"}'
check "older verify.sh: no stray failure in the context" sh -c '! grep -q -e "--repos" "$1"' _ "$tmp/out"
mkrepo "$tmp/fresh-root/api"; cd "$tmp/fresh-root" || exit 1
cp -R api/.harness .harness; repos '| api | | |'; git init -q -b main; echo bad > api/app.txt
expect 2 "root without a commit: Stop still checks the children" stop.sh '{"stop_hook_active":false}'
check "root without a commit: by name" grep -q "^In api:" "$tmp/err"
w="$tmp/root"; mkrepo "$w"; mkrepo "$w/web app"; mkrepo "$w/api"; cd "$w" || exit 1
printf '/web app/\n/api/\n' > .gitignore
repos '| `web app/` | git@x:web.git | `api` |' '| `api` | git@x:api.git | - |'
git add -A && git commit -q -m root
expect 0 "root: session start" session-start.sh '{"source":"startup"}'
check "root: session start names the children and turns their commit gate on" \
  sh -c 'grep -q "^api: branch main, 0 uncommitted" "$1" && grep -q "^web app: branch main" "$1" &&
    [ "$(git -C api config core.hooksPath)" = .harness/githooks ]' _ "$tmp/out"
vexpect 0 "root: children, then its own rows"
printf '%s\n' "ok    api (main $(git -C api rev-parse --short HEAD)), skipped: Typecheck, Check boundaries, E2E" \
  "ok    web app (main $(git -C 'web app' rev-parse --short HEAD)), skipped: Typecheck, Check boundaries, E2E" "ok    Lint" > "$tmp/want"
check "root: a line per child in merge order, with commit and skipped rows" sh -c 'head -3 "$1" | cmp - "$2"' _ "$tmp/out" "$tmp/want"
rm -f .git/lint-runs api/.git/lint-runs 'web app/.git/lint-runs'
vexpect 0 "root: named rows are the root's own" Lint
expect 0 "root: stop, nothing changed" stop.sh '{"stop_hook_active":false}'
check "root: stop ran nothing in the children" sh -c '! ls api/.git/lint-runs "web app/.git/lint-runs"'
echo bad > api/app.txt; git -C api switch -q -c feat/F001
expect 2 "root: stop, a child is red" stop.sh '{"stop_hook_active":false}'
check "root: stop names that child and only runs that one" \
  sh -c 'grep -q "^In api:" "$1" && grep -q "^FAIL  Lint" "$1" && [ -f api/.git/lint-runs ] && [ ! -f "web app/.git/lint-runs" ]' _ "$tmp/err"
export CLAUDE_PROJECT_DIR=$w; cd 'web app' || exit 1
expect 2 "root: stop after a cd into another child" stop.sh '{"stop_hook_active":false}'
check "root: it still names the red one" grep -q "^In api:" "$tmp/err"
mkrepo "$w/unlisted"; cd "$w/unlisted" && echo bad > app.txt
expect 2 "root: a repo that isn't on the list is checked itself" stop.sh '{"stop_hook_active":false}'
check "root: and not as a child" sh -c '! grep -q "^In " "$1"' _ "$tmp/err"
cd "$w/web app" && rm -rf "$w/unlisted"
expect 0 "root: compacted after a cd" session-start.sh '{"source":"compact"}'
check "root: it still prints the root's state" grep -q "^api: branch" "$tmp/out"
cd "$w" && git worktree add -q .claude/worktrees/lane -b lane/F009 && cd .claude/worktrees/lane || exit 1
echo bad > app.txt
expect 2 "root: a lane worktree of the root is checked itself" stop.sh '{"stop_hook_active":false}'
check "root: not the root's children" sh -c '! grep -q "^In " "$1"' _ "$tmp/err"
cd "$w" && git worktree remove --force .claude/worktrees/lane; unset CLAUDE_PROJECT_DIR
echo bad > app.txt
expect 2 "root: Stop, a child and the root are red" stop.sh '{"stop_hook_active":false}'
check "root: each finding is under its own repo" sh -c '
  [ "$(grep -e "^In " -e "^- Lint" "$1" | paste -s -d "|" -)" = "In api:|- Lint or typecheck is red:|In the root:|- Lint or typecheck is red:" ]' _ "$tmp/err"
git checkout -q app.txt
expect 0 "root: stop_hook_active lets it stop" stop.sh '{"stop_hook_active":true}'
vexpect 1 "root: a red child"
check "root: it says which, on what, and still runs the rest" \
  sh -c 'grep -q "^FAIL  api (feat/F001 [0-9a-f]* + changes)" "$1" && grep -q "^ok    web app" "$1" && grep -q "^ok    Lint" "$1"' _ "$tmp/out"
gitexpect fail "root: committing a red child is blocked" git -C api commit -q -a -m x
edit_child="{\"tool_name\":\"Write\",\"tool_input\":{\"file_path\":\"$w/api/.harness/rules/conventions.md\",\"content\":\"x\"}}"
expect 2 "root: a child's machinery is protected on its feature branch" pre-tool.sh "$edit_child"
git -C api switch -q main; git -C api checkout -q app.txt
echo '{"source":"startup"}' | bash "$hooks/session-start.sh" > /dev/null; rm -f api/.git/lint-runs
echo more >> api/app.txt && git -C api commit -q -a -m more 2>/dev/null
expect 0 "root: stop after a commit in a child" stop.sh '{"stop_hook_active":false}'
expect 0 "root: and once more" stop.sh '{"stop_hook_active":false}'
check "root: the committed change was checked, once" [ "$(wc -l < api/.git/lint-runs)" -eq 1 ]
echo '- [ ] **F001** x — `IN PROGRESS`' > api/.harness/ROADMAP.md; echo notes > api/notes.txt
echo '{"source":"startup"}' | bash "$hooks/session-start.sh" > /dev/null
expect 0 "root: a child with unfinished work from before the session is left alone" stop.sh '{"stop_hook_active":false}'
echo more >> api/notes.txt
expect 2 "root: until this session changes it" stop.sh '{"stop_hook_active":false}'
check "root: then its tracking files are asked for" grep -q "not updated: .harness/PROJECT_STATE.md" "$tmp/err"
expect 2 "root: and still are after its lint was green" stop.sh '{"stop_hook_active":false}'
git -C api checkout -q . && rm api/notes.txt
mkrepo "$tmp/elsewhere/api"; echo bad > api/app.txt
CDPATH=$tmp/elsewhere vexpect 1 "root: CDPATH doesn't lead to another folder"
check "root: the red child is still the red one" grep -q "^FAIL  api " "$tmp/out"
CDPATH=$tmp/elsewhere expect 2 "root: nor at Stop" stop.sh '{"stop_hook_active":false}'
echo '| Lint | `echo LINT-ERROR; seq 1 60; false` |' > api/.harness/SESSION-CHECKLIST.md
echo '| Test (full suite) | `seq 1 60; echo TEST-ERROR; false` |' >> api/.harness/SESSION-CHECKLIST.md
log="$(pwd -P)/api/.git/harness/verify.log"
vexpect 1 "root: a child with two long red checks"
check "root: both are named and the last lines of both are there" sh -c '
  grep -q "^FAIL  Lint: " "$1" && grep -q "^FAIL  Test (full suite): " "$1" && grep -q "^TEST-ERROR" "$1" && [ "$(grep -cx 60 "$1")" = 2 ]' _ "$tmp/out"
check "root: and the child's full log" sh -c 'grep -qxF "Full output: $2" "$1" && grep -q LINT-ERROR "$2"' _ "$tmp/out" "$log"
expect 2 "root: Stop on the same child" stop.sh '{"stop_hook_active":false}'
check "root: Stop points at that log too" grep -qxF "Full output: $log" "$tmp/err"
git -C api checkout -q .
cd api || exit 1  # a session of its own in the child, with red work committed
echo '{"source":"startup"}' | bash "$hooks/session-start.sh" > /dev/null
echo bad > app.txt; git -c core.hooksPath=/dev/null commit -q -a -m bad
cd "$w" && echo '{"source":"startup"}' | bash "$hooks/session-start.sh" > /dev/null
expect 0 "root: work from before the root's session isn't the root's" stop.sh '{"stop_hook_active":false}'
cd api || exit 1
CLAUDE_PROJECT_DIR=$w/api expect 2 "root: the child's own session still has to fix it" stop.sh '{"stop_hook_active":false}'
git reset -q --hard HEAD~1; cd "$w" || exit 1
cp .harness/REPOS.md "$tmp/list"; git -C api checkout -q --detach
repos '| api | | -'
vexpect 0 "root: a child on no branch, no closing pipe needed"
check "root: it says detached" grep -q "^ok    api (detached [0-9a-f]*)" "$tmp/out"
git -C api switch -q main
mkrepo "$w/R&D"; repos '| R&D | | |'
expect 0 "root: session start, a name with &" session-start.sh '{"source":"startup"}'
check "root: the name is whole" grep -q "^R&D: branch main" "$tmp/out"
repos '| api | | db, web app |' '| web app | | - |'
vexpect 1 "root: an unknown dependency next to one that has to wait"
check "root: it is reported once" [ "$(grep -c "db, which is not in the list" "$tmp/out")" = 1 ]
cp "$tmp/list" .harness/REPOS.md; rm -rf "$w/R&D"
git switch -q -c feat/F002
expect 0 "root: the child's branch decides, not the root's" pre-tool.sh "$edit_child"
expect 2 "root: its own machinery is protected on its own branch" pre-tool.sh "${edit_child/\/api\//\/}"
expect 2 "root: so is the list of repos" pre-tool.sh "{\"tool_name\":\"Write\",\"tool_input\":{\"file_path\":\"$w/.harness/REPOS.md\",\"content\":\"x\"}}"
mkdir plain; git init -q bare-child
for c in plain gone bare-child; do
  repos "| $c | git@x:$c.git | |"
  vexpect 1 "root: only $c is wrong"
done
repos '| plain | git@x:p.git | |' '| gone dir | git@x:gone.git | |' '| bare-child | | none |' '| api | | |'
vexpect 1 "root: children that are not there"
check "root: each says what to do, the others still run" \
  sh -c 'grep -q "^FAIL  gone dir: .*git clone git@x:gone.git \"gone dir\"$" "$1" && grep -q "^FAIL  plain: " "$1" &&
    grep -q "^FAIL  bare-child: .*Set one up: http" "$1" && grep -q "^ok    api" "$1"' _ "$tmp/out"
expect 0 "root: stop with children that are not there" stop.sh '{"stop_hook_active":false}'
expect 0 "root: session start with children that are not there" session-start.sh '{"source":"startup"}'
check "root: it names each of them" sh -c 'grep -q "^plain: " "$1" && grep -q "^gone dir: " "$1" && grep -q "^bare-child: no harness" "$1"' _ "$tmp/out"
badlist() {  # badlist <word in the message> <rows...>
  local word=$1; shift; repos "$@"
  expect 2 "root: Stop reports it too ($word)" stop.sh '{"stop_hook_active":false}'
  expect 0 "root: session start with a bad list ($word)" session-start.sh '{"source":"startup"}'
  check "root: and shows it ($word)" grep -q "REPOS.md: .*$word" "$tmp/out"
  vexpect 1 "root: bad list again ($word)"
  check "root: bad list is named ($word)" sh -c 'grep -q "^FAIL  .harness/REPOS.md: .*$2" "$1" && grep -q "^ok    Lint" "$1"' _ "$tmp/out" "$word"
}
cp -R api/.harness fresh.harness; git init -q -b main fresh; mv fresh.harness fresh/.harness; echo good > fresh/app.txt
repos '| fresh | | |'
vexpect 0 "root: a child without a commit yet"
check "root: it says so" grep -q "^ok    fresh (main no commit + changes)" "$tmp/out"
repos '| api/ | | `web app/` |' '| web app/ | | - |'
vexpect 0 "root: trailing slashes in both columns"
cp .harness/SESSION-CHECKLIST.md "$tmp/rows"
echo '| Lint | `sh api/.harness/scripts/verify.sh Lint` |' > .harness/SESSION-CHECKLIST.md
vexpect 1 "root: a child's script called without entering the child ends" Lint
check "root: and says it runs itself" grep -q "runs itself" "$tmp/out"
cp "$tmp/rows" .harness/SESSION-CHECKLIST.md
badlist "inside this repo" '| ../x | | |'
badlist "listed twice" '| api | | |' '| api/ | | |'
badlist "not in the list" '| api | | db |'
badlist "three cells" '| web app | api |' '| api | | - |'
badlist "start with" 'api | git@x:api.git | -'
sed -i.bak 's/^## Repos$/## Our repos/' .harness/REPOS.md
vexpect 1 "root: the heading was renamed"
badlist "circle" '| api | | web app |' '| web app | | api |'
repos '| api | | |' '| ../x | | |'
vexpect 1 "root: one bad row"
check "root: the other repos are still checked" grep -q "^ok    api " "$tmp/out"
repos '| api | | web app |' '| web app | | api |'
cd api || exit 1
CLAUDE_PROJECT_DIR=$w expect 2 "root: a bad list is reported after a cd too" stop.sh '{"stop_hook_active":false}'
check "root: by name" grep -q "REPOS.md: .*circle" "$tmp/err"
echo bad > app.txt
CLAUDE_PROJECT_DIR=$w expect 2 "root: a bad list and a red child that it leaves out" stop.sh '{"stop_hook_active":false}'
check "root: both are named" sh -c 'grep -q "REPOS.md: .*circle" "$1" && grep -q "^In api:" "$1" && grep -q "^FAIL  Lint" "$1"' _ "$tmp/err"
git checkout -q app.txt
cd "$w" && git worktree add -q .claude/worktrees/lane2 -b lane/F010 && cd .claude/worktrees/lane2 || exit 1
echo bad > app.txt
CLAUDE_PROJECT_DIR=$w expect 2 "root: a bad list and a red lane" stop.sh '{"stop_hook_active":false}'
check "root: the lane's own lint is named" grep -q "^FAIL  Lint" "$tmp/err"
cd "$w" && git worktree remove --force .claude/worktrees/lane2
cd "$w" || exit 1
repos '| api | | |'; (cd api && ln -s .. up && repos '| up | | |')
vexpect 1 "root: a child that lists its root ends"
check "root: and says why" grep -q "runs itself" "$tmp/out"
expect 0 "root: so does its session start" session-start.sh '{"source":"startup"}'
expect 0 "root: and its stop" stop.sh '{"stop_hook_active":false}'

echo; [ "$fails" = 0 ] && echo "all hook tests passed" || echo "$fails hook test(s) failed"
[ "$fails" = 0 ]
