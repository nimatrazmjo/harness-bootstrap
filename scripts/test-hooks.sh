#!/usr/bin/env bash
# Behavior tests for the optional Claude Code hooks shipped by HARNESS-BOOTSTRAP.md.
# Usage: scripts/test-hooks.sh <.claude/hooks dir> <.harness/githooks dir>
# Builds a throwaway git repo with a minimal .harness/, feeds each hook fixture JSON, and
# asserts the exit code. Exit 0 = all pass.
set -u
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX GIT_OBJECT_DIRECTORY  # e.g. run from a git hook
hooks=$(cd "${1:?usage: $0 <claude-hooks-dir> <githooks-dir>}" && pwd)
githooks=$(cd "${2:?usage: $0 <claude-hooks-dir> <githooks-dir>}" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fails=0

expect() {  # expect <exit code> <name> <hook> <json>
  local want=$1 name=$2 hook=$3 json=$4 got
  printf '%s' "$json" | bash "$hooks/$hook" >"$tmp/out" 2>"$tmp/err"; got=$?
  if [ "$got" = "$want" ]; then echo "ok   $name"
  else echo "FAIL $name (want $want, got $got)"; sed 's/^/     /' "$tmp/err"; fails=$((fails + 1)); fi
}

# --- no .harness: every hook is a no-op ---------------------------------------------------
mkdir "$tmp/plain" && cd "$tmp/plain" && git init -q && git commit -q --allow-empty -m init
echo x > dirty.txt
expect 0 "no .harness: stop no-op"      stop.sh     '{"stop_hook_active":false}'
expect 0 "no .harness: pre-tool no-op"  pre-tool.sh '{"tool_name":"Write","tool_input":{"file_path":"x.md","content":"COMPLETE"}}'

# --- harness repo fixture -----------------------------------------------------------------
r="$tmp/repo"; mkdir -p "$r/.harness/phases" && cd "$r" && git init -q -b main
cat > .harness/AGENTS.md <<'EOF'
# AGENTS
EOF
cat > .harness/PROJECT_STATE.md <<'EOF'
## Where we are
- **Active feature(s)**: F001
## Lanes
## Next step
do the thing
## Open blockers
EOF
printf '# CURRENT TASK\n**Feature**: F001\n' > .harness/CURRENT_TASK.md
echo '- [ ] **F001** — thing — IN PROGRESS' > .harness/ROADMAP.md
printf '# CHANGELOG\n' > .harness/CHANGELOG.md
cat > .harness/SESSION-CHECKLIST.md <<'EOF'
| Test (full suite) | `test -f ../green` |
| Check boundaries | `test -f ../arch-ok` |
EOF
git add -A && git commit -q -m init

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
if grep -q "do the thing" "$tmp/out"; then echo "ok   session-start output has next step"
else echo "FAIL session-start output missing next step"; fails=$((fails + 1)); fi
if [ -s .git/harness/base ]; then echo "ok   session-start wrote base"
else echo "FAIL base not written"; fails=$((fails + 1)); fi

expect 0 "stop: nothing changed" stop.sh '{"stop_hook_active":false}'
echo code > app.txt
expect 2 "stop: code changed, tracking stale" stop.sh '{"stop_hook_active":false}'
expect 0 "stop: stop_hook_active lets it stop" stop.sh '{"stop_hook_active":true}'
for f in PROJECT_STATE CURRENT_TASK CHANGELOG; do echo "updated" >> ".harness/$f.md"; done
expect 0 "stop: dirty but tracking updated" stop.sh '{"stop_hook_active":false}'
sed -i.bak 's/IN PROGRESS/COMPLETE/' .harness/ROADMAP.md && rm .harness/ROADMAP.md.bak
expect 2 "stop: COMPLETE without evidence" stop.sh '{"stop_hook_active":false}'
printf '## 2026-01-01 — F001 thing — COMPLETE\nEvidence:\n  - test -> ok\n' >> .harness/CHANGELOG.md
expect 0 "stop: COMPLETE with evidence" stop.sh '{"stop_hook_active":false}'

# stop: ROADMAP items that wrap (status on a continuation line, like this repo's own ROADMAP)
# shellcheck disable=SC2016  # backticks are literal markdown
printf -- '- [ ] **F002** — wrapped\n      item — `deps: F001` —\n      `IN PROGRESS`\n' >> .harness/ROADMAP.md
git add -A && git commit -q -m wrapped && git rev-parse HEAD > .git/harness/base
echo more > app2.txt
expect 2 "stop: wrapped IN PROGRESS item, tracking stale" stop.sh '{"stop_hook_active":false}'
for f in PROJECT_STATE CURRENT_TASK CHANGELOG; do echo "again" >> ".harness/$f.md"; done
expect 0 "stop: wrapped item, tracking updated" stop.sh '{"stop_hook_active":false}'
# shellcheck disable=SC2016
sed -i.bak 's/`IN PROGRESS`/`COMPLETE`/' .harness/ROADMAP.md && rm .harness/ROADMAP.md.bak
expect 2 "stop: wrapped item COMPLETE without evidence" stop.sh '{"stop_hook_active":false}'
printf '## 2026-01-02 — F002 wrapped — COMPLETE\nEvidence:\n  - test -> ok\n' >> .harness/CHANGELOG.md
expect 0 "stop: wrapped item COMPLETE with evidence" stop.sh '{"stop_hook_active":false}'
git add -A && git commit -q -m finished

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
# shellcheck disable=SC2016  # backticks are literal markdown
sed -i.bak 's#`test -f ../green`#`test -f ../green \&\& git -C ../scratch add -A`#' .harness/SESSION-CHECKLIST.md
rm .harness/SESSION-CHECKLIST.md.bak  # `commit -a` hands hooks an absolute GIT_INDEX_FILE
gitexpect ok   "pre-commit: suite running git elsewhere"    git commit -q -a -m suite-git
if { git ls-files; git ls-tree -r --name-only HEAD; } 2>&1 | grep -q leak.txt || ! git status --porcelain >/dev/null 2>&1; then
  echo "FAIL pre-commit: suite's git leaked into this repo's index"; fails=$((fails + 1))
else echo "ok   pre-commit: repo index untouched by the suite's git"; fi
# shellcheck disable=SC2016  # backticks are literal markdown
sed -i.bak 's#`test -f ../green \&\& git -C ../scratch add -A`#`N/A` (no suite yet)#' .harness/SESSION-CHECKLIST.md
rm ../green .harness/SESSION-CHECKLIST.md.bak
gitexpect ok   "pre-commit: N/A suite row skips the gate"   git commit -q -a -m na
# shellcheck disable=SC2016
sed -i.bak 's#`N/A` (no suite yet)#`test -f ../green`#' .harness/SESSION-CHECKLIST.md && rm .harness/SESSION-CHECKLIST.md.bak
touch ../green && git commit -q -a -m restore
git init -q --bare ../remote.git && git remote add origin ../remote.git
gitexpect ok   "pre-push: new branch"                       git push -q origin HEAD:refs/heads/main
echo b >> g.txt && git commit -q -am y
gitexpect ok   "pre-push: fast-forward"                     git push -q origin HEAD:main
git reset -q --hard HEAD~1 && echo c >> g.txt && git commit -q -am z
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
# shellcheck disable=SC2016  # backticks are literal markdown
sed -i.bak 's#`test -f ../arch-ok`#`n/a` (F004)#' .harness/SESSION-CHECKLIST.md && rm .harness/SESSION-CHECKLIST.md.bak
rm ../arch-ok
expect 0 "pre-tool: COMPLETE with n/a boundaries row skips" pre-tool.sh "$edit_complete"
# shellcheck disable=SC2016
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

echo; [ "$fails" = 0 ] && echo "all hook tests passed" || echo "$fails hook test(s) failed"
[ "$fails" = 0 ]
