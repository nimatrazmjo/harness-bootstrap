#!/bin/sh
# Run the project's checks and print only what a reader needs: one line per green check, the last
# lines of a red one. Full output of red checks: .git/harness/verify.log
#   sh .harness/scripts/verify.sh                   child repos (.harness/REPOS.md, if any), then every row
#   sh .harness/scripts/verify.sh Lint Typecheck    only these rows
#   sh .harness/scripts/verify.sh --complete [<commit>]   is the record of each newly COMPLETE feature whole?
#   sh .harness/scripts/verify.sh --status                each ROADMAP feature with its status
#   sh .harness/scripts/verify.sh --gates                 how to turn the git gates on, if they are off
# Commands come from SESSION-CHECKLIST.md → Commands, and this is the table's only reader: the git
# hooks, the agent hooks and the loops all call it. A command cell that starts with `n/a` or a
# <placeholder> skips the row, out loud and whatever follows. Otherwise the first backticked text runs
# (POSIX sh; a row that needs bash says `bash …`). A row that is missing or has no command is red, so
# that a reformatted table can't switch a gate off. A "Run in parallel" row with `yes` runs the rows at once.
# Exit: 0 nothing red, 1 something is. What can't be read is red, never "nothing there". Files are read as
# bytes (LC_ALL=C): awk stops at a character that isn't valid UTF-8.
# shellcheck disable=SC2030,SC2031  # a row run in parallel has its own $tmp, on purpose
unset CDPATH  # it can send `cd <child>` to another folder
root=$(git rev-parse --show-toplevel) || exit 1
cd "$root" || exit 1

command_for() {  # the row's command, or its n/a or <placeholder>; nothing when it has neither
  LC_ALL=C awk -F'|' -v row="$1" '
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
  [ ! -f .harness/REPOS.md ] || LC_ALL=C awk -F'|' '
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

# ROADMAP items, one "<FID> <STATUS>" line each. An item is its "- [ ]" line plus the indented lines below
# it, without comments. Its sub-tasks never set its status; one that names another feature is an item too.
# The status is the status word in backticks; only an item without one is searched for bare words.
# "<FID> UNCLEAR …": COMPLETE next to another status, or a ticked feature without one. Not for a script to guess.
items() {
  LC_ALL=C awk 'function fid(s) { return match(s, /F[0-9][0-9][0-9]+/) ? substr(s, RSTART, RLENGTH) : "" }
       function out(s, main,   a, b, id, st, all, ticked, word) {
         while (a = index(s, "<!--")) { b = index(substr(s, a), "-->"); s = substr(s, 1, a - 1) (b ? substr(s, a + b + 2) : "") }
         if ((id = fid(s)) == "") return
         ticked = main && s ~ /^[^]]*[xX]\][^A-Za-z0-9]*F[0-9]/
         gsub(/INCOMPLETE|`deps:[^`]*`/, "", s)
         word = "NOT STARTED|IN PROGRESS|BLOCKED|IN REVIEW|COMPLETE|DEPRECATED"
         if (s ~ "`(" word ")`") {
           while (match(s, "`(" word ")`")) {
             st = substr(s, RSTART + 1, RLENGTH - 2); all = all st
             s = substr(s, 1, RSTART - 1) "|" substr(s, RSTART + RLENGTH) }
           # COMPLETE as a field of its own, not a word in the title
           gsub(/[*_~]/, "", s); sub(id, "|", s)
           if (s ~ /(—|–| - |·|:|\||\()[[:space:]]*COMPLETE[[:space:]]*($|[^[:space:]A-Za-z0-9])/) all = all "COMPLETE"
         } else while (match(s, word)) {
           st = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH); all = all st }
         print id, (gsub(/COMPLETE/, "", all) && all != "" || ticked && st == "" ? "UNCLEAR " : "") st }
       function end_sub() { if (sub_item != "") out(sub_item, 0); sub_item = ""; sub_at = 0 }
       function end() { end_sub(); if (it != "") out(it, 1); it = "" }
       /^[[:space:]]*$/ { next }
       { match($0, /[^[:space:]]/); at = RSTART }
       /^[[:space:]]*[-*+] \[[ xX]\]/ {
         id = fid($0)
         if (owner != "" && at > depth) { end_sub(); sub_at = at; if (id != "" && id != owner) sub_item = $0; next }
         end(); it = $0; owner = id; depth = at; next }
       at > 1 && it != "" {
         if (sub_at && at > sub_at) { if (sub_item != "") sub_item = sub_item " " $0; next }
         end_sub(); it = it " " $0; next }
       { end(); owner = "" }
       END { end() }'
}
[ "${1:-}" = --status ] && { items < .harness/ROADMAP.md; exit; }

# Features that became COMPLETE: in the index since HEAD, or in the working tree since <commit>. Prints
# the ones that need every check green; what is missing goes to stderr, exit 1. The proof is a line in
# CHANGELOG.md, added since then: "Proof: F001 PASS", or "Proof: F001 ADOPTED" for code from before the
# harness, which can still have red rows (debt in BLOCKERS.md). An older line never counts, so a feature
# that was reopened needs another one.
newly_complete() {
  since=${1:-HEAD}; lacks=0
  # at <commit, or nothing for the index> <file>: empty when it isn't there, and an error when git can't
  # read it. Those two must not look the same: an old proof would count as new.
  at() {
    for wait in 1 1 0; do  # git repacking in the background can be the reason
      if [ -z "$1" ]; then there=$(git ls-files -- ".harness/$2")
      else
        git rev-parse -q --verify "$1" > /dev/null || return 0
        there=$(git ls-tree "$1" -- ".harness/$2" 2>/dev/null)
      fi && { [ -n "$there" ] || return 0; git show "$1:.harness/$2" 2>/dev/null && return 0; }
      sleep "$wait"
    done
    echo "- git can't read .harness/$2 at '${1:-the index}', so nothing can become COMPLETE now. Try again; if it stays, run git fsck." >&2
    return 1
  }
  here() { [ ! -e ".harness/$1" ] || cat ".harness/$1"; }
  if [ $# -gt 0 ]; then roadmap=$(here ROADMAP.md) && changelog=$(here CHANGELOG.md) || return 1
  else roadmap=$(at "" ROADMAP.md) && changelog=$(at "" CHANGELOG.md) || return 1; fi
  old_roadmap=$(at "$since" ROADMAP.md) && old_changelog=$(at "$since" CHANGELOG.md) || return 1
  merged=$(at MERGE_HEAD ROADMAP.md) || return 1  # what a merge brings in was finished on the other side
  lack() { lacks=1; echo "- $fid $1" >&2; }
  proofs() { printf '%s\n' "$2" | LC_ALL=C grep -cE "^[[:space:]]*(- )?Proof: $fid $1[[:space:]]*$"; }
  added() { [ "$(proofs "$1" "$changelog")" -gt "$(proofs "$1" "$old_changelog")" ]; }
  if ! was=$(printf '%s\n' "$old_roadmap" | items && printf '%s\n' "$merged" | items) || ! is=$(printf '%s\n' "$roadmap" | items); then
    echo "- awk can't read .harness/ROADMAP.md, so nothing can become COMPLETE now." >&2; return 1
  fi
  while read -r fid status; do
    case "$status" in COMPLETE | UNCLEAR*) ;; *) continue ;; esac
    ! printf '%s\n' "$was" | grep -qxF "$fid $status" || continue
    [ "$status" = COMPLETE ] ||
      { lack "needs one status in ROADMAP.md: it has none, or COMPLETE and another. Write it once, in backticks, and put notes in a <!-- comment -->."; continue; }
    added ADOPTED && continue
    added PASS ||
      lack "is marked COMPLETE in ROADMAP.md, but the same change adds no line 'Proof: $fid PASS' to .harness/CHANGELOG.md. Add it once a Checker gave its last PASS, never before. Code from before the harness: 'Proof: $fid ADOPTED'."
    case $(command_for "Test (full suite)") in
      '' | '<'* | [Nn]/[Aa]*)
        lack "is marked COMPLETE in ROADMAP.md but no test proves it: the Test (full suite) row in .harness/SESSION-CHECKLIST.md has no command." ;;
    esac
    echo "$fid"
  done <<EOT
$is
EOT
  return "$lacks"
}
[ "${1:-}" = --complete ] && { shift; newly_complete "$@"; exit; }

gates_off() {  # how to turn the git gates on in this clone; nothing when both hooks that git runs lead to ours
  [ -d .harness/githooks ] || return 0
  hooks=$(git rev-parse --git-path hooks)
  if [ -z "$(git config core.hooksPath)" ] && [ -z "$(find "$hooks" -maxdepth 1 ! -type d ! -name '*.sample' 2>/dev/null)" ]; then
    echo "git config core.hooksPath .harness/githooks"; return 0
  fi
  for hook in pre-commit pre-push; do
    file=$hooks/$hook
    [ ! -f "$file" ] || [ -x "$file" ] || { echo "chmod +x $file"; return 0; }
    [ "$file" -ef ".harness/githooks/$hook" ] && continue
    # Ours is named in the hook itself, or in the config of the tool that installed it: by name, or as a
    # mention that can be both.
    set -- "$file" "$file.d"
    case "$hooks" in *.husky*) set -- "$@" ".husky/$hook" ;; esac
    ! grep -qs lefthook "$file" || set -- "$@" lefthook.* .lefthook.* .config/lefthook.*
    ! grep -qs 'pre-commit\.com' "$file" || set -- "$@" .pre-commit-config.yaml
    if [ ! -f "$file" ] || ! grep -rqsE "^[^#]*harness/githooks(/$hook|/?[^/p]|/?\$)" "$@"; then
      echo "call .harness/githooks/pre-commit and pre-push from your own hooks, and install those here ($hook doesn't call ours)"
      return 0
    fi
  done
}
[ "${1:-}" = --gates ] && { gates_off; exit; }

log=$(cd "$(git rev-parse --git-dir)" && pwd -P)/harness/verify.log
tmp=$(mktemp -d 2>/dev/null) || { echo "FAIL  verify.sh needs a writable temp folder: set TMPDIR to one"; exit 1; }
trap 'rm -rf "$tmp"' EXIT
red=0
ran=0
notes=""

check() {  # check <name> <command> [<folder>] [<about it>]: one line when green, the last lines when red
  ran=1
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
    [ -z "${3:-}" ] || sed -n 's/^note  //p' "$tmp/out" | while read -r note; do echo "note  $1: $note"; done
  else
    red=1
    printf 'FAIL  %s%s: %s\n' "$1" "${4:-}" "$2"
    # A child has already cut its output, per check: cutting again could drop the check that failed.
    if [ -n "${3:-}" ]; then cat "$tmp/out"; else tail -n 40 "$tmp/out" | LC_ALL=C cut -c1-300; fi
    { printf '== %s: %s\n' "$1" "$2"; cat "$tmp/out"; } >> "$tmp/log"
  fi
}

if [ $# -eq 0 ]; then
  # Child repos first, each by its own verify.sh: the rows below may check them together.
  { repos > "$tmp/repos"; } 2>&1 || red=1  # what is wrong with the list; the repos it does name still run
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
  notes=1
  set -- Lint Typecheck "Test (full suite)" "Check boundaries" E2E
fi
one() {  # one <row>: its line, red=1 when it fails
  cmd=$(command_for "$1")
  case "$cmd" in
    '<'* | [Nn]/[Aa]*) echo "skip  $1 (not set in .harness/SESSION-CHECKLIST.md)" ;;
    '')
      red=1
      echo "FAIL  $1: no command in .harness/SESSION-CHECKLIST.md. Put one in backticks, or n/a to skip." ;;
    *) check "$1" "$cmd" ;;
  esac
}
# The cell has to start with `yes`: a note that only mentions it must not switch this on
# shellcheck disable=SC2016  # the backticks are the text to find
if grep -q '^|[[:space:]]*Run in parallel[[:space:]]*|[[:space:]]*`yes`' .harness/SESSION-CHECKLIST.md 2>/dev/null; then
  # All rows at once, each with its own temp folder, printed in order. Ctrl-C doesn't stop the checks.
  n=0; pids=""
  for row in "$@"; do
    n=$((n + 1)); mkdir "$tmp/$n"
    (tmp=$tmp/$n; one "$row"; exit "$red") > "$tmp/$n/report" &
    pids="$pids $!"
  done
  n=0
  for pid in $pids; do
    n=$((n + 1)); wait "$pid" || red=1
    cat "$tmp/$n/report"
    ! grep -q '^ok ' "$tmp/$n/report" || ran=1
    [ ! -f "$tmp/$n/log" ] || cat "$tmp/$n/log" >> "$tmp/log"
  done
else
  for row in "$@"; do one "$row"; done
fi
if [ -n "$notes" ]; then
  [ "$ran$red" != 00 ] || echo "note  nothing checks your code yet: fill in .harness/SESSION-CHECKLIST.md → Commands"
  how=$([ -n "${CI:-}" ] || gates_off)
  [ -z "$how" ] || echo "note  git gates are off here, so red commits get through: $how"
fi
# .git can be read-only, in a sandbox for example. Then there is no log, and never an old one.
rm -f "$log" 2>/dev/null
if [ -f "$tmp/log" ] && mkdir -p "${log%/*}" && cat "$tmp/log" > "$log"; then echo "Full output: $log"; fi 2>/dev/null
exit "$red"
