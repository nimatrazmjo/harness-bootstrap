import re

from . import handlers
from .http import BadRequest, NotFound, split
from .store import NoteStore

ROUTES = [
    ("GET", r"/notes", handlers.list_notes),
    ("GET", r"/notes/search", handlers.search_notes),
    ("POST", r"/notes", handlers.create_note),
    ("GET", r"/notes/(\d+)", handlers.get_note),
    ("DELETE", r"/notes/(\d+)", handlers.delete_note),
]


class App:
    def __init__(self, store: NoteStore = None):
        self.store = store or NoteStore()

    def handle(self, method: str, url: str, body=None):
        path, query = split(url)
        for verb, pattern, handler in ROUTES:
            match = re.fullmatch(pattern, path)
            if match and verb == method:
                try:
                    args = [int(group) for group in match.groups()]
                    return handler(self.store, query, body, *args)
                except BadRequest as error:
                    return 400, {"error": str(error)}
                except NotFound as error:
                    return 404, {"error": str(error)}
        return 404, {"error": "not found"}
