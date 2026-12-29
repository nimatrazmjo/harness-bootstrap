import contextlib
import io
import json
import os
import tempfile
import unittest

from builder.__main__ import main
from builder.config import parse
from builder.errors import CycleError, UnknownTarget
from builder.planner import plan


def config(**deps):
    return parse({"targets": {k: {"deps": v, "run": "do " + k}
                              for k, v in deps.items()}})


class HiddenPlannerTests(unittest.TestCase):
    def test_subset(self):
        c = config(app=["lib"], lib=["core"], core=[], docs=[])
        self.assertEqual(plan(c, ["lib"]), ["core", "lib"])

    def test_alphabetical_as_they_become_ready(self):
        c = config(z=[], b=[], a=["b"], c=[])
        self.assertEqual(plan(c), ["b", "a", "c", "z"])
        self.assertEqual(plan(c, ["z", "a"]), ["b", "a", "z"])

    def test_duplicates(self):
        c = config(app=["lib", "lib"], lib=[])
        self.assertEqual(plan(c, ["app", "lib", "app"]), ["lib", "app"])

    def test_unknown_requested(self):
        with self.assertRaises(UnknownTarget) as ctx:
            plan(config(a=[]), ["ghost"])
        self.assertEqual(ctx.exception.name, "ghost")

    def test_unrelated_problems_ignored(self):
        c = config(a=[], b=["ghost"], x=["y"], y=["x"])
        self.assertEqual(plan(c, ["a"]), ["a"])

    def check_cycle(self, c, targets, members):
        with self.assertRaises(CycleError) as ctx:
            plan(c, targets)
        cycle = list(ctx.exception.cycle)
        self.assertEqual(cycle[0], cycle[-1])
        self.assertEqual(sorted(cycle[:-1]), sorted(members))
        for here, dep in zip(cycle, cycle[1:]):
            self.assertTrue(dep in c[here].deps or here in c[dep].deps)

    def test_cycle_excludes_downstream(self):
        c = config(a=["b"], b=["c"], c=["d"], d=["b"], top=["a"])
        self.check_cycle(c, ["top"], ["b", "c", "d"])

    def test_self_cycle(self):
        self.check_cycle(config(a=["a"]), ["a"], ["a"])

    def test_cli(self):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "b.json")
            with open(path, "w") as handle:
                json.dump({"targets": {"app": {"deps": ["lib"], "run": "A"},
                                       "lib": {"run": "L"},
                                       "doc": {"run": "D"}}}, handle)
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                self.assertEqual(main([path, "app"]), 0)
            self.assertEqual(out.getvalue().split("\n")[:-1], ["lib: L", "app: A"])
            err = io.StringIO()
            with contextlib.redirect_stderr(err):
                self.assertEqual(main([path, "ghost"]), 1)
            self.assertIn("ghost", err.getvalue())
