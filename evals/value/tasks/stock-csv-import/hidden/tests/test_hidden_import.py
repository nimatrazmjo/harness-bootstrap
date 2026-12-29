import os
import tempfile
import unittest
from decimal import Decimal

from inventory.catalogue import Catalogue
from inventory.importer import import_stock

HEAD = "sku,name,quantity,price\r\n"


class HiddenImportTests(unittest.TestCase):
    def run_import(self, text, encoding="utf-8-sig"):
        handle = tempfile.NamedTemporaryFile(
            "w", suffix=".csv", delete=False, encoding=encoding, newline="")
        with handle:
            handle.write(text)
        self.addCleanup(os.remove, handle.name)
        catalogue = Catalogue()
        return catalogue, import_stock(handle.name, catalogue)

    def test_bom_and_headers(self):
        catalogue, result = self.run_import(
            " SKU ,Name, Quantity ,PRICE\r\nA1,Bolt,2,0.50\r\n")
        self.assertEqual((result.imported, result.errors), (1, []))
        self.assertEqual(catalogue.get("A1").price, Decimal("0.50"))

    def test_without_bom(self):
        _, result = self.run_import(HEAD + "A1,Bolt,2,0.50\r\n", "utf-8")
        self.assertEqual(result.imported, 1)

    def test_quoted_fields_and_money(self):
        catalogue, result = self.run_import(
            HEAD + 'A1,"Bolt, M6 ""long""",2,"$1,250.00"\r\n')
        self.assertEqual(result.errors, [])
        self.assertEqual(catalogue.get("A1").name, 'Bolt, M6 "long"')
        self.assertEqual(catalogue.get("A1").price, Decimal("1250.00"))

    def test_blank_rows_ignored(self):
        _, result = self.run_import(
            HEAD + "A1,Bolt,2,0.50\r\n,,,\r\n , , , \r\n\r\n")
        self.assertEqual((result.imported, result.errors), (1, []))

    def test_line_numbers_with_multiline_names(self):
        catalogue, result = self.run_import(
            HEAD
            + 'A1,"Bolt\r\nlong",2,0.50\r\n'   # lines 2-3
            + '\r\n'                            # line 4
            + 'A2,"Nut\r\nsmall",x,0.10\r\n'    # lines 5-6
            + 'A3,Washer,1,-2\r\n'              # line 7
            + 'A4,Screw,1,1\r\n')
        self.assertEqual([e.line for e in result.errors], [5, 7])
        self.assertEqual(result.imported, 2)
        self.assertIn("long", catalogue.get("A1").name)

    def test_short_row_is_an_error_not_a_crash(self):
        _, result = self.run_import(HEAD + "A1,Bolt\r\nA2,Nut,1,1\r\n")
        self.assertEqual([e.line for e in result.errors], [2])
        self.assertEqual(result.imported, 1)

    def test_bad_and_negative_prices_rejected(self):
        _, result = self.run_import(
            HEAD + "A1,a,1,abc\r\nA2,b,1,1.2.3\r\nA3,c,1,-$5\r\n")
        self.assertEqual([e.line for e in result.errors], [2, 3, 4])
        self.assertEqual(result.imported, 0)

    def test_missing_column_still_fails(self):
        with self.assertRaises(ValueError):
            self.run_import("sku,name,quantity\r\nA1,Bolt,1\r\n")
