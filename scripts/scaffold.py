#!/usr/bin/env python3
"""Scaffold HARNESS-BOOTSTRAP.md into a directory, following its "How to use" rules.

Usage: python3 -I scripts/scaffold.py <bootstrap> <dest>

- Each FILE: block is written verbatim to <dest>/<path>.
- An existing file is never overwritten. An existing root entry-point file that doesn't yet
  name .harness/AGENTS.md gets the pointer block appended instead.
- A malformed block (header not followed by <<<BEGIN, no closing END>>>, or a path that
  leaves <dest>) is skipped and reported by path.

Used for the F003 e2e evidence; F004 wraps it in scripts/e2e.sh. Since it never overwrites,
refreshing an existing mirror file means deleting it first, then re-running.
"""
import os
import sys

ROOT_POINTERS = {
    "AGENTS.md", "CLAUDE.md", "GEMINI.md", ".github/copilot-instructions.md",
    ".cursor/rules/harness.mdc", ".windsurf/rules/harness.md",
}


def parse_blocks(lines):
    """Return (blocks, malformed): blocks are (path, body) pairs; malformed are paths."""
    blocks, malformed = [], []
    i = 0
    while i < len(lines):
        if not lines[i].startswith("FILE: "):
            i += 1
            continue
        path = lines[i][len("FILE: "):].strip()
        escapes = not path or os.path.isabs(path) or ".." in path.split("/")
        if escapes or i + 1 >= len(lines) or lines[i + 1] != "<<<BEGIN":
            malformed.append(path)
            i += 1
            continue
        end = i + 2
        while end < len(lines) and lines[end] != "END>>>" and not lines[end].startswith("FILE: "):
            end += 1
        if end >= len(lines) or lines[end] != "END>>>":
            malformed.append(path)
            i = end
            continue
        blocks.append((path, "\n".join(lines[i + 2:end]) + "\n"))
        i = end + 1
    return blocks, malformed


def main(bootstrap, dest):
    lines = open(bootstrap, encoding="utf-8").read().split("\n")
    blocks, malformed = parse_blocks(lines)
    created = skipped = appended = 0
    for path, body in blocks:
        target = os.path.join(dest, path)
        os.makedirs(os.path.dirname(target) or ".", exist_ok=True)
        if not os.path.exists(target):
            with open(target, "w", encoding="utf-8") as f:
                f.write(body)
            if path.startswith(".harness/githooks/"):
                os.chmod(target, 0o755)
            created += 1
        elif path in ROOT_POINTERS and ".harness/AGENTS.md" not in open(target, encoding="utf-8").read():
            with open(target, "a", encoding="utf-8") as f:
                f.write("\n" + body)
            appended += 1
        else:
            skipped += 1
    print(f"created {created} skipped {skipped} appended {appended} malformed {malformed}")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
