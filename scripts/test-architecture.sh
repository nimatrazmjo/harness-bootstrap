#!/usr/bin/env bash
# Tests for scripts/check-architecture.py: a copy of this repo, one rule broken at a time.
# Usage: bash scripts/test-architecture.sh   (one line per check; exit 1 if any failed)
set -u
cd "$(dirname "$0")/.." || exit 1
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX GIT_OBJECT_DIRECTORY  # e.g. run from a git hook
tmp=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/clean" && tar -cf - -T <(git ls-files --cached --others --exclude-standard) | tar -xf - -C "$tmp/clean"
git init -q "$tmp/clean"
fails=0
b=HARNESS-BOOTSTRAP.md c=.harness/AGENTS.md

result() {  # result <name> <0 if it is right>
  if [ "$2" = 0 ]; then echo "ok   $1"
  else echo "FAIL $1"; sed 's/^/     /' "$tmp/out"; fails=$((fails + 1)); fi
}
fresh() { cd "$tmp" && rm -rf repo && cp -R clean repo && cd repo || exit 1; }
run() { python3 -I scripts/check-architecture.py > "$tmp/out" 2>&1; }
swap() {  # swap <file> <text> <new text>: the first one; it has to be there
  python3 -I - "$@" <<'PY' || { echo "FAIL the test itself: no '$2' in $1"; fails=$((fails + 1)); }
import sys
path, old, new = sys.argv[1:]
text = open(path, encoding="utf-8", newline="").read()
open(path, "w", encoding="utf-8", newline="").write(text.replace(old, new.replace("\\n", "\n"), 1))
sys.exit(old not in text)
PY
}
broken() {  # broken <rule> <file named> <name>: for the change just made; then a fresh copy
  run; [ $? = 1 ] && grep -q "^$2: .*(rule $1)$" "$tmp/out" && ! grep -q Traceback "$tmp/out"; result "rule $1: $3" $?
  fresh
}
fine() { run; result "$1" $?; fresh; }  # fine <name>: the change just made breaks nothing

fresh
run; result "this repo keeps the rules" $?
grep -c '' "$tmp/out" | grep -qx 1; result "and it takes one line to say so" $?
(cd .harness/rules && python3 -I ../../scripts/check-architecture.py) > "$tmp/out" 2>&1; result "from a subfolder" $?

swap $b "
END>>>" "";                                         broken 1 $b "a block without its end"
swap $c "## Every session" "END>>>\n## Every session"; broken 1 $c "a marker left in a copy"
swap $c "The one contract" "A \`<<<BEGIN\` in prose. The one contract"; fine "rule 1: a marker quoted in prose is no leak"

swap $b "FILE: .harness/ROADMAP.md
<<<BEGIN" "FILE: .harness/NEW.md\n<<<BEGIN\nx\nEND>>>\n\nFILE: .harness/ROADMAP.md\n<<<BEGIN"
run; grep -c '(rule 2)$' "$tmp/out" | grep -qx '[5-9]'; result "rule 2: a new file, and every place that gives the old number" $?; fresh
swap README.md "(67 total)" "(68 total)";           broken 2 README.md "a wrong total"
swap .harness/rules/layer-boundaries.md "= 44" "= 43"; broken 2 .harness/rules/layer-boundaries.md "a wrong sum"
swap README.md "**58 files**" "Many files";          broken 2 README.md "the number is gone"

swap .harness/ROADMAP.md "# " "# <<FILL: name>> ";  broken 3 .harness/ROADMAP.md "a blank left here"
python3 -I - <<'PY'
import re
s = open("HARNESS-BOOTSTRAP.md", encoding="utf-8").read()
s = re.sub(r"(?ms)^FILE: \.harness/ROADMAP\.md\n.*?^END>>>$", lambda m: m[0].replace("<<FILL:", "<<TODO:"), s)
open("HARNESS-BOOTSTRAP.md", "w", encoding="utf-8").write(s)
PY
broken 3 $b "one blank file fewer"

swap .harness/rules/layer-boundaries.md "holes — 15 files" "holes — 14 files"; broken 3 .harness/rules/layer-boundaries.md "a wrong number of blanks"
for vendor in Claude Antigravity ChatGPT Grok Cline Aider; do
  swap $b "# AGENTS.md — Operating Contract" "# AGENTS.md — Operating Contract for $vendor"; broken 4 $b "$vendor in the shipped contract"
done
swap $c "## Every session" "Use Cursor.\n## Every session"; broken 4 $c "a vendor in this repo's contract"
swap $b "1. **Start**: read" "1. **Start**: \$CLAUDE_PROJECT_DIR, read"; broken 4 $b "a vendor in a variable name"
swap $c "The one contract" "The precursor in \`.claude/hooks/\`. The one contract"; fine "rule 4: a path or a longer word is no vendor"

swap GEMINI.md ".harness/AGENTS.md" "docs/x.md"; swap GEMINI.md ".harness/AGENTS.md" "docs/x.md"; broken 5 GEMINI.md "a pointer to somewhere else"
swap CLAUDE.md "@.harness" "- Always run the tests.\n\n@.harness"; broken 5 CLAUDE.md "a rule in a pointer"
printf '%s\n' 1 2 3 4 5 6 7 8 9 >> AGENTS.md;        broken 5 AGENTS.md "a pointer that grew"
rm .github/copilot-instructions.md;                 broken 5 .github/copilot-instructions.md "a pointer that is gone"

swap $b "## Small changes" "## Small changes\nSee \`LANES.md\`."; broken 6 $b "a default file that sends you to an optional one"
swap $b "2. **One feature at a time.**" "2. **One feature at a time.** Claim it in \`LANES.md\`."; broken 6 $b "the contract, outside its one row"
swap $b "## Changing the harness" "## Changing the harness\nSee \`timer-loop.md\`."; broken 6 $b "the README, outside Optional parts"
swap $b "## Small changes" "## Small changes\nRun /harness-lane."; broken 6 $b "a default file that names an optional skill"
swap $b 'EXTRAS = {".harness/LANES.md", ' 'EXTRAS = {';   broken 2 $b "an optional file that became a default one"
swap $b 'EXTRAS = {".harness/LANES.md"' 'EXTRAS = {".harness/LANE.md"'; broken 2 $b "an optional file that doesn't exist"

swap scripts/check-refs.py "import re" "import re\nimport yaml"; broken 8 scripts/check-refs.py "a package"
swap scripts/check-refs.py "import re" "import re, yaml"; broken 8 scripts/check-refs.py "a package after a comma"
swap scripts/check-refs.py "    return path.read_text" "    from yaml import load\n    return path.read_text"; broken 8 scripts/check-refs.py "a package inside a function"
swap scripts/check-refs.py "import re" "import re ("; broken 8 scripts/check-refs.py "a script that isn't Python"
printf '\377\376' > scripts/x.py;                    broken 8 scripts/x.py "a script that isn't text"
swap scripts/check-refs.py "import re" "from . import x"; broken 8 scripts/check-refs.py "a relative import"
swap $b "
import sys" "\nimport sys, requests";               broken 8 $b "a package after a comma in the scaffold script"
swap $b "
import sys" "\nimport requests\nimport sys";        broken 8 $b "a package in the scaffold script"
swap $b "FILE: .claude/hooks/stop.sh
<<<BEGIN" "FILE: .claude/hooks/stop.py\n<<<BEGIN\nimport requests"
broken 8 "$b, .claude/hooks/stop.py" "a package in a shipped script"
mkdir scripts/sub && echo 'import yaml' > scripts/sub/a.py; broken 8 scripts/sub/a.py "a package in a subfolder"
echo 'import __main__' > scripts/a.py;               broken 8 scripts/a.py "a module that isn't one"
mkdir -p site-packages/google/cloud && echo 'import google.cloud' > scripts/a.py
python3 -I -c 'import runpy, sys; sys.path.append("site-packages"); runpy.run_path("scripts/check-architecture.py", run_name="__main__")' > "$tmp/out" 2>&1
grep -q '^scripts/a.py: imports google' "$tmp/out"; result "rule 8: an installed package without an __init__.py" $?; fresh
for manifest in package.json scripts/requirements-dev.txt setup.py docs/pyproject.toml; do
  mkdir -p docs && : > "$manifest";                 broken 8 "$manifest" "a manifest, $manifest"
done
swap $b "FILE: .claude/hooks/stop.sh" "FILE: .claude/package.json"; broken 8 "$b, .claude/package.json" "a manifest that ships"
echo venv/ > .gitignore; mkdir venv && echo 'import yaml' > venv/a.py; fine "rule 8: a file git ignores doesn't count"
mkdir -p evals/value/tasks/t && echo 'import shop' > evals/value/tasks/t/a.py; fine "rule 8: an eval task's own modules don't count"
mkdir -p evals/value && echo 'import yaml' > evals/value/run.py; broken 8 evals/value/run.py "a package in the eval runner"

for i in 1 2 3 4 5 6 7 8 9; do echo "$i"; done >> $c; broken 9 $c "a contract over 60 lines"
swap $b "# AGENTS.md — Operating Contract" "1\n2\n3\n4\n5\n# AGENTS.md — Operating Contract"; broken 9 $b "a shipped contract over 60 lines"

rm GEMINI.md; swap README.md "(67 total)" "(1 total)"; run
grep -q '(rule 2)$' "$tmp/out" && grep -q '(rule 5)$' "$tmp/out"; result "two broken rules: both named" $?; fresh
python3 -I - <<'PY'
import pathlib
for p in ["HARNESS-BOOTSTRAP.md", "README.md", ".harness/AGENTS.md", ".harness/graph/workflow-graph.md", "CLAUDE.md"]:
    f = pathlib.Path(p); f.write_bytes(f.read_bytes().replace(b"\n", b"\r\n"))
PY
fine "Windows line endings"

[ "$fails" = 0 ] || { printf '\n%s architecture test(s) failed\n' "$fails"; exit 1; }
printf '\nall architecture tests passed\n'
