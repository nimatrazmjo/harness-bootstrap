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
unset CI  # verify.sh is quieter there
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
r="$tmp/repo"; mkdir -p "$r/.harness/phases" "$r/.harness/scripts" "$r/.harness/rules" && cd "$r" && git init -q -b main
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
echo '# Conventions' > .harness/rules/conventions.md
cat > .harness/SESSION-CHECKLIST.md <<'EOF'
| Typecheck | n/a |
| Lint | `<lint>` |
| Test (full suite) | `test -f ../green` |
| Check boundaries | `test -f ../arch-ok` |
| E2E | n/a |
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
rm -r sub
printf '%s\n' '| Lint | `<lint>` |' '| Typecheck | n/a |' '| Test (full suite) | `<test>` |' '| Check boundaries | n/a |' '| E2E | n/a |' \
  > .harness/SESSION-CHECKLIST.md
vexpect 0 "verify: nothing is set"
check "verify: it says that nothing is checked" grep -q "^note  nothing checks your code yet" "$tmp/out"
sed -i.bak 's/`<test>`/`true`/' .harness/SESSION-CHECKLIST.md && rm .harness/SESSION-CHECKLIST.md.bak
vexpect 0 "verify: one row is set"
check "verify: no notes, and none about gates in a repo without them" sh -c '! grep -q "^note" "$1"' _ "$tmp/out"
mkdir .harness/githooks && printf '#!/bin/sh\n' | tee .harness/githooks/pre-push > .harness/githooks/pre-commit && chmod +x .harness/githooks/*
gates() {  # gates <on|off> <name>
  vexpect 0 "verify: gates, $2"
  if grep -q "^note  git gates are off" "$tmp/out"; then got=off; else got=on; fi
  check "verify: gates $1, $2" [ "$got" = "$1" ]
}
gates off "a fresh clone"
check "verify: it says how to turn them on" grep -q "git config core.hooksPath .harness/githooks" "$tmp/out"
CI=true gates on "not a topic in CI"
printf '#!/bin/sh\nexit 1\n' > .git/hooks/pre-commit; chmod +x .git/hooks/pre-commit; gates off "own hooks"
printf '#!/bin/sh\nsh .harness/githooks/pre-commit\n' > .git/hooks/pre-commit; gates off "own hooks that call only pre-commit"
printf '#!/bin/sh\nsh .harness/githooks/pre-push "$@"\n' > .git/hooks/pre-push; chmod +x .git/hooks/pre-push
gates on "own hooks that call them"
expect 0 "session-start: own hooks that call them" session-start.sh '{"source":"startup"}'
check "session-start: agrees with verify.sh" sh -c '! grep -q "Git gates OFF" "$1"' _ "$tmp/out"
printf '#!/bin/sh\n# sh .harness/githooks/pre-commit\n' > .git/hooks/pre-commit; gates off "a call that is commented out"
printf '#!/bin/sh\nsh ".harness/githooks/$(basename "$0")" "$@"\n' > .git/hooks/pre-commit; gates on "a call by name"
printf '#!/bin/sh\nd=.harness/githooks\n"$d/pre-commit"\n' > .git/hooks/pre-commit; gates on "a call through a variable"
printf '#!/bin/sh\nlefthook run\n' | tee .git/hooks/pre-commit > .git/hooks/pre-push; gates off "lefthook that doesn't call them"
mv .git/hooks/pre-push "$tmp/stub-pre-push"
printf 'run: sh .harness/githooks/pre-commit\nrun: sh .harness/githooks/pre-push\n' > lefthook.yml; gates off "lefthook installed for one hook"
printf '#!/bin/sh\ngit lfs pre-push "$@"\n' > .git/hooks/pre-push; chmod +x .git/hooks/pre-push; gates off "the other hook is another tool's"
rm .git/hooks/pre-commit; gates off "lefthook set up, but not installed here"
expect 0 "session-start: lefthook not installed here" session-start.sh '{"source":"startup"}'
check "session-start: says that gates are off" grep -q "Git gates OFF" "$tmp/out"
mv lefthook.yml .pre-commit-config.yaml; printf '#!/bin/sh\n# File generated by pre-commit: https://pre-commit.com\n' > .git/hooks/pre-commit
chmod +x .git/hooks/pre-commit; gates off "pre-commit framework, installed for one hook"
cp .git/hooks/pre-commit .git/hooks/pre-push; gates on "pre-commit framework, both"; rm .pre-commit-config.yaml
printf '#!/bin/sh\nlefthook run\n' > .git/hooks/pre-commit; mv "$tmp/stub-pre-push" .git/hooks/pre-push
for f in lefthook.yml lefthook.yaml .lefthook.yml lefthook.toml .config/lefthook.json; do mkdir -p .config
  printf 'run: sh .harness/githooks/pre-commit\nrun: sh .harness/githooks/pre-push\n' > $f; gates on "$f that calls them"; rm $f
done
rm .git/hooks/pre-commit .git/hooks/pre-push
for h in pre-commit pre-push; do ln -s "../../.harness/githooks/$h" ".git/hooks/$h"; done; gates on "links to ours"
rm .git/hooks/pre-commit; ln -s /usr/bin/false .git/hooks/pre-commit; rm .git/hooks/pre-push; gates off "a link to something else"
check "verify: it doesn't advise to replace that link" grep -q "from your own hooks" "$tmp/out"
expect 0 "session-start: a link to something else" session-start.sh '{"source":"startup"}'
check "session-start: leaves it on" [ -z "$(git config core.hooksPath)" ]
rm .git/hooks/pre-commit; rm -rf .git/harness
git config core.hooksPath "$r/.harness/githooks"; gates on "absolute path"
git config core.hooksPath .harness/githooks; gates on "as documented"
chmod -x .harness/githooks/pre-commit; gates off "hooks that git can't run"
check "verify: it says chmod" grep -q "chmod +x .*pre-commit" "$tmp/out"
expect 0 "session-start: hooks that git can't run" session-start.sh '{"source":"startup"}'
check "session-start: says chmod too" grep -q "Git gates OFF.*chmod +x" "$tmp/out"
rm -rf .git/harness
git config --unset core.hooksPath; rm -r .harness/githooks
echo '| Lint | `echo NEW-FAILURE; false` |' > .harness/SESSION-CHECKLIST.md
rm -rf .git/harness; mkdir -p .git/harness/verify.log  # a log it can't replace, as with a read-only .git
vexpect 1 "verify: red, and the log can't be written" Lint
check "verify: the result without noise or a wrong log" sh -c '
  [ "$(cat "$1")" = "FAIL  Lint: echo NEW-FAILURE; false
NEW-FAILURE" ]' _ "$tmp/out"
rm -r .git/harness; mkdir "$tmp/stub"; printf '#!/bin/sh\nexit 1\n' > "$tmp/stub/mktemp"; chmod +x "$tmp/stub/mktemp"
PATH="$tmp/stub:$PATH" vexpect 1 "verify: no temp folder" Lint
check "verify: it says what it needs" grep -q "writable temp folder" "$tmp/out"
# Rows at once: each of these two passes only if the other one is running
meet() { printf 'touch ../%s; for i in 1 2 3 4 5 6 7 8; do [ -f ../%s ] && exit 0; sleep 1; done; exit 1' "$1" "$2"; }
{ echo "| Lint | \`$(meet one two)\` |"; echo "| Typecheck | \`$(meet two one)\` |"; echo '| E2E | n/a |'
  echo '| Check boundaries | `echo BROKEN; false` |'; echo '| Run in parallel | `yes` |'; } > .harness/SESSION-CHECKLIST.md
rm -rf .git/harness; vexpect 1 "verify: in parallel, one red row is red" Lint Typecheck E2E "Check boundaries"
printf '%s\n' "ok    Lint" "ok    Typecheck" "skip  E2E (not set in .harness/SESSION-CHECKLIST.md)" \
  "FAIL  Check boundaries: echo BROKEN; false" BROKEN "Full output: $(cd .git && pwd -P)/harness/verify.log" > "$tmp/want"
check "verify: in parallel, rows run at once and print in the order asked" cmp "$tmp/want" "$tmp/out"
check "verify: in parallel, the red output is on disk" grep -qx BROKEN .git/harness/verify.log
rm -f ../one ../two
# Off without `yes`: the second row passes only if the first one has finished
for row in '' '| Run in parallel | n/a (or yes) |' '| Run in parallel | yes |' '| Run in parallel | no (set `yes` later) |'; do
  rm -f ../later
  printf '%s\n' '| Lint | `sleep 1; touch ../later` |' '| Typecheck | `[ -f ../later ]` |' "$row" > .harness/SESSION-CHECKLIST.md
  vexpect 0 "verify: one row at a time with ${row:-no such row}" Lint Typecheck
done
cp "$tmp/checklist" .harness/SESSION-CHECKLIST.md

# session-start: turns the git gates on, but never displaces hooks the clone already has
mkdir -p .harness/githooks && printf '#!/bin/sh\n' | tee .harness/githooks/pre-push > .harness/githooks/pre-commit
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
was=$(git branch --show-current); git switch -q -c fix/typo
expect 0 "stop: a small change on its own branch isn't the active feature's" stop.sh '{"stop_hook_active":false}'
git switch -q -c chore/harness-x
expect 2 "stop: work on the harness still is" stop.sh '{"stop_hook_active":false}'
git switch -q "$was"; git branch -q -D fix/typo chore/harness-x
# Feature code committed on the default branch counts, also once it is pushed
git clone -q . ../direct && cp .git/harness/base "$tmp/base0" && cd ../direct || exit 1
git switch -q -c main 2> /dev/null; mkdir -p .git/harness; git rev-parse HEAD > .git/harness/base
echo direct > direct.txt; git add -A; git commit -q --no-verify -m "feat: direct"
git update-ref refs/remotes/origin/main HEAD; git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
CLAUDE_PROJECT_DIR=$PWD expect 2 "stop: feature code pushed on the default branch" stop.sh '{"stop_hook_active":false}'
cd "$OLDPWD" || exit 1; rm -rf ../direct
expect 0 "stop: stop_hook_active lets it stop" stop.sh '{"stop_hook_active":true}'
for f in PROJECT_STATE CURRENT_TASK; do echo "updated" >> ".harness/$f.md"; done
expect 0 "stop: dirty but tracking updated" stop.sh '{"stop_hook_active":false}'
sed -i.bak 's/IN PROGRESS/COMPLETE/' .harness/ROADMAP.md && rm .harness/ROADMAP.md.bak
expect 2 "stop: COMPLETE without evidence" stop.sh '{"stop_hook_active":false}'
printf '## 2026-01-01 — F001 thing — COMPLETE\nEvidence:\n  - test -> ok\nVerdict: PASS\n' >> .harness/CHANGELOG.md
expect 2 "stop: COMPLETE with evidence, no proof line" stop.sh '{"stop_hook_active":false}'
echo 'Proof: F001 PASS' >> .harness/CHANGELOG.md
expect 0 "stop: COMPLETE with its proof line" stop.sh '{"stop_hook_active":false}'

# stop: ROADMAP items that wrap (status on a continuation line, like this repo's own ROADMAP)
printf -- '- [ ] **F002** — wrapped\n      item — `deps: F001` —\n      `IN PROGRESS`\n' >> .harness/ROADMAP.md
git add -A && git commit -q -m wrapped && git rev-parse HEAD > .git/harness/base
echo more > app2.txt
expect 2 "stop: wrapped IN PROGRESS item, tracking stale" stop.sh '{"stop_hook_active":false}'
for f in PROJECT_STATE CURRENT_TASK; do echo "again" >> ".harness/$f.md"; done
expect 0 "stop: wrapped item, tracking updated" stop.sh '{"stop_hook_active":false}'
sed -i.bak 's/`IN PROGRESS`/`COMPLETE`/' .harness/ROADMAP.md && rm .harness/ROADMAP.md.bak
expect 2 "stop: wrapped item COMPLETE without evidence" stop.sh '{"stop_hook_active":false}'
printf '## 2026-01-02 — F002 wrapped — COMPLETE\nEvidence:\n  - test -> ok\nProof: F002 PASS\n' >> .harness/CHANGELOG.md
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

# COMPLETE needs a record and every check, whichever agent commits
status() { printf -- '- [ ] **%s** thing — `%s`\n' "$1" "$2" >> .harness/ROADMAP.md; }
proof() { echo "Proof: $1" >> .harness/CHANGELOG.md; }
status F003 COMPLETE; touch ../arch-ok  # so that only the proof is missing
gitexpect fail "pre-commit: COMPLETE without a proof"       git commit -q -a -m finish
for line in 'Verdict: PASS' 'Proof: F003' 'Proof: <F003> PASS' 'Proof: F003 PASS | REVISE' 'Proof: F003 PASS (pending)' \
  'Proof: F003 PASSED' 'Proof: F0031 PASS' 'Proof: F004 PASS' 'Still to do: Proof: F003 PASS' "no 'Proof: F003 PASS' yet" \
  'Proof: F003 REVISE' '<!-- Proof: F003 PASS -->'; do
  echo "$line" >> .harness/CHANGELOG.md
  gitexpect fail "pre-commit: no proof in \"$line\""       git commit -q -a -m finish
done
proof 'F003 PASS'; rm ../arch-ok
gitexpect fail "pre-commit: COMPLETE while another check is red" git commit -q -a -m finish
check "pre-commit: it names that check" grep -q "^FAIL  Check boundaries" "$tmp/err"
touch ../arch-ok; git add .harness/ROADMAP.md
gitexpect fail "pre-commit: COMPLETE staged, its proof not" git commit -q -m finish
gitexpect ok   "pre-commit: COMPLETE with proof and green checks" git commit -q -a -m finish
rm ../arch-ok; status F004 COMPLETE; proof 'F004 ADOPTED'
gitexpect ok   "pre-commit: an adopted feature needs no Checker" git commit -q -a -m adopt
touch ../arch-ok; status F005 COMPLETE; proof 'F005 PASS'
sed -i.bak 's#`test -f ../green`#n/a#' .harness/SESSION-CHECKLIST.md && rm .harness/SESSION-CHECKLIST.md.bak
gitexpect fail "pre-commit: COMPLETE in a repo that runs no tests" git commit -q -a -m finish
git checkout -q HEAD -- .harness; git reset -q
for tail in '<!-- no longer BLOCKED -->' '(was BLOCKED)' '(was `BLOCKED`)' 'unblocks F011, now `NOT STARTED`' '<!-- was
      BLOCKED -->'; do
  proof 'F003 PASS'; printf -- '- [x] **F005** thing — `COMPLETE` %s\n' "$tail" >> .harness/ROADMAP.md
  gitexpect fail "pre-commit: COMPLETE, then ${tail%%$'\n'*}" git commit -q -a -m finish
  git checkout -q -- .harness
done
status F006 COMPLETE; status F007 COMPLETE; proof 'F006 PASS'
gitexpect fail "pre-commit: two features, one proof"        git commit -q -a -m finish
printf -- '  - Proof: F007 PASS \r\n' >> .harness/CHANGELOG.md
gitexpect ok   "pre-commit: two features, two proofs"       git commit -q -a -m finish
status F005 "IN PROGRESS\` <!-- COMPLETE after review --> \`"; echo 'COMPLETE means done.' >> .harness/ROADMAP.md; rm ../arch-ok
gitexpect ok   "pre-commit: the word COMPLETE in prose"     git commit -q -a -m prose
printf 'Caf\351 orders\n- [ ] **F008** caf\351 — `COMPLETE`\n' >> .harness/ROADMAP.md
LC_ALL=en_US.UTF-8 gitexpect fail "pre-commit: COMPLETE in a roadmap that isn't UTF-8" git commit -q -a -m finish
printf 'Caf\351\nProof: F008 PASS\n' >> .harness/CHANGELOG.md; touch ../arch-ok
LC_ALL=en_US.UTF-8 gitexpect ok "pre-commit: and its proof is found" git commit -q -a -m finish
rm ../arch-ok; git reset -q --hard HEAD~1
mv .harness/ROADMAP.md "$tmp/roadmap"; mkdir .harness/ROADMAP.md  # there, but it can't be read
check "complete: a roadmap that can't be read" sh -c '! sh .harness/scripts/verify.sh --complete HEAD 2> /dev/null'
rmdir .harness/ROADMAP.md; mv "$tmp/roadmap" .harness/ROADMAP.md
echo '- [x] F008 thing — COMPLETE, was IN REVIEW' >> .harness/ROADMAP.md
gitexpect fail "pre-commit: two statuses"                   git commit -q -a -m finish
check "pre-commit: it asks for one" grep -q "F008 needs one status" "$tmp/err"
git checkout -q -- .harness
for item in '- [x] **F008** thing' '- [x] ✅ ~~**F008**~~ thing' '- [x] [F008](phases/x.md) thing' '* [x] F008 — `COMPLETE`' '- [ ] F008 thing

      status: `COMPLETE`'; do
  printf '%s\n' "$item" >> .harness/ROADMAP.md
  gitexpect fail "pre-commit: finished as ${item%%$'\n'*}"  git commit -q -a -m finish
  git checkout -q -- .harness
done
echo '- [ ] **F008** thing — `deps: F003 (COMPLETE)` — `NOT STARTED`' >> .harness/ROADMAP.md
gitexpect ok   "pre-commit: COMPLETE among the deps"        git commit -q -a -m plan
# Everyday roadmaps: a status word in the title, sub-tasks, other features named below an item
printf '%s\n' '- [ ] **F008** Block users: BLOCKED list page — `IN PROGRESS`' '  - [x] F008 tests written' '  - [x] F003 still works' \
  '- [ ] **F009** COMPLETE the form — `IN PROGRESS`' >> .harness/ROADMAP.md
gitexpect ok   "pre-commit: sub-tasks ticked, title words"  git commit -q -a -m progress
check "status: the field, not the title" [ "$(sh .harness/scripts/verify.sh --status | grep -E 'F00[89]' | tail -2 | tr '\n' ' ')" = "F008 IN PROGRESS F009 IN PROGRESS " ]
sed -i.bak '/list page/s/IN PROGRESS/COMPLETE/' .harness/ROADMAP.md && rm .harness/ROADMAP.md.bak; touch ../arch-ok
gitexpect fail "pre-commit: such a feature needs its proof" git commit -q -a -m finish
proof 'F008 PASS'; gitexpect ok "pre-commit: and then it commits" git commit -q -a -m finish
git reset -q --hard HEAD~1
printf '%s\n' '- [ ] **F010** thing' '  - [x] step' '  - status: `COMPLETE`' >> .harness/ROADMAP.md
gitexpect fail "pre-commit: the status after a sub-task"    git commit -q -a -m finish
git checkout -q -- .harness
echo '- [ ] F010 — COMPLETE (was `BLOCKED`)' >> .harness/ROADMAP.md
gitexpect fail "pre-commit: COMPLETE before another status in backticks" git commit -q -a -m finish
git checkout -q -- .harness
# What each item reads as: a line of the roadmap per argument, then the wanted "<FID> <STATUS>" lines
reads() {
  local want=$1; shift; printf '%s\n' "$@" > .harness/ROADMAP.md
  check "status: ${*: -1} -> $want" [ "$(sh .harness/scripts/verify.sh --status | tr '\n' ',')" = "$want," ]
}
reads "F010 UNCLEAR BLOCKED" '- [x] **F010** thing — COMPLETE — was `BLOCKED`'
reads "F010 UNCLEAR BLOCKED" '- [x] F010 **COMPLETE** — was `BLOCKED`'
reads "F010 UNCLEAR BLOCKED" '- [x] F010 thing — COMPLETE ✅ was `BLOCKED`'
reads "F010 UNCLEAR BLOCKED" '- [x] F010 thing — `COMPLETE`, was `BLOCKED`'
reads "F002 NOT STARTED" '- [ ] **F002** — COMPLETE rewrite `NOT STARTED`'
reads "F001 IN PROGRESS" '- [ ] F001: COMPLETE the wizard `IN PROGRESS`'
reads "F001 NOT STARTED" '- [ ] F001 thing, after F008 is COMPLETE — `NOT STARTED`'
reads "F011 IN PROGRESS" '- [ ] **F011** — thing — `IN PROGRESS`' '  - [x] step one — `COMPLETE`' '    more on it: `COMPLETE`'
reads "F001 ,F012 COMPLETE" '- [ ] **F012** thing' '  - [x] F001 still works' '  - status: `COMPLETE`'
reads "F013 COMPLETE,F012 IN PROGRESS" '- [ ] **F012** thing — `IN PROGRESS`' '  - [x] F013 part' '    `COMPLETE`'
reads "F012 COMPLETE,F013 BLOCKED" '- [ ] Release one' '  - [x] F012 a — `COMPLETE`' '  - [ ] F013 b — `BLOCKED`'
git checkout -q -- .harness
# Merging a main where someone finished a feature before there were proof lines
here_branch=$(git branch --show-current); git switch -q -c theirs; status F010 COMPLETE; echo theirs > clash.txt; git add -A
git commit -q --no-verify -m theirs; git switch -q "$here_branch"; echo ours > clash.txt; git add -A; git commit -q -m ours 2> /dev/null
git merge -q theirs > /dev/null 2>&1; echo both > clash.txt; git add -A
gitexpect ok   "pre-commit: a merge brings in a finished feature" git commit -q -m merge
git reset -q --hard HEAD~1; git merge -q theirs > /dev/null 2>&1; echo both > clash.txt; status F011 COMPLETE; git add -A
gitexpect fail "pre-commit: but not one finished in the merge" git commit -q -m merge
git merge --abort 2> /dev/null; git reset -q --hard; git branch -q -D theirs; rm ../arch-ok
status F008 "IN PROGRESS"; echo '      INCOMPLETE without F009' >> .harness/ROADMAP.md
gitexpect ok   "pre-commit: INCOMPLETE isn't COMPLETE"      git commit -q -a -m prose
# Reopened (F003 had a PASS, F004 was adopted): only a new line counts, wherever it is.
touch ../arch-ok
move() { sed -i.bak "/$1/s/\`$2\`/\`$3\`/" .harness/ROADMAP.md && rm .harness/ROADMAP.md.bak; }
printf '#!/bin/sh\n' > "$tmp/stub/sleep" && chmod +x "$tmp/stub/sleep"  # no real wait between verify.sh's retries
for f in F003 F004; do
  move $f COMPLETE 'IN PROGRESS'; echo 'CI: https://example.com' >> .harness/CHANGELOG.md
  git commit -q -a -m reopen 2> /dev/null; move $f 'IN PROGRESS' COMPLETE
  gitexpect fail "pre-commit: $f reopened, only its old proof" git commit -q -a -m finish
  for unreadable in HEAD:.harness/CHANGELOG.md HEAD:.harness/ROADMAP.md :.harness/ROADMAP.md; do  # git repacking, a damaged repo
    git add -A
    printf '#!/bin/sh\n[ "$1 $2" != "show %s" ] || exit 128\nexec "%s" "$@"\n' "$unreadable" "$(command -v git)" > "$tmp/stub/git"
    chmod +x "$tmp/stub/git"
    check "complete: it doesn't pass when git can't read $unreadable" \
      sh -c '! PATH="$1:$PATH" sh .harness/scripts/verify.sh --complete 2> "$2" && grep -q "can.t read" "$2"' _ "$tmp/stub" "$tmp/err"
    rm "$tmp/stub/git"
  done
  printf '#!/bin/sh\nexit 2\n' > "$tmp/stub/awk"; chmod +x "$tmp/stub/awk"
  check "complete: it doesn't pass when awk fails" sh -c '! PATH="$1:$PATH" sh .harness/scripts/verify.sh --complete 2> /dev/null' _ "$tmp/stub"
  rm "$tmp/stub/awk"
  { echo "Proof: $f PASS"; cat .harness/CHANGELOG.md; } > "$tmp/log" && cp "$tmp/log" .harness/CHANGELOG.md
  gitexpect ok   "pre-commit: $f reopened, with a new proof" git commit -q -a -m finish
done
rm "$tmp/stub/sleep"
rm ../arch-ok
rm ../green
git config --unset core.hooksPath

# pre-tool: machinery guard
edit_rules="{\"tool_name\":\"Write\",\"tool_input\":{\"file_path\":\"$r/.harness/rules/conventions.md\",\"content\":\"x\"}}"
write() { printf '{"tool_name":"Write","tool_input":{"file_path":"%s","content":"x"}}' "$r/$1"; }
mkdir -p .claude/skills/mine .claude/skills/harness-verify; echo x > .claude/skills/mine/SKILL.md; echo 'Run .harness/scripts/verify.sh' > .claude/skills/harness-verify/SKILL.md
echo '<<FILL: the failover tools>>' > .harness/RUNTIME-CONTINUITY.md; git add -A; git commit -q -m skills
for b in main feature/x feat/F001; do
  git switch -q "$b" 2>/dev/null || git switch -q -c "$b"
  expect 2 "pre-tool: machinery edit on $b" pre-tool.sh "$edit_rules"
done
expect 2 "pre-tool: a skill of the harness" pre-tool.sh "$(write .claude/skills/harness-verify/SKILL.md)"
for f in .claude/skills/mine/SKILL.md .claude/skills/harness-deploy/SKILL.md .claude/agents/mine.md .claude/hooks/mine.sh \
  .harness/scripts/mine.sh .harness/loops/mine.md .harness/verification/mine.md; do
  mkdir -p "${f%/*}"; echo x > "$f"; git add "$f"; git commit -q -m mine
  expect 0 "pre-tool: the user's own $f" pre-tool.sh "$(write "$f")"
done
expect 0 "pre-tool: a file that still has to be filled in" pre-tool.sh "$(write .harness/RUNTIME-CONTINUITY.md)"
printf '#!/bin/sh\n[ "$1" != show ] || exit 128\nexec "%s" "$@"\n' "$(command -v git)" > "$tmp/stub/git"; chmod +x "$tmp/stub/git"
PATH="$tmp/stub:$PATH" expect 2 "pre-tool: git can't read the committed file" pre-tool.sh "$edit_rules"
rm "$tmp/stub/git"
expect 0 "pre-tool: a harness file that isn't committed yet" pre-tool.sh "$(write .harness/loops/goal.md)"
mkdir -p .claude/rules
for f in .claude/rules/tests.md .claude/rules/context.md .claude/agents/evaluator.md .claude/skills/harness-start/SKILL.md; do
  mkdir -p "${f%/*}"; echo '# My own' > "$f"; git add "$f"; git commit -q -m mine
  expect 0 "pre-tool: the user's own $f, a name we use too" pre-tool.sh "$(write "$f")"
done
echo '{ "permissions": {} }' > .claude/settings.json; git add -A; git commit -q -m settings
expect 0 "pre-tool: the user's settings, before ours are in it" pre-tool.sh "$(write .claude/settings.json)"
echo '{ "allow": "sh .harness/scripts/verify.sh" }' > .claude/settings.json; git commit -q -a -m merged
expect 2 "pre-tool: settings with ours in them" pre-tool.sh "$(write .claude/settings.json)"
echo '# F' > .harness/loops/failure-modes.md; git add -A; git commit -q -m base
git switch -q -c chore/harness-r; echo ours > .harness/rules/conventions.md; git commit -q -a -m ours
git switch -q -c other HEAD~1; echo theirs > .harness/rules/conventions.md; git commit -q -a -m theirs
git switch -q chore/harness-r; git rebase other > /dev/null 2>&1
expect 0 "pre-tool: a rebase conflict on chore/harness-*" pre-tool.sh "$edit_rules"
git rebase --abort; git switch -q feat/F001; git switch -q -c feat/F002
git rebase --quiet other > /dev/null 2>&1; echo mine > .harness/rules/conventions.md; git commit -q -a -m mine
git rebase chore/harness-r > /dev/null 2>&1
expect 2 "pre-tool: a rebase conflict on another branch" pre-tool.sh "$edit_rules"
git rebase --abort; git switch -q feat/F001
printf '%s\n' '<<FILL: a paragraph left over>>' '| Lint | `<lint>` |' '| Test (full suite) | `<test>` |' > .harness/SESSION-CHECKLIST.md
git add -A; git commit -q -m holes
expect 0 "pre-tool: a commands table that is still empty" pre-tool.sh "$(write .harness/SESSION-CHECKLIST.md)"
echo '| Typecheck | `n/a` |' >> .harness/SESSION-CHECKLIST.md; git commit -q -a -m "not set"
expect 0 "pre-tool: a table with only n/a in backticks" pre-tool.sh "$(write .harness/SESSION-CHECKLIST.md)"
git switch -q -c chore/harness-t
expect 0 "pre-tool: filling in the table on chore/harness-*" pre-tool.sh "$(write .harness/SESSION-CHECKLIST.md)"
check "pre-tool: doesn't ask" [ ! -s "$tmp/out" ]
git switch -q feat/F001; git branch -q -D chore/harness-t
echo '| Test (full suite) | `npm test` |' >> .harness/SESSION-CHECKLIST.md; git commit -q -a -m commands
git switch -q -c chore/harness-t
expect 0 "pre-tool: changing its commands on chore/harness-*" pre-tool.sh "$(write .harness/SESSION-CHECKLIST.md)"
check "pre-tool: asks the user" jq -e '.hookSpecificOutput.permissionDecision == "ask"' "$tmp/out"
expect 0 "pre-tool: another harness file there" pre-tool.sh "$edit_rules"
check "pre-tool: doesn't ask either" [ ! -s "$tmp/out" ]
git switch -q feat/F001; git branch -q -D chore/harness-t
expect 2 "pre-tool: a filled-in command, holes around it" pre-tool.sh "$(write .harness/SESSION-CHECKLIST.md)"
expect 0 "pre-tool: tracking files" pre-tool.sh "$(write .harness/ROADMAP.md)"
printf '#!/bin/sh\nexit 127\n' > "$tmp/stub/jq"; chmod +x "$tmp/stub/jq"; rm "$tmp/stub/mktemp"
PATH="$tmp/stub:$PATH" expect 2 "pre-tool: without jq it blocks" pre-tool.sh "$edit_rules"
check "pre-tool: and says what to install" grep -q "install jq" "$tmp/err"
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
  echo '# Conventions' > "$1/.harness/rules/conventions.md"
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
# A pull during the session brings in a feature that was finished before there were proof lines
mkrepo "$tmp/pulled"; cd "$tmp/pulled" || exit 1
export CLAUDE_PROJECT_DIR="$tmp/pulled"
expect 0 "stop: a session before a pull" session-start.sh '{"source":"startup"}'
echo '- [x] **F001** old — `COMPLETE`' >> .harness/ROADMAP.md; git commit -q --no-verify -a -m pulled
expect 0 "stop: a pulled feature was checked when it was committed" stop.sh '{"stop_hook_active":false}'
echo '- [x] **F002** new — `COMPLETE`' >> .harness/ROADMAP.md
expect 2 "stop: one that isn't committed yet still needs its proof" stop.sh '{"stop_hook_active":false}'
git checkout -q -- .harness; git config core.hooksPath /dev/null
expect 2 "stop: with the gates off it asks about commits too" stop.sh '{"stop_hook_active":false}'
unset CLAUDE_PROJECT_DIR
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
git -C 'web app' config --unset core.hooksPath
vexpect 1 "root: a child whose gates are off"
check "root: it names that child, and no other" [ "$(grep "^note" "$tmp/out" | grep -c "gates are off")" = 1 -a -n "$(grep '^note  web app: git gates are off' "$tmp/out")" ]
git -C 'web app' config core.hooksPath .harness/githooks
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
# A child whose verify.sh is older than the root's: Stop still reads its roadmap and record.
echo '- [ ] **F001** x — `IN PROGRESS`' > api/.harness/ROADMAP.md
sed -i.bak 's/--complete/--not-there/; s/--status/--not-there/' api/.harness/scripts/verify.sh && rm api/.harness/scripts/verify.sh.bak
git -C api -c core.hooksPath=/dev/null commit -q -a -m older; echo '{"source":"startup"}' | bash "$hooks/session-start.sh" > /dev/null
echo code >> api/app.txt
expect 2 "root: older child, tracking stale" stop.sh '{"stop_hook_active":false}'
check "root: it asks for the tracking files" grep -q "not updated: .harness/PROJECT_STATE.md" "$tmp/err"
git -C api checkout -q app.txt; echo '- [ ] **F001** x — `COMPLETE`' > api/.harness/ROADMAP.md
expect 2 "root: older child, COMPLETE without a record" stop.sh '{"stop_hook_active":false}'
git -C api reset -q --hard HEAD~1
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
git -C "$w/R&D" config --unset core.hooksPath; sh .harness/scripts/verify.sh > "$tmp/out" 2>&1
check "root: the name is whole in a note" grep -q "^note  R&D: git gates are off" "$tmp/out"
repos '| api | | db, web app |' '| web app | | - |'
vexpect 1 "root: an unknown dependency next to one that has to wait"
check "root: it is reported once" [ "$(grep -c "db, which is not in the list" "$tmp/out")" = 1 ]
cp "$tmp/list" .harness/REPOS.md; rm -rf "$w/R&D"
git switch -q -c feat/F002
git -C api switch -q -c chore/harness-y
expect 0 "root: the child's branch decides, not the root's" pre-tool.sh "$edit_child"
git -C api switch -q main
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
