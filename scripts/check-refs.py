#!/usr/bin/env python3
"""Check that the harness docs' pointers resolve. The contract sends agents to other files for most
rules, so a pointer to a moved file or a renamed section is a rule nobody reads.

Usage: python3 -I scripts/check-refs.py <dir with a .harness/>

- `name.md` must exist: relative to .harness/, the root or the file that mentions it, or as the end of
  any harness file's path. Names with a placeholder (<…>, *, XX) are ignored.
- `name.md` → Section needs that heading in the file.
- AGENTS.md rule N must be one of its numbered rules.
Lists `file: pointer` and exits 1 when something doesn't resolve.
"""
import pathlib
import re
import subprocess
import sys

HISTORY = {"CHANGELOG.md", "DECISIONS.md", "BLOCKERS.md"}  # logs keep the names of their time
NOT_FILES = {"ENVIRONMENTS.md", "CONVENTIONS.md", ".harness/CLAUDE.md"}  # a proposal, Aider's file, an old name

root = pathlib.Path(sys.argv[1]).resolve()
# What git tracks or would add: not the lane worktrees under .claude/, which are other checkouts.
listed = subprocess.run(["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard", "--", ":(glob)*.md",
                         ".harness", ".claude", ".cursor", ".windsurf", ".github"],
                        cwd=root, check=True, capture_output=True, text=True).stdout
files = [root / name for name in listed.split("\0") if name and (root / name).is_file()]


def read(path):
    return path.read_text(encoding="utf-8")


def resolve(ref, source):
    for base in (root / ".harness", root, source.parent):
        if (base / ref).is_file():
            return base / ref
    return next((p for p in files if p.as_posix().endswith("/" + ref)), None)


def has_heading(path, section):
    """The text after an arrow runs on into prose, so match a whole heading or its first two words."""
    start = " ".join(section.split()[:2])
    for h in re.findall(r"^#+ (.+)$", read(path), re.M):
        h = re.sub(r"\s*(\(| — |:).*", "", h).strip().lower()
        if h and (section.startswith(h) or h.startswith(start)):
            return True
    return False


rules = set(re.findall(r"^(\d+)\. \*\*", read(root / ".harness/AGENTS.md"), re.M))
broken, checked = set(), 0
for source in files:
    if source.name in HISTORY or not (source.suffix in (".md", ".mdc", ".sh") or source.parent.name == "githooks"):
        continue
    text = read(source).split("\nFILE: ")[0]  # the bootstrap's blocks are checked where they land
    text = re.sub(r"\s*\n[\s>#]*", " ", text)  # pointers wrap across lines
    where = source.relative_to(root)
    for m in re.finditer(r"`?([\w./-]+\.mdc?)\b`?(?: → \"?([A-Z][\w &-]*))?", text):
        ref, section = m[1], (m[2] or "").strip()
        if "XX" in ref or ref in NOT_FILES or text[max(0, m.start() - 1)] in "<>*-:":
            continue
        checked += 1
        target = resolve(ref, source)
        if target is None:
            broken.add(f"{where}: {ref}")
        elif section and target.name not in HISTORY and not has_heading(target, section.lower()):
            broken.add(f"{where}: {ref} → {section}")
    for m in re.finditer(r"AGENTS\.md`? (?:→ )?rules? (\d+)(?: \+ (\d+))?", text):
        checked += 1
        broken |= {f"{where}: AGENTS.md rule {n}" for n in m.groups() if n and n not in rules}
print(f"{checked} pointers checked, {len(broken)} broken")
sys.exit("\n".join(sorted(broken)) or 0)
