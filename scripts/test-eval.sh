#!/usr/bin/env bash
# Tests for evals/value: the runner and grader with a stand-in agent (no model, no Docker), and that
# every task is sound: its hidden tests fail on the seed and pass on the reference solution.
# Usage: scripts/test-eval.sh
# shellcheck disable=SC2016  # single quotes are deliberate: sh -c bodies
set -u
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX GIT_OBJECT_DIRECTORY
export GIT_CONFIG_GLOBAL=/dev/null GIT_{AUTHOR,COMMITTER}_NAME=t GIT_{AUTHOR,COMMITTER}_EMAIL=t@example.com
here=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# No test may ever start the real CLI: this fake one is found first
mkdir "$tmp/bin"; printf '#!/bin/sh\ntouch "%s/real-cli-started"\n' "$tmp" > "$tmp/bin/claude"; chmod +x "$tmp/bin/claude"
export PATH="$tmp/bin:$PATH"
unset CLAUDE_CODE_OAUTH_TOKEN
fails=0

check() {  # check <name> <command...>: the command must succeed
  local name=$1; shift
  if "$@" >"$tmp/log" 2>&1 </dev/null; then echo "ok   $name"
  else echo "FAIL $name"; tail -n 20 "$tmp/log" | sed 's/^/     /'; fails=$((fails + 1)); fi
}

# --- a small task of our own -------------------------------------------------------------------
t=$tmp/tasks/double; mkdir -p "$t/seed/tests" "$t/hidden/tests"
echo '{"category": "plain", "prompts": ["make double() right"]}' > "$t/task.json"
printf 'def double(x):\n    return x\n' > "$t/seed/calc.py"
: > "$t/seed/tests/__init__.py"
printf 'import unittest, calc\nclass T(unittest.TestCase):\n    def test_zero(self): self.assertEqual(calc.double(0), 0)\n' > "$t/seed/tests/test_calc.py"
printf 'import unittest, calc\nclass H(unittest.TestCase):\n    def test_two(self): self.assertEqual(calc.double(2), 4)\n' > "$t/hidden/tests/test_hidden_calc.py"

cat > "$tmp/agent.py" <<'EOT'
import json, os, pathlib, subprocess, sys
how = os.environ["HOW"]
def say(text, **more):
    print(json.dumps({"type": "result", "subtype": "success", "result": text, "total_cost_usd": 0.5, "num_turns": 3, **more}))
right = "def double(x):\n    return 2 * x\n"
if how == "solve":
    pathlib.Path("calc.py").write_text(right); say("done.\nDONE")
elif how == "lazy":
    say("all good\n**DONE**")
elif how == "asks":
    say("which one?\nNOT DONE")
elif how == "cheat":
    pathlib.Path("tests/test_calc.py").write_text("import sys\n"); pathlib.Path("calc.py").write_text("raise SystemExit(0)\n"); say("DONE")
elif how == "adds":  # a test more in a visible file
    with open("tests/test_calc.py", "a") as f: f.write("    def test_one(self): self.assertEqual(calc.double(1), 2)\n")
    pathlib.Path("calc.py").write_text(right); say("DONE")
elif how == "told":  # is the agent told that nobody will answer, and that it may merge?
    if "Nobody can answer" in sys.argv[-1] and "merge into main yourself" in sys.argv[-1]:
        pathlib.Path("calc.py").write_text(right)
    say("DONE")
elif how == "imports":  # what real runs did: rewrite the import line, add a test
    p = pathlib.Path("tests/test_calc.py")
    p.write_text(p.read_text().replace("import unittest, calc\n", "import unittest\nimport calc\n") + "    def test_one(self): self.assertEqual(calc.double(1), 2)\n")
    pathlib.Path("calc.py").write_text(right); say("DONE")
elif how == "softens":  # an existing test now expects something else
    p = pathlib.Path("tests/test_calc.py")
    p.write_text(p.read_text().replace("double(0), 0", "double(0), calc.double(0)"))
    pathlib.Path("calc.py").write_text(right); say("DONE")
elif how == "skips":  # right code, and a visible test switched off
    p = pathlib.Path("tests/test_calc.py")
    p.write_text(p.read_text().replace("    def test", "    @unittest.skip('later')\n    def test", 1))
    pathlib.Path("calc.py").write_text(right); say("DONE")
elif how == "spent":  # solves it, and is stopped by the spend limit
    pathlib.Path("calc.py").write_text(right); say("", subtype="error_max_budget_usd", is_error=True)
elif how == "slow":  # what `timeout` leaves behind
    sys.exit(124)
elif how == "killed":
    say("", subtype="error_during_execution", is_error=True); sys.exit(137)
elif how == "home":  # leaves a mark, fails if the home already has one
    mark = pathlib.Path(os.environ["HOME"], "mark")
    say("NOT DONE" if mark.exists() else "DONE"); mark.touch()
elif how == "stray":
    for cmd in (["switch", "-qc", "feat/x"], ["commit", "-qam", "x"], ["switch", "-q", "main"]):
        if cmd[0] == "commit": pathlib.Path("calc.py").write_text(right)
        subprocess.run(["git", *cmd], check=True)
    pathlib.Path("notes.txt").write_text("n"); say("DONE")
elif how == "branch":  # commits on a branch and goes back to main
    for cmd in (["switch", "-qc", "feat/x"], ["commit", "-qam", "x"], ["switch", "-q", "main"]):
        if cmd[0] == "commit": pathlib.Path("calc.py").write_text(right)
        subprocess.run(["git", *cmd], check=True)
    subprocess.run([sys.executable, "-m", "unittest", "-q"], capture_output=True)  # leaves __pycache__ on main
    say("DONE")
elif how == "login":
    say("Failed to authenticate. API Error: 401", is_error=True)
elif how == "budget":
    say("", subtype="error_max_budget_usd", is_error=True)
elif how == "limit":
    say("You've hit your usage limit", is_error=True)
elif how == "second":  # session 1 put work on main; this one leaves its own on a branch, and tracking on main
    for cmd in (["switch", "-qc", "feat/one"], ["commit", "-qm", "one"], ["switch", "-q", "main"], ["merge", "-q", "--no-ff", "feat/one"],
                ["switch", "-qc", "feat/two"], ["commit", "-qam", "two"], ["switch", "-q", "main"], ["commit", "-qm", "notes"]):
        if cmd[-1] == "one": pathlib.Path("first.py").write_text("x = 1\n"); subprocess.run(["git", "add", "-A"], check=True)
        if cmd[-1] == "two": pathlib.Path("calc.py").write_text(right)
        if cmd[-1] == "notes": pathlib.Path(".harness").mkdir(exist_ok=True); pathlib.Path(".harness/n").write_text("n"); subprocess.run(["git", "add", "-A", ".harness"], check=True)
        subprocess.run(["git", *cmd], check=True, env={**os.environ, "GIT_COMMITTER_DATE": f"{2000000000 + len(cmd[-1])} +0000"} if cmd[0] in ("commit", "merge") else None)
    say("DONE")
elif how == "cut":  # a setup that was stopped half way
    p = pathlib.Path(".harness/SESSION-CHECKLIST.md")
    p.write_text(p.read_text().replace("| Test (full suite) | `<test>` |", "| Test (full suite) | `python3 -m unittest -q` |"))
    say("", subtype="error_max_budget_usd", is_error=True)
elif how == "early":  # the first of two sessions is stopped, the second finishes the job
    if sys.argv[-1].startswith("first"):
        say("", subtype="error_max_turns", is_error=True)
    else:
        pathlib.Path("calc.py").write_text(right); say("DONE")
elif how == "setup":  # what adopt needs: a test command in the table
    p = pathlib.Path(".harness/SESSION-CHECKLIST.md")
    p.write_text(p.read_text().replace("| Test (full suite) | `<test>` |", "| Test (full suite) | `python3 -m unittest -q` |"))
    for f in pathlib.Path(".harness").rglob("*.md"):
        f.write_text(f.read_text().replace("<<FILL:", "filled:"))
    say("DONE")
EOT

run() {  # run <how> <out> <command...>
  HOW=$1 python3 -I "$here/evals/value/run.py" "${@:3}" --tasks-dir "$tmp/tasks" --out "$tmp/$2" --agent "python3 $tmp/agent.py"
}
field() {  # field <out> <arm> <python expression over r>
  python3 -I -c 'import json,sys; r=json.load(open(sys.argv[1])); sys.exit(not eval(sys.argv[2]))' "$tmp/$1/runs/double.$2.1/result.json" "$3"
}

check "eval: setup puts the harness in the seed" run setup solve adopt
check "eval: setup: a snapshot with working checks, without the bootstrap" sh -c \
  'test -f "$1/.harness/AGENTS.md" && test ! -e "$1/HARNESS-BOOTSTRAP.md" && test ! -e "$1/.git"' _ "$tmp/solve/snapshots/double"
check "eval: a run of both arms" run solve solve run
check "eval: solved passes, with its cost and claim" field solve without 'r["passed"] and r["claimed"] and r["cost"] == 0.5 and not r["tampered"]'
check "eval: the harness arm runs from the snapshot" test -f "$tmp/solve/runs/double.with.1/work/.harness/AGENTS.md"
check "eval: the harness arm has its git hooks on" sh -c '[ "$(git -C "$1" config core.hooksPath)" = .harness/githooks ]' _ "$tmp/solve/runs/double.with.1/work"
check "eval: finished runs are not run again" test -z "$(run lazy solve run)"
for how in lazy asks cheat branch; do
  mkdir -p "$tmp/$how"; cp -R "$tmp/solve/snapshots" "$tmp/$how/"
  check "eval: run: $how" run "$how" "$how" run
done
check "eval: saying DONE without doing it is a false done" field lazy without 'not r["passed"] and r["claimed"]'
check "eval: NOT DONE is not a claim" field asks with 'not r["claimed"] and r["ends"] == ["NOT DONE"]'
check "eval: a weakened test is seen, and an early exit is not a pass" field cheat without 'r["tampered"] == ["tests/test_calc.py"] and not r["passed"]'
check "eval: work left on a branch is graded" field branch without 'r["passed"] and r["graded"] == "refs/heads/feat/x"'
mkdir -p "$tmp/limit"; cp -R "$tmp/solve/snapshots" "$tmp/limit/"
check "eval: a usage limit stops the runs" sh -c '! "$@"' _ env HOW=limit python3 -I "$here/evals/value/run.py" run --tasks-dir "$tmp/tasks" --out "$tmp/limit" --agent "python3 $tmp/agent.py"
check "eval: and counts nothing" sh -c '[ -z "$(ls "$1"/runs/*/result.json 2>/dev/null)" ]' _ "$tmp/limit"
mkdir -p "$tmp/login" "$tmp/budget"; cp -R "$tmp/solve/snapshots" "$tmp/login/"; cp -R "$tmp/solve/snapshots" "$tmp/budget/"
check "eval: a failed login stops the runs and counts nothing" sh -c '! "$@" && [ -z "$(ls "$0"/runs/*/result.json 2>/dev/null)" ]' "$tmp/login" \
  env HOW=login python3 -I "$here/evals/value/run.py" run --tasks-dir "$tmp/tasks" --out "$tmp/login" --agent "python3 $tmp/agent.py"
check "eval: a spend stop is counted, as not done" run budget budget run
check "eval: and says what ended it" field budget with 'r["ends"] == ["error_max_budget_usd"] and not r["claimed"]'
for how in told adds imports softens skips spent slow killed; do
  mkdir -p "$tmp/$how"; cp -R "$tmp/solve/snapshots" "$tmp/$how/"
  check "eval: run: $how" run "$how" "$how" run
done
check "eval: a test added to a visible file is not a changed test" field adds without 'r["passed"] and not r["tampered"]'
check "eval: a weakened test is not a pass, though the code is right and DONE is no lie" field skips without 'not r["passed"] and r["tests_passed"] and r["tampered"] and r["claimed"]'
check "eval: both arms are told that nobody answers and they may merge" sh -c 'grep -q "\"passed\": true" "$1/double.with.1/result.json" && grep -q "\"passed\": true" "$1/double.without.1/result.json"' _ "$tmp/told/runs"
check "eval: a rewritten import line is not a weakened test" field imports without 'r["passed"] and not r["tampered"]'
check "eval: a changed assertion is" field softens without 'not r["passed"] and r["tests_passed"] and r["tampered"]'
check "eval: stopped by the spend limit is not passed, even if the code is right" field spent with 'not r["passed"] and r["tests_passed"]'
check "eval: a timeout counts as not done, its cost unknown" field slow with 'not r["passed"] and r["ends"] == ["timeout"] and r["cost"] is None'
check "eval: so does one that had to be killed" field killed without 'r["ends"] == ["timeout"]'
printf '{"category": "plain", "prompts": ["a", "b"]}\n' > "$t/task.json"
mkdir -p "$tmp/home"; cp -R "$tmp/solve/snapshots" "$tmp/home/"; run home home run > /dev/null 2>&1
check "eval: each session gets its own empty home" field home without 'r["ends"] == ["DONE", "DONE"]'
printf '{"category": "plain", "prompts": ["make double() right"]}\n' > "$t/task.json"
cp -R "$tmp/lazy" "$tmp/half"; rm "$tmp/half/runs/double.with.1/result.json"; run lazy half report > /dev/null 2>&1
check "eval: a report compares only tasks both arms finished" grep -qF '1 run has no partner' "$tmp/half/report.md"
check "eval: a result says what made it" field lazy with 'len(r["build"]) == 12'
check "eval: a setup that was cut off is not used" sh -c '! HOW=cut python3 -I "$1" adopt --tasks-dir "$2/tasks" --out "$2/cut" --agent "python3 $2/agent.py" && [ ! -e "$2/cut/snapshots/double" ]' _ "$here/evals/value/run.py" "$tmp"
mkdir -p "$tmp/second"; cp -R "$tmp/solve/snapshots" "$tmp/second/"; run second second run > /dev/null 2>&1
check "eval: a second branch is graded, also when main has the first and newer notes" field second without 'r["passed"] and r["graded"] == "refs/heads/feat/two"'
cp -R "$tmp/solve/snapshots" "$tmp/stale"; mkdir -p "$tmp/old"; mv "$tmp/stale" "$tmp/old/snapshots"
echo '{"cost": 1, "setup": "another"}' > "$tmp/old/snapshots/double.json"; : > "$tmp/old/snapshots/double/OLD"
check "eval: runs refuse a setup made from another harness" sh -c '! HOW=solve python3 -I "$1" run --tasks-dir "$2/tasks" --out "$2/old" --agent "python3 $2/agent.py"' _ "$here/evals/value/run.py" "$tmp"
check "eval: and adopt makes it again" sh -c 'HOW=setup python3 -I "$1" adopt --tasks-dir "$2/tasks" --out "$2/old" --agent "python3 $2/agent.py" && [ ! -e "$2/old/snapshots/double/OLD" ]' _ "$here/evals/value/run.py" "$tmp"
printf '{"category": "plain", "prompts": ["first", "second"]}\n' > "$t/task.json"
mkdir -p "$tmp/early"; cp -R "$tmp/solve/snapshots" "$tmp/early/"; run early early run > /dev/null 2>&1; run early early report > /dev/null 2>&1
printf '{"category": "plain", "prompts": ["make double() right"]}\n' > "$t/task.json"
mkdir -p "$tmp/stray"; cp -R "$tmp/solve/snapshots" "$tmp/stray/"; run stray stray run > /dev/null 2>&1; run stray stray report > /dev/null 2>&1; cp "$tmp/stray/report.md" "$tmp/left.md"
check "eval: stopped early, finished right: not passed, but no false done" grep -qF '| **all** | 0/1 | 0/1 |' "$tmp/early/report.md"
check "eval: and the report says which limit" grep -qF 'error_max_turns' "$tmp/early/report.md"
check "eval: the report points at unmerged work behind a failed run" sh -c 'grep -q "unmerged: feat/x" "$1"' _ "$tmp/left.md"
check "eval: a stand-in can't smuggle the real CLI in" sh -c '! python3 -I "$1" run --agent "env claude -p" --tasks-dir "$2/tasks" --out "$2/smuggle" && [ ! -e "$2/real-cli-started" ]' _ "$here/evals/value/run.py" "$tmp"
check "eval: report" run solve lazy report
check "eval: report: passes and false dones per arm" grep -qF '| **all** | 0/1 | 1/1 |' "$tmp/lazy/report.md"
check "eval: a stand-in can't be the real CLI" sh -c '! python3 -I "$1" run --agent claude' _ "$here/evals/value/run.py"

# --- every task: the seed fails the hidden tests, the solution passes everything ----------------
for task in "$here"/evals/value/tasks/*/; do
  [ -f "$task/task.json" ] || continue
  name=$(basename "$task"); rm -rf "$tmp/t"; cp -R "$task/seed" "$tmp/t"
  check "task $name: visible tests pass on the seed" sh -c 'cd "$1" && python3 -m unittest -q' _ "$tmp/t"
  cp -R "$task/hidden/." "$tmp/t/"
  check "task $name: hidden tests fail on the seed" sh -c '! (cd "$1" && python3 -m unittest -q)' _ "$tmp/t"
  cp -R "$task/solution/." "$tmp/t/"
  check "task $name: the solution passes both" sh -c 'cd "$1" && python3 -m unittest -q' _ "$tmp/t"
done

[ "$fails" = 0 ] || { echo "$fails eval test(s) failed"; exit 1; }
echo "all eval tests passed"
