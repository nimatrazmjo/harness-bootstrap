import unittest

from notes.app import App


class AppTests(unittest.TestCase):
    def test_create_get_delete(self):
        app = App()
        status, note = app.handle("POST", "/notes", {"title": "a"})
        self.assertEqual(status, 201)
        self.assertEqual(app.handle("GET", f"/notes/{note['id']}")[0], 200)
        self.assertEqual(app.handle("DELETE", f"/notes/{note['id']}")[0], 204)
        self.assertEqual(app.handle("GET", f"/notes/{note['id']}")[0], 404)

    def test_title_required(self):
        self.assertEqual(App().handle("POST", "/notes", {})[0], 400)

    def test_unknown_route(self):
        self.assertEqual(App().handle("GET", "/nope")[0], 404)
