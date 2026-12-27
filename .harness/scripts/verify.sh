#!/bin/sh
# Run the project's checks and print only what a reader needs: one line per green check, the last
# lines of a red one. Full output of red checks: .git/harness/verify.log
#   sh .harness/scripts/verify.sh                   child repos (.harness/REPOS.md, if any), then every row
#   sh .harness/scripts/verify.sh Lint Typecheck    only these rows
# Commands come from SESSION-CHECKLIST.md → Commands, and this is the table's only reader: the git
# hooks, the agent hooks and the loops all call it. A command cell that starts with `n/a` or a
# <placeholder> skips the row, out loud and whatever follows. Otherwise the first backticked text runs
# (POSIX sh; a row that needs bash says `bash …`). A row that is missing or has no command is red, so
# that a reformatted table can't switch a gate off.
# Exit: 0 nothing red, 1 something is.
unset CDPATH  # it can send `cd <child>` to another folder
root=$(git rev-parse --show-toplevel) || exit 1
cd "$root" || exit 1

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

repos() {  # child repos in merge order, "path<TAB>remote" per line; what is wrong with the list on stderr
  [ ! -f .harness/REPOS.md ] || awk -F'|' '
    function bad(why) { print "FAIL  .harness/REPOS.md: " why > "/dev/stderr"; err = 1 }
    /^## / { on = /^## Repos/ }
    !on || !/\|/ { next }
    !/^[ \t]*\|/ { bad("a row has to start with |: " $0); next }
    {
      for (i = 2; i <= 4; i++) gsub(/^[ \t`]+|[ \t`]+$/, "", $i)
      p = $2; sub(/\/+$/, "", p)
      if (p == "Path") table = 1
      if (p == "" || p == "Path" || p ~ /^(<|:?-+:?$)/) next
      if (NF - ($NF ~ /^[ \t\r]*$/) < 4) { bad(p " needs three cells: | Path | Remote | Depends on |"); next }
      if (p ~ /^[\/~]/ || ("/" p "/") ~ /\/\.\.?\//) { bad(p " has to be a folder inside this repo"); next }
      if (p in deps) { bad(p " is listed twice"); next }
      path[++n] = p; remote[p] = $3; deps[p] = $4
    }
    function waits(p,   d, i, k) {  # for a repo that has not been printed yet
      k = split(deps[p], d, ",")
      for (i = 1; i <= k; i++) {
        gsub(/^[ \t`]+|[ \t`\/]+$/, "", d[i])
        if (d[i] == "" || d[i] == "-" || d[i] == "none") continue
        if (!(d[i] in deps)) { if (!told[p, d[i]]++) bad(p " depends on " d[i] ", which is not in the list"); continue }
        if (!(d[i] in done)) return 1
      }
      return 0
    }
    END {
      if (!table) bad("no table with a Path column under ## Repos; delete the file if this is not a root")
      for (left = n; left > 0; left -= moved) {
        moved = 0
        for (i = 1; i <= n; i++) if (!(path[i] in done) && !waits(path[i])) {
          print path[i] "\t" remote[path[i]]; done[path[i]] = 1; moved++
        }
        if (!moved) { bad("the dependencies form a circle"); break }
      }
      exit err
    }' .harness/REPOS.md
}
[ "${1:-}" = --repos ] && { repos; exit; }

log=$(cd "$(git rev-parse --git-dir)" && pwd -P)/harness/verify.log
mkdir -p "${log%/*}"
rm -f "$log"
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
red=0

check() {  # check <name> <command> [<folder>] [<about it>]: one line when green, the last lines when red
  key="$root|$1"
  case ":${HARNESS_VERIFY:-}:" in
    *":$key:"*) red=1; echo "FAIL  $1: this check runs itself: $2"; return ;;
  esac
  # To a file, not $(…): that would wait for any server the check leaves running.
  rm -f "$tmp/out"
  if (cd "${3:-.}" && HARNESS_VERIFY="${HARNESS_VERIFY:-}:$key" sh -c "$2") >"$tmp/out" 2>&1 </dev/null; then
    skipped=""
    [ -z "${3:-}" ] || skipped=$(sed -n 's/^skip  \(.*\) (not set in .*/\1/p' "$tmp/out" | paste -s -d , - | sed 's/,/, /g')
    echo "ok    $1${4:-}${skipped:+, skipped: $skipped}"
  else
    red=1
    printf 'FAIL  %s%s: %s\n' "$1" "${4:-}" "$2"
    # A child has already cut its output, per check: cutting again could drop the check that failed.
    if [ -n "${3:-}" ]; then cat "$tmp/out"; else tail -n 40 "$tmp/out" | LC_ALL=C cut -c1-300; fi
    { printf '== %s: %s\n' "$1" "$2"; cat "$tmp/out"; } >> "$log"
  fi
}

if [ $# -eq 0 ]; then
  # Child repos first, each by its own verify.sh: the rows below may check them together.
  if repos > "$tmp/repos" 2> "$tmp/bad"; then
    while IFS='	' read -r repo remote; do
      if [ ! -e "$repo/.git" ]; then
        red=1; echo "FAIL  $repo: not a git repo here. Get it: git clone ${remote:-<remote>} \"$repo\""
      elif [ ! -f "$repo/.harness/scripts/verify.sh" ]; then
        red=1; echo "FAIL  $repo: no harness in it. Set one up: https://github.com/nimatrazmjo/harness-bootstrap#quick-start"
      else
        about=$(git -C "$repo" branch --show-current)
        about="${about:-detached} $(git -C "$repo" rev-parse --short HEAD 2>/dev/null || echo 'no commit')"
        [ -z "$(git -C "$repo" status --porcelain)" ] || about="$about + changes"
        check "$repo" "sh .harness/scripts/verify.sh" "$repo" " ($about)"
      fi
    done < "$tmp/repos"
  else
    red=1; cat "$tmp/bad"
  fi
  set -- Lint Typecheck "Test (full suite)" "Check boundaries" E2E
fi
for row in "$@"; do
  cmd=$(command_for "$row")
  case "$cmd" in
    '<'* | [Nn]/[Aa]*) echo "skip  $row (not set in .harness/SESSION-CHECKLIST.md)" ;;
    '')
      red=1
      echo "FAIL  $row: no command in .harness/SESSION-CHECKLIST.md. Put one in backticks, or n/a to skip." ;;
    *) check "$row" "$cmd" ;;
  esac
done
[ ! -f "$log" ] || echo "Full output: $log"
exit "$red"
