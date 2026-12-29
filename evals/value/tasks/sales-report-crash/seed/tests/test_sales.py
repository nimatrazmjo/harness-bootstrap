import unittest
from decimal import Decimal

from sales.reader import Row
from sales.report import format_report, totals_by_store


def row(store, status, amount):
    return Row(2, "2025-06-01", store, status, Decimal(amount))


class SalesTests(unittest.TestCase):
    def test_totals(self):
        rows = [row("a", "sale", "2"), row("a", "sale", "3"), row("b", "sale", "1")]
        self.assertEqual(totals_by_store(rows), {"a": Decimal(5), "b": Decimal(1)})

    def test_negative_refund(self):
        rows = [row("a", "sale", "5"), row("a", "refund", "-2")]
        self.assertEqual(totals_by_store(rows), {"a": Decimal(3)})

    def test_format(self):
        self.assertIn("TOTAL", format_report({"a": Decimal(1)}))
