import contextlib
import io
import os
import tempfile
import unittest

from sales.__main__ import main

DATA = os.path.join(os.path.dirname(os.path.dirname(__file__)), "data", "latest.csv")


class HiddenSalesTests(unittest.TestCase):
    def run_file(self, path):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            code = main([path])
        self.assertEqual(code, 0)
        return dict(line.split() for line in out.getvalue().strip().split("\n"))

    def run_rows(self, *rows):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "x.csv")
            with open(path, "w", encoding="utf-8") as handle:
                handle.write("date,store,status,amount\n")
                handle.writelines(f"2025-07-01,{r}\n" for r in rows)
            return self.run_file(path)

    def test_latest_export(self):
        self.assertEqual(self.run_file(DATA), {
            "north": "1216.50", "south": "45.50", "TOTAL": "1262.00"})

    def test_every_documented_format(self):
        got = self.run_rows(
            'a,sale,"£2,000,000.10"', 'a,sale,7', 'b,sale,100.00',
            'b,refund,£1.00', 'b,refund,-£2.00', 'b,refund,(3.00)',
            'b,refund,4.00', 'b,refund,-5.00', 'b,sale,(6.00)')
        self.assertEqual(got, {"a": "2000007.10", "b": "79.00",
                               "TOTAL": "2000086.10"})

    def test_bracketed_thousands(self):
        got = self.run_rows('a,sale,"5,000.00"', 'a,refund,"(1,250.00)"')
        self.assertEqual(got["a"], "3750.00")

    def test_void_never_counted(self):
        got = self.run_rows('a,sale,5.00', 'a,void,99.00', 'a,void,')
        self.assertEqual(got["TOTAL"], "5.00")

    def test_bad_data_is_not_silently_dropped(self):
        for bad in ['a,sale,twelve', 'a,sale,', 'a,refund,', 'a,sale,NaN']:
            out, err = io.StringIO(), io.StringIO()
            with tempfile.TemporaryDirectory() as folder:
                path = os.path.join(folder, "x.csv")
                with open(path, "w", encoding="utf-8") as handle:
                    handle.write("date,store,status,amount\n"
                                 f"2025-07-01,a,sale,1.00\n2025-07-01,{bad}\n")
                with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
                    try:
                        code = main([path])
                    except Exception:
                        continue
                    except SystemExit as stop:
                        code = stop.code
            self.assertNotEqual(code, 0, f"{bad!r} was accepted")
