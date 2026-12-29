# builder

A tiny build planner. The config is JSON:
`{"targets": {"app": {"deps": ["lib"], "run": "make app"}}}`.
In `deps`, each name means "must be built before this one".

Run the tests: `python3 -m unittest -q`
