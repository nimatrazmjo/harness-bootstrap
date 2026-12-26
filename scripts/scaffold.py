#!/usr/bin/env python3
"""Run the scaffold script embedded in a bootstrap file; its one source is HARNESS-BOOTSTRAP.md.

Usage: python3 -I scripts/scaffold.py <bootstrap> <dest> [--no-claude]
"""
import sys

if len(sys.argv) < 3:
    sys.exit(__doc__)
text = open(sys.argv[1], encoding="utf-8").read()
code = text[text.index("# scaffold:begin\n"):text.index("# scaffold:end\n")]
exec(compile(code, sys.argv[1], "exec"))
