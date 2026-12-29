from .http import BadRequest, NotFound


def list_notes(store, query, body):
    return 200, [note.to_dict() for note in store.newest_first()]


def create_note(store, query, body):
    if not isinstance(body, dict) or not str(body.get("title", "")).strip():
        raise BadRequest("title is required")
    note = store.add(body["title"].strip(), str(body.get("body", "")))
    return 201, note.to_dict()


def get_note(store, query, body, note_id):
    note = store.get(note_id)
    if note is None:
        raise NotFound("no such note")
    return 200, note.to_dict()


def delete_note(store, query, body, note_id):
    if not store.delete(note_id):
        raise NotFound("no such note")
    return 204, None
