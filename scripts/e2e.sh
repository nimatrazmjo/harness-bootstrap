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
for f in HARNESS-BOOTSTRAP.md skills/harness-bootstrap/SKILL.md; do
  told=$(sed -n 's/.*[Rr]ead the first \([0-9]*\) lines.*/\1/p' "$f")
  check "$f: the lines to read ($told) end at the banner ($banner)" \
    [ "$told" -gt "$banner" -a "$told" -lt $((banner + 10)) ]
done

documented=$(grep -m 1 "^sed -n .*scaffold:begin" HARNESS-BOOTSTRAP.md)
new_repo() { mkdir "$tmp/$1" && cd "$tmp/$1" && git init -q && cp "$here/HARNESS-BOOTSTRAP.md" . || exit 1; }
scaffold() {  # scaffold <want: created appended skipped refused malformed exit> <name> [option]
  local want=$1 name=$2 got; shift 2
  sh -c "$documented $*" > "$tmp/report" 2>&1; got=$?
  got="$(awk '!/^Note:/ {printf "%s ", $2}' "$tmp/report")$got"
  if [ "$got" = "$want" ]; then echo "ok   $name"
  else echo "FAIL $name (want $want, got $got)"; sed 's/^/     /' "$tmp/report"; fails=$((fails + 1)); fi
}
reported() { check "$1" grep -qxF -e "$2" "$tmp/report"; }
count() { find "$1" -type f | wc -l | tr -d ' '; }

# --- an empty repo ------------------------------------------------------------------------------
new_repo default
scaffold "58 0 0 0 0 0" "empty repo: 58 created"
check "38 under .harness/, 14 under .claude/, so 6 at the root" [ "$(count .harness) $(count .claude)" = "38 14" ]
check "default: every pointer resolves, but for the few that name an optional file" sh -c '
  ! python3 -I "$1/scripts/check-refs.py" . 2>&1 >/dev/null | grep -vE "^([^ ]*\.sh|HARNESS-BOOTSTRAP\.md|\.harness/(AGENTS|README)\.md): [^ ]*(LANES|REPOS|RUNTIME-[A-Z]+|parallel-loop|integration-loop|timer-loop|integrator|harness-lane/SKILL)\.md$"' _ "$here"
check "verify.sh and the hooks work without the optional files" sh -c '
  sh .harness/scripts/verify.sh && echo "{}" | bash .claude/hooks/session-start.sh && echo "{}" | bash .claude/hooks/stop.sh'
cp -R . "$tmp/later"; cd "$tmp/later" || exit 1
scaffold "9 0 58 0 0 0" "the optional files can be added later" --full
rm "$tmp/default/HARNESS-BOOTSTRAP.md"

new_repo empty
scaffold "67 0 0 0 0 0" "--full: 67 created" --full
check "--full: 45 under .harness/, 16 under .claude/" [ "$(count .harness) $(count .claude)" = "45 16" ]
check "--full, at once or later: the same files" sh -c 'diff -r .harness "$1/.harness" && diff -r .claude "$1/.claude"' _ "$tmp/later"
git add -A && git commit -qm scaffold
scaffold "0 0 67 0 0 0" "again: nothing created" --full
check "again: nothing changed" [ -z "$(git status --porcelain)" ]
git rm -q HARNESS-BOOTSTRAP.md  # the last step it documents
check "nothing shipped refers to the deleted bootstrap" sh -c '! git grep -q HARNESS-BOOTSTRAP'
check "every pointer resolves" python3 -I "$here/scripts/check-refs.py" .
echo .claude/worktrees/ >> .git/info/exclude; mkdir -p .claude/worktrees/lane && echo 'See `gone.md`.' > .claude/worktrees/lane/x.md
check "a lane worktree doesn't break the pointer check" python3 -I "$here/scripts/check-refs.py" .
rm -r .claude/worktrees
check "the agent can't change real infrastructure, but can look" python3 -I - .claude/settings.json <<'PY'
import fnmatch, json, sys
rules = [r[5:-1] for r in json.load(open(sys.argv[1]))["permissions"]["deny"] if r.startswith("Bash(")]
def denied(cmd):  # code.claude.com/docs/en/permissions: a trailing " *" also matches nothing, if it is the only *
    return any(fnmatch.fnmatchcase(cmd, r) or (r.endswith(" *") and r.count("*") == 1 and cmd == r[:-2]) for r in rules)
no = ["terraform apply", "terraform -chdir=infra apply", "terraform -chdir=infra destroy -auto-approve",
      "kubectl delete pod x", "kubectl -n prod delete deploy api", "kubectl --context prod apply -f .",
      "helm upgrade api .", "helm --kube-context prod install api .", "helm -n prod uninstall api"]
yes = ["terraform validate", "terraform -chdir=infra plan", "kubectl -n prod get pods", "helm lint .", "helm template ."]
wrong = [c for c in no if not denied(c)] + [c for c in yes if denied(c)]
sys.exit(", ".join(wrong) if wrong else 0)
PY
# Every shipped file, now committed: the edit guard blocks all but tracking and what still has holes.
for f in $(git ls-files .harness .claude); do
  grep -q '<<FILL:' "$f" || printf '{"tool_input":{"file_path":"%s"}}' "$PWD/$f" | bash .claude/hooks/pre-tool.sh 2>/dev/null && echo "$f"
done | while read -r f; do grep -q '<<FILL:' "$f" || echo "$f"; done > "$tmp/open"
check "the edit guard covers every shipped file but the tracking ones" [ "$(xargs -n 1 basename < "$tmp/open" | sort | paste -s -d ' ' -)" = \
  "ADOPTION.md BLOCKERS.md CHANGELOG.md DECISIONS.md LANES.md README.md RUNTIME-SWITCHES.md sprint-contract.md" ]
check "settings.json parses" jq -e . .claude/settings.json
check "an agent can fill in the commands without a prompt" sh -c '! grep -q "SESSION-CHECKLIST" .claude/settings.json'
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
scaffold "56 1 1 0 0 0" "own files: nothing overwritten"
check "the first line names the hooks and permissions, and how to leave them out" \
  sh -c 'head -n 1 "$1" | grep "permission rules and hooks" | grep -q -- "--no-claude"' _ "$tmp/report"
reported "own CLAUDE.md: reported as appended" "appended 1 CLAUDE.md"
reported "own settings.json: reported as skipped" "skipped 1 .claude/settings.json"
check "own CLAUDE.md: text kept, import on a line of its own" \
  sh -c 'grep -qx "no tabs" CLAUDE.md && grep -qx "@.harness/AGENTS.md" CLAUDE.md'
check "own settings.json: untouched" [ "$(cat .claude/settings.json)" = '{"mine": 1}' ]
echo '{"source":"startup"}' | bash .claude/hooks/session-start.sh > "$tmp/start"
check "own git hook: still in charge, and said so" \
  sh -c '! git config core.hooksPath && grep -q "Git gates OFF" "$1"' _ "$tmp/start"
scaffold "0 0 58 0 0 0" "again: the pointer isn't appended twice"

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
scaffold "55 1 1 1 0 1" "symlinks: one pointer for two names, no write through a dangling link"
reported "symlinks: the dangling link is named" "refused 1 GEMINI.md (No such file or directory)"

# --- options, refusals, bad input ----------------------------------------------------------------
new_repo no-claude
scaffold "44 0 0 0 0 0" "--no-claude: 44 created" --no-claude
check "--no-claude: no .claude/" [ ! -e .claude ]
check "--no-claude: no note about .claude/" sh -c '! grep -q "^Note:" "$1"' _ "$tmp/report"
scaffold "7 0 44 0 0 0" "--no-claude --full: 7 more, none of them under .claude/" --no-claude --full

new_repo typo
scaffold "each 1" "a mistyped flag: it says how to use it" --ful
check "a mistyped flag: nothing written" [ ! -e .harness ]

new_repo refused
touch .claude  # a file, so nothing can be written below it (a read-only dir wouldn't stop root)
scaffold "44 0 0 14 0 1" "unwritable .claude/: the other 44 are written, exit 1"
check "unwritable .claude/: refused files are named" grep -q '^refused 14 .claude/settings.json (' "$tmp/report"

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

# --- a root over four repos, all scaffolded with the documented command ----------------------------
fill() {  # fill <row> <command>: the first command of that row in the Commands table
  python3 -I - "$1" "$2" <<'PY'
import re, sys
path = ".harness/SESSION-CHECKLIST.md"
text = open(path, encoding="utf-8").read()
row = re.compile(r"(?m)^\| " + re.escape(sys.argv[1]) + r" \|.*$")
open(path, "w", encoding="utf-8").write(row.sub(lambda _: f"| {sys.argv[1]} | `{sys.argv[2]}` |", text))
PY
}
new_repo root
printf '%s\n' /backend/ /frontend/ /platform/ /k8s/ > .gitignore
sh -c "$documented --full" > /dev/null && rm HARNESS-BOOTSTRAP.md
python3 -I - <<'PY'
path = ".harness/REPOS.md"
text = open(path, encoding="utf-8").read()
rows = "| k8s | git@x:k8s.git | backend, frontend |\n| frontend | git@x:f.git | backend |\n" \
       "| platform | git@x:p.git | - |\n| backend | git@x:b.git | - |\n"
open(path, "w", encoding="utf-8").write(text.replace("|---|---|---|\n", "|---|---|---|\n" + rows))
PY
fill E2E 'grep -qxF "$(cat backend/api.txt)" frontend/uses.txt'
for r in backend frontend platform k8s; do
  new_repo "root/$r"
  sh -c "$documented" > /dev/null && rm HARNESS-BOOTSTRAP.md
  echo "GET /invoices" > api.txt; cp api.txt uses.txt; echo ok > code.txt
  fill Lint "grep -q ok code.txt"; fill "Test (full suite)" "test -s api.txt"
  git add -A && git commit -q -m init
done
cd "$tmp/root" && git add -A && git commit -q -m init && cp "$here/HARNESS-BOOTSTRAP.md" .
scaffold "0 0 67 0 0 0" "root: scaffold again, nothing created" --full
rm HARNESS-BOOTSTRAP.md
check "root: and nothing changed, here or in the children" [ -z "$(git status --porcelain; git -C backend status --porcelain)" ]
check "root: the children stay out of the root's git" sh -c '! git ls-files | grep -q "^backend"'
root_verify() { sh .harness/scripts/verify.sh > "$tmp/verify"; }
root_verify; got=$?
check "root: four green repos and the combined check" sh -c '[ "$1" = 0 ] && grep -qx "ok    E2E" "$2"' _ "$got" "$tmp/verify"
check "root: repos in the order they merge" sh -c 'grep -o "^ok    [a-z0-9]* (" "$1" | tr -dc "a-z0-9\n" | sed "s/^ok//" | paste -s -d " " - | grep -qx "platform backend frontend k8s"' _ "$tmp/verify"
hook() { printf '%s' "$2" | bash ".claude/hooks/$1" > "$tmp/out" 2> "$tmp/err"; }
hook session-start.sh '{"source":"startup"}'
echo bad > backend/code.txt; hook stop.sh '{}'; got=$?
check "root: Stop catches a broken backend and names it" sh -c '[ "$1" = 2 ] && grep -q "^In backend:" "$2" && ! grep -q "^In [fpk]" "$2"' _ "$got" "$tmp/err"
echo ok > backend/code.txt; hook stop.sh '{}'; got=$?
check "root: fixed, Stop is silent" sh -c '[ "$1" = 0 ] && [ ! -s "$2" ]' _ "$got" "$tmp/err"
echo "GET /v2/invoices" > backend/api.txt; root_verify; got=$?
check "root: an API change the frontend missed is red, though every repo is green" sh -c '
  [ "$1" = 1 ] && [ "$(grep -c "^FAIL" "$2")" = 1 ] && grep -q "^FAIL  E2E" "$2" && grep -q "^ok    backend (.*+ changes)" "$2"' _ "$got" "$tmp/verify"
git clone -q "$tmp/root/backend" "$tmp/alone" 2>/dev/null; cd "$tmp/alone" || exit 1
check "root: a child cloned alone works the same" sh -c 'sh .harness/scripts/verify.sh | grep -qx "ok    Lint"'

new_repo full-disk
(ulimit -f 8; sh -c "$documented") > "$tmp/report" 2>&1  # no file may grow past a few KB
check "full disk: the large files are refused" grep -q '^refused [1-9]' "$tmp/report"
sh -c "$documented --full" > "$tmp/report" 2>&1
check "full disk, then again: every file is complete" sh -c 'diff -r .harness "$1/.harness" && diff -r .claude "$1/.claude"' _ "$tmp/empty"

new_repo crlf
awk '{printf "%s\r\n", $0}' "$here/HARNESS-BOOTSTRAP.md" > HARNESS-BOOTSTRAP.md
scaffold "58 0 0 0 0 0" "Windows line endings: 58 created"
check "Windows line endings: not in the files" sh -c '! grep -rqI "$(printf "\r")" .harness .claude'

# --- any agent, no Claude layer: a feature becomes COMPLETE only with proof ----------------------------
new_repo proof; git config core.hooksPath .harness/githooks
scaffold "44 0 0 0 0 0" "proof: scaffold" --no-claude
set_row() { sed -i.bak "s/^| $1 |.*/| $1 | $2 |/" .harness/SESSION-CHECKLIST.md && rm .harness/SESSION-CHECKLIST.md.bak; }
set_row "Test (full suite)" '`test ! -f red`'
printf -- '- [x] **F001** old — `COMPLETE`\n- [ ] **F002** new — `IN PROGRESS`\n' >> .harness/ROADMAP.md
printf '\n## 2026-01-01 — F001 old — COMPLETE\nEvidence:\n  - adopted (pre-harness); baseline suite green\nProof: F001 ADOPTED\n' >> .harness/CHANGELOG.md
check "proof: adopting commits" sh -c 'git add -A && git commit -qm adopt'
sed -i.bak '/F002/s/IN PROGRESS/COMPLETE/' .harness/ROADMAP.md && rm .harness/ROADMAP.md.bak
printf '\n## 2026-01-02 — F002 new — COMPLETE\nEvidence:\n  - test\n' >> .harness/CHANGELOG.md
check "proof: no proof line, no commit" sh -c '! git commit -qam finish'
echo 'Proof: F002 PASS' >> .harness/CHANGELOG.md; touch red
check "proof: red suite, no commit" sh -c '! git commit -qam finish'
rm red
check "proof: with both it commits" git commit -qam finish

# --- the setup skill, from its own folder alone: that's all `npx skills` copies --------------------
unset CLAUDE_SKILL_DIR CLAUDE_PLUGIN_ROOT
check "the skill's copy equals the bootstrap (fix: cp HARNESS-BOOTSTRAP.md skills/harness-bootstrap/assets/)" \
  cmp -s "$here/HARNESS-BOOTSTRAP.md" "$here/skills/harness-bootstrap/assets/HARNESS-BOOTSTRAP.md"
cp -R "$here/skills/harness-bootstrap" "$tmp/the skill"; mkdir "$tmp/skilled"; cd "$tmp/skilled" || exit 1
sed -n '/^```sh$/,/^```$/p' "$tmp/the skill/SKILL.md" | grep -v '^```' > "$tmp/skill.sh"
sh "$tmp/skill.sh" > "$tmp/report" 2>&1; got=$?
check "the skill's command, folder not filled in: exit 1, names the file, writes nothing" \
  sh -c '[ "$1" = 1 ] && grep -q "assets/HARNESS-BOOTSTRAP.md" "$2" && [ -z "$(ls -A)" ]' _ "$got" "$tmp/report"
# An agent fills in the folder, as Claude Code does by itself
sed "s|\${CLAUDE_SKILL_DIR}|$tmp/the skill|" "$tmp/skill.sh" > "$tmp/filled.sh"
check "the skill's command writes the same files" sh -c '
  sh "$1/filled.sh" && rm -rf "$1/default/.git" && diff -r "$1/default" "$1/skilled"' _ "$tmp"
mkdir "$tmp/bare"; cd "$tmp/bare" || exit 1
check "the skill's command takes --no-claude at the end" \
  sh -c 'sh -c "$(cat "$1/filled.sh") --no-claude" | grep -qx "created 44" && [ ! -e .claude ]' _ "$tmp"
check "the skills CLI offers the setup skill only: the daily ones are internal" sh -c '
  [ -z "$(grep -Lx "  internal: true" "$1"/.claude/skills/*/SKILL.md)" ] && ! grep -q "internal:" "$1/skills/harness-bootstrap/SKILL.md"' _ "$here"

echo
if [ "$fails" = 0 ]; then echo "all e2e checks passed"; else echo "$fails e2e check(s) failed"; exit 1; fi
