---
name: scaffold-smoke
description: An empty repo gets the harness contract and its root entry pointers. (.claude/ is a protected path in the eval sandbox, so the optional layer is proven by scripts/test-hooks.sh + the e2e extraction instead.)
runs: 1
max_turns: 150
timeout_seconds: 2400
allowed_tools: [Skill, Read, Write, Bash]
---
Set up the portable closed-loop build harness in this empty repository. It's a new project, so
leave the product and architecture placeholders for me to fill later.
