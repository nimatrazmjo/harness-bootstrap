import unittest

from invoicing.models import Invoice
from invoicing.render import render
from invoicing.totals import subtotal_cents


class InvoiceTests(unittest.TestCase):
    def test_subtotal(self):
        invoice = Invoice("Ada", "7")
        invoice.add_line("Pen", 3, 150)
        invoice.add_line("Pad", 1, 299)
        self.assertEqual(subtotal_cents(invoice), 749)

    def test_render(self):
        invoice = Invoice("Ada", "7")
        invoice.add_line("Desk", 1, 123456)
        self.assertIn("Subtotal: 1,234.56", render(invoice))

    def test_bad_quantity(self):
        with self.assertRaises(ValueError):
            Invoice("Ada", "7").add_line("Pen", 0, 1)
