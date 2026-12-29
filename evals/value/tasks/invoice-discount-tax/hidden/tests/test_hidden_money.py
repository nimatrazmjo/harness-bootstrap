import unittest
from decimal import Decimal

from invoicing.models import Invoice
from invoicing.rates import UnknownCategory
from invoicing.render import render
from invoicing.totals import (grand_total_cents, line_total_cents,
                              subtotal_cents, tax_cents)


def invoice(*lines):
    result = Invoice("Ada", "7")
    for args in lines:
        result.add_line("item", *args[:3], **(args[3] if len(args) > 3 else {}))
    return result


class HiddenMoneyTests(unittest.TestCase):
    def test_discount_rounds_half_up(self):
        # 250 less 1% = 247.5; 350 less 1% = 346.5
        for unit, expected in [(250, 248), (350, 347)]:
            inv = invoice((1, unit, "general", {"discount_percent": "1"}))
            self.assertEqual(line_total_cents(inv.lines[0]), expected)

    def test_discount_rounded_per_line(self):
        one = (1, 250, "general", {"discount_percent": Decimal("1")})
        self.assertEqual(subtotal_cents(invoice(one, one, one)), 744)

    def test_discount_bounds(self):
        for bad in ["-1", "100.01", "NaN", "abc"]:
            with self.assertRaises(ValueError, msg=bad):
                invoice((1, 100, "general", {"discount_percent": bad}))
        free = invoice((2, 100, "general", {"discount_percent": "100"}))
        self.assertEqual(subtotal_cents(free), 0)

    def test_tax_half_up_per_line(self):
        # 5% of 50 = 2.5; 5% of 10 = 0.5
        self.assertEqual(tax_cents(invoice((1, 50, "food"))), 3)
        self.assertEqual(tax_cents(invoice(*[(1, 10, "food")] * 3)), 3)

    def test_tax_on_discounted_line(self):
        inv = invoice((1, 1000, "services", {"discount_percent": "50"}),
                      (1, 1000, "books"))
        self.assertEqual(tax_cents(inv), 63)       # 62.5
        self.assertEqual(grand_total_cents(inv), 1563)

    def test_unknown_category(self):
        with self.assertRaises(UnknownCategory):
            tax_cents(invoice((1, 100, "weapons")))

    def test_returns_int_and_renders(self):
        inv = invoice((1, 100000, "general"))
        self.assertIs(type(grand_total_cents(inv)), int)
        text = render(inv)
        self.assertIn("200.00", text)
        self.assertIn("1,200.00", text)
