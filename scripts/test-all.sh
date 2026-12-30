#!/usr/bin/env bash
# The full suite: pointers first, then the three test scripts at once. Each one's output is printed whole,
# in a fixed order, so a failure isn't mixed with another's lines. Usage: bash scripts/test-all.sh
cd "$(dirname "$0")/.." || exit 1
python3 -I scripts/check-refs.py . || exit 1
out=$(mktemp -d) || exit 1
trap 'rm -rf "$out"' EXIT
bash scripts/test-architecture.sh > "$out/1" 2>&1 & a=$!
bash scripts/test-hooks.sh .claude/hooks .harness/githooks > "$out/2" 2>&1 & b=$!
bash scripts/test-eval.sh > "$out/3" 2>&1 & c=$!
failed=()
wait "$a" || failed+=("$out/1")
wait "$b" || failed+=("$out/2")
wait "$c" || failed+=("$out/3")
cat "$out/1" "$out/2" "$out/3"
[ ${#failed[@]} -eq 0 ] && exit 0
cat "${failed[@]}"  # again, last: verify.sh shows the end of a red run
exit 1
