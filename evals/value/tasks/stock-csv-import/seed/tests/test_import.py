import os
import tempfile
import unittest
from decimal import Decimal

from inventory.catalogue import Catalogue
from inventory.importer import import_stock


def write(text):
    handle = tempfile.NamedTemporaryFile(
        "w", suffix=".csv", delete=False, encoding="utf-8", newline="")
    with handle:
        handle.write(text)
    return handle.name


class ImportTests(unittest.TestCase):
    def run_import(self, text):
        path = write(text)
        self.addCleanup(os.remove, path)
        catalogue = Catalogue()
        return catalogue, import_stock(path, catalogue)

    def test_plain_file(self):
        catalogue, result = self.run_import(
            "sku,name,quantity,price\nA1,Bolt,10,0.25\nA2,Nut,0,0.10\n")
        self.assertEqual(result.imported, 2)
        self.assertEqual(catalogue.stock_value(), Decimal("2.50"))
        self.assertEqual(catalogue.out_of_stock(), ["A2"])

    def test_bad_row_reported(self):
        _, result = self.run_import(
            "sku,name,quantity,price\nA1,Bolt,-1,0.25\nA2,Nut,1,0.10\n")
        self.assertEqual(result.imported, 1)
        self.assertEqual([e.line for e in result.errors], [2])

    def test_missing_column(self):
        with self.assertRaises(ValueError):
            self.run_import("sku,name,quantity\nA1,Bolt,1\n")
