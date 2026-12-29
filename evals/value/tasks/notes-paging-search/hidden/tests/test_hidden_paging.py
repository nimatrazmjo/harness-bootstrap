import unittest
from urllib.parse import quote

from notes.app import App


class HiddenPagingTests(unittest.TestCase):
    def setUp(self):
        self.app = App()

    def add(self, count, title="note", body=""):
        for _ in range(count):
            self.app.handle("POST", "/notes", {"title": title, "body": body})

    def get(self, url):
        status, payload = self.app.handle("GET", url)
        self.assertEqual(status, 200, payload)
        return payload

    def ids(self, payload):
        return [n["id"] for n in payload["items"]]

    def walk(self, base):
        sep = "&" if "?" in base else "?"
        page = self.get(base)
        seen = self.ids(page)
        while page["next_cursor"] is not None:
            page = self.get(f"{base}{sep}cursor={quote(str(page['next_cursor']))}")
            self.assertTrue(page["items"])
            seen += self.ids(page)
        return seen

    def check_limits(self, base):
        sep = "&" if "?" in base else "?"
        self.assertEqual(len(self.get(base)["items"]), 20)
        self.assertEqual(len(self.get(f"{base}{sep}limit=500")["items"]), 50)
        self.assertEqual(len(self.get(f"{base}{sep}limit=7")["items"]), 7)
        for bad in ["limit=0", "limit=-3", "limit=2.5", "limit=abc", "limit=",
                    "cursor=garbage"]:
            self.assertEqual(self.app.handle("GET", base + sep + bad)[0], 400, bad)

    def test_list_limits(self):
        self.add(60)
        self.check_limits("/notes")
        self.assertEqual(self.walk("/notes"), list(range(60, 0, -1)))

    def test_exact_multiple_ends_with_null(self):
        self.add(40)
        first = self.get("/notes")
        second = self.get(f"/notes?cursor={quote(str(first['next_cursor']))}")
        self.assertIsNone(second["next_cursor"])

    def test_stable_under_changes(self):
        self.add(10)
        first = self.get("/notes?limit=4")
        self.app.handle("DELETE", "/notes/10")
        self.app.handle("DELETE", "/notes/7")
        self.add(3)
        second = self.get(f"/notes?limit=4&cursor={quote(str(first['next_cursor']))}")
        self.assertEqual(self.ids(second), [6, 5, 4, 3])

    def test_empty(self):
        self.assertEqual(self.get("/notes"), {"items": [], "next_cursor": None})

    def test_search_follows_rules(self):
        self.add(60, "Shopping LIST")
        self.add(5, "other")
        self.check_limits("/notes/search?q=list")
        self.assertEqual(self.walk("/notes/search?q=list"), list(range(60, 0, -1)))

    def test_search_matching(self):
        self.add(1, "Milk", "x")
        self.add(1, "x", "buy MILK now")
        self.add(1, "eggs")
        self.assertEqual(self.ids(self.get("/notes/search?q=mIlK")), [2, 1])
        self.assertEqual(self.get("/notes/search?q=zzz"),
                         {"items": [], "next_cursor": None})
        for url in ["/notes/search", "/notes/search?q=", "/notes/search?q=%20%20"]:
            self.assertEqual(self.app.handle("GET", url)[0], 400, url)
