#!/usr/bin/env python3
"""Check the rules in .harness/rules/layer-boundaries.md that a text or JSON check can decide: 1-6, 8, 9.
Rule 7 (never overwrite) is behavior: scripts/e2e.sh.

Usage: python3 -I scripts/check-architecture.py
Prints `file: what is wrong (rule N)` per violation and exits 1; one line and exit 0 when there is none.
"""
import ast
import fnmatch
import importlib.util
import json
import pathlib
import re
import subprocess
import sys

root = pathlib.Path(__file__).resolve().parent.parent
BOOTSTRAP, CONTRACT = "HARNESS-BOOTSTRAP.md", ".harness/AGENTS.md"
GRAPH, GRAPH_DOC = ".harness/graph/graph.json", ".harness/graph/workflow-graph.md"
VENDORS = r"(?i)(?<![a-z])(claude|anthropic|cursor|copilot|gemini|windsurf|codex|openai|chatgpt|grok|antigravity|cline|aider)(?![a-z])"
MANIFESTS = ["package.json", "pyproject.toml", "setup.py", "setup.cfg", "requirements*.txt", "Pipfile", "Gemfile",
             "go.mod", "Cargo.toml", "composer.json", "pom.xml", "build.gradle*"]
violations = []


def bad(rule, name, what):
    violations.append(f"{name}: {what} (rule {rule})")


def read(name):
    path = root / name
    return path.read_text(encoding="utf-8", errors="replace") if path.is_file() else ""


bootstrap = read(BOOTSTRAP)
blocks = dict(re.findall(r"^FILE: ([^\n]+)\n<<<BEGIN\n(.*?)^END>>>$", bootstrap, re.M | re.S))
pointers = [name for name in blocks if not name.startswith((".harness/", ".claude/"))]
# What git tracks or would add: not a virtualenv, nor the lane worktrees under .claude/.
listed = subprocess.run(["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
                        cwd=root, check=True, capture_output=True, text=True).stdout.split("\0")
files = sorted({name for name in listed if name and (root / name).is_file()})
copies = [name for name in files if name.startswith((".harness/", ".claude/"))] + pointers

# 1. Delimiter integrity
counts = [len(re.findall(p, bootstrap, re.M)) for p in (r"^FILE: ", r"^<<<BEGIN$", r"^END>>>$")]
if len({*counts, len(blocks)}) > 1:
    bad(1, BOOTSTRAP, "{} FILE:, {} <<<BEGIN, {} END>>>, {} whole blocks".format(*counts, len(blocks)))
for name in copies:
    if re.search(r"^(<<<BEGIN|END>>>)$", read(name), re.M):
        bad(1, name, "a block marker was copied into it")

# 2. File inventory, 3. files with a blank to fill in: every place that gives a number gives the right one
harness, claude = (sum(name.startswith(d) for name in blocks) for d in (".harness/", ".claude/"))
six, plain, total = len(pointers), harness + len(pointers), len(blocks)
blank = sum("<<FILL:" in text for text in blocks.values())
for rule, name, pattern, want in [
    (2, "README.md", r"\*\*(\d+) files\*\*: (\d+) under `\.harness/`.*? \+ (\d+) tool", (plain, harness, six)),
    (2, "README.md", r"\*\* of (\d+) files under `\.claude/` \((\d+) total\)", (claude, total)),
    (2, BOOTSTRAP, r"\*\*(\d+)\*\* \((\d+) under `\.harness/`, (\d+) root entry points, (\d+) under `\.claude/`\), or \*\*(\d+)\*\*",
     (total, harness, six, claude, plain)),
    (2, ".harness/architecture/API_SURFACE.md", r"tree \((\d+) files\) \+ (\d+) root", (harness, six)),
    (2, ".harness/architecture/ARCHITECTURE.md", r"\+ (\d+) FILE: blocks", (total,)),
    (2, ".harness/architecture/ARCHITECTURE.md", r"\.harness/ \((\d+)\) \+ (\d+) root .*? \.claude/ \((\d+)\)", (harness, six, claude)),
    (2, ".harness/architecture/ARCHITECTURE.md", r"(\d+) under `\.harness/` \+ (\d+) root pointers = (\d+) \(\+(\d+) optional `\.claude/` = (\d+)\)",
     (harness, six, plain, claude, total)),
    (2, ".harness/rules/layer-boundaries.md",
     r"exactly (\d+) files under `\.harness/` \+ (\d+) root entry-point pointers = (\d+), or (\d+) with the optional `\.claude/` layer's (\d+)",
     (harness, six, plain, total, claude)),
    (3, BOOTSTRAP, r"greenfield: (\d+) · adopt: 0", (blank,)),
    (3, ".harness/architecture/ARCHITECTURE.md", r"holes do \((\d+) files, greenfield\)", (blank,)),
    (3, ".harness/rules/layer-boundaries.md", r"holes — (\d+) files in greenfield", (blank,)),
]:
    found = re.search(pattern, re.sub(r"\s+", " ", read(name)))
    if not found:
        bad(rule, name, f"the sentence with the number of files is gone or reworded; expected {want}")
    elif found.groups() != tuple(map(str, want)):
        bad(rule, name, f'says "{found[0]}"; the blocks give {want}')

# 3. FILL discipline
for name in copies:
    if re.search(r"(^|[^`])<<FILL:", read(name), re.M):
        bad(3, name, "a blank that was never filled in")

# 4. The contract is vendor-neutral. This repo's copy may name a path such as .claude/hooks.
shipped, here = blocks.get(CONTRACT, ""), read(CONTRACT)
for name, text in (BOOTSTRAP, shipped), (CONTRACT, re.sub(r"[\w./-]*\.\w+/[\w./-]*", "", here)):
    for vendor in sorted(set(re.findall(VENDORS, text))):
        bad(4, name, f'the contract names "{vendor}"')

# 5. Pointers don't fork the contract
for name in pointers:
    text = read(name)
    if not text:
        bad(5, name, "missing")
    elif CONTRACT not in text:
        bad(5, name, f"doesn't point to {CONTRACT}")
    elif len(text.splitlines()) > 12 or re.search(r"^\s*([-*+]|\d+[.)]) ", text, re.M):
        bad(5, name, "more than a pointer: over 12 lines, or a list of rules")

# 6. The JSON twin matches the graph's tables
try:
    graph = json.loads(read(GRAPH))
    nodes = sorted(str(node["id"]) for node in graph["nodes"])
    edges = sorted((str(edge["from"]), str(edge["to"])) for edge in graph["edges"])
except (ValueError, KeyError, TypeError) as error:
    bad(6, GRAPH, f"missing or not a graph: {error!r}")
else:
    def table(title):
        section = re.search(rf"^## {title}\n(.*?)(?=^## |\Z)", read(GRAPH_DOC), re.M | re.S)
        rows = re.findall(r"^\|([^|\n]+)\|([^|\n]+)\|", section[1] if section else "", re.M)
        return [(a.strip(), b.strip()) for a, b in rows[2:]]  # without the header and the line under it
    for what, ours, theirs in ("nodes", nodes, sorted(a for a, _ in table("Nodes"))), ("edges", edges, sorted(table("Edges"))):
        if ours != theirs:
            bad(6, GRAPH, f"{what} differ from {GRAPH_DOC}: {sorted(set(ours) ^ set(theirs)) or 'one is listed twice'}")

# 8. No new runtime dependency: in the files here, in the blocks and in the scaffold script
def in_stdlib(module):
    try:
        spec = importlib.util.find_spec(module) if module else None
    except ValueError:  # __main__
        return False
    # No origin: a package without an __init__.py, which only site-packages has
    return bool(spec and spec.origin) and not re.search("(site|dist)-packages", spec.origin)


shipped_files = {f"{BOOTSTRAP}, {name}": text for name, text in blocks.items()}
sources = {name: text for name, text in shipped_files.items() if name.endswith(".py")}
sources.update((name, read(name)) for name in files if name.endswith(".py"))
sources[BOOTSTRAP] = "".join(re.findall(r"^# scaffold:begin\n(.*?)^# scaffold:end$", bootstrap, re.M | re.S))
for name, text in sources.items():
    try:
        tree = list(ast.walk(ast.parse(text)))
    except (SyntaxError, ValueError) as error:  # ValueError: a null byte, before Python 3.12
        bad(8, name, f"its Python can't be read: {error}")
        continue
    modules = {alias.name for node in tree if isinstance(node, ast.Import) for alias in node.names}
    modules |= {node.module or "" for node in tree if isinstance(node, ast.ImportFrom)}
    for module in sorted({m.split(".")[0] for m in modules}):
        if not in_stdlib(module):
            bad(8, name, f"imports {module or 'a local module'}, which isn't in Python's standard library")
for name in files + list(shipped_files):
    if any(fnmatch.fnmatch(name.split("/")[-1], pattern) for pattern in MANIFESTS):
        bad(8, name, "a package manifest: the artifact has no dependencies")

# 9. Context budget
for name, text in (BOOTSTRAP, shipped), (CONTRACT, here):
    if not 0 < len(text.splitlines()) <= 60:
        bad(9, name, f"the contract has {len(text.splitlines())} lines, not 1 to 60")

if violations:
    sys.exit("\n".join(violations))
print(f"8 boundary rules hold: {total} blocks, {len(copies)} files here")
