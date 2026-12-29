import unittest

from builder.config import parse
from builder.errors import CycleError, UnknownTarget
from builder.planner import plan


def config(**deps):
    return parse({"targets": {k: {"deps": v} for k, v in deps.items()}})


class PlannerTests(unittest.TestCase):
    def test_order(self):
        self.assertEqual(plan(config(app=["lib"], lib=[])), ["lib", "app"])

    def test_unknown(self):
        with self.assertRaises(UnknownTarget):
            plan(config(app=["nope"]))

    def test_cycle(self):
        with self.assertRaises(CycleError):
            plan(config(a=["b"], b=["a"]))
