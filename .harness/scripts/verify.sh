#!/bin/sh
# Run the project's checks and print only what a reader needs: one line per green check, the last
# lines of a red one. Full output of red checks: .git/harness/verify.log
#   sh .harness/scripts/verify.sh                   every check below
#   sh .harness/scripts/verify.sh Lint Typecheck    only these rows
# Commands come from SESSION-CHECKLIST.md → Commands, and this is the table's only reader: the git
# hooks, the agent hooks and the loops all call it. A command cell that starts with `n/a` or a
# <placeholder> skips the row, out loud and whatever follows. Otherwise the first backticked text runs
# (POSIX sh; a row that needs bash says `bash …`). A row that is missing or has no command is red, so
# that a reformatted table can't switch a gate off.
# Exit: 0 nothing red, 1 something is.
root=$(git rev-parse --show-toplevel) || exit 1
cd "$root" || exit 1
[ $# -gt 0 ] || set -- Lint Typecheck "Test (full suite)" "Check boundaries" E2E

command_for() {  # the row's command, or its n/a or <placeholder>; nothing when it has neither
  awk -F'|' -v row="$1" '
    { cell = $2; gsub(/^[ \t]+|[ \t]+$/, "", cell) }
    cell == row {
      cmd = $3; sub(/^[ \t]+/, "", cmd)
      if (cmd !~ /^(<|[Nn]\/[Aa])/) {
        cmd = match($0, /`[^`]*`/) ? substr($0, RSTART + 1, RLENGTH - 2) : ""
        gsub(/\\\|/, "|", cmd)  # a table cell has to escape a pipe
      }
      print cmd
      exit
    }' .harness/SESSION-CHECKLIST.md
}

log=$(git rev-parse --git-dir)/harness/verify.log
mkdir -p "${log%/*}"
rm -f "$log"
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
red=0
for row in "$@"; do
  cmd=$(command_for "$row")
  case "$cmd" in
    '<'* | [Nn]/[Aa]*) echo "skip  $row (not set in .harness/SESSION-CHECKLIST.md)"; continue ;;
    '')
      red=1
      echo "FAIL  $row: no command in .harness/SESSION-CHECKLIST.md. Put one in backticks, or n/a to skip."
      continue ;;
  esac
  # To a file, not $(…): that would wait for any server the check leaves running.
  rm -f "$tmp/out"
  if sh -c "$cmd" >"$tmp/out" 2>&1 </dev/null; then
    echo "ok    $row"
  else
    red=1
    printf 'FAIL  %s: %s\n' "$row" "$cmd"
    tail -n 40 "$tmp/out" | LC_ALL=C cut -c1-300
    { printf '== %s: %s\n' "$row" "$cmd"; cat "$tmp/out"; } >> "$log"
  fi
done
[ ! -f "$log" ] || echo "Full output: $log"
exit "$red"
