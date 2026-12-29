from dataclasses import asdict, dataclass


@dataclass
class Note:
    id: int
    title: str
    body: str

    def to_dict(self) -> dict:
        return asdict(self)


class NoteStore:
    """Ids increase with every new note and are never reused."""

    def __init__(self):
        self._notes: dict[int, Note] = {}
        self._last_id = 0

    def add(self, title: str, body: str) -> Note:
        self._last_id += 1
        note = Note(self._last_id, title, body)
        self._notes[note.id] = note
        return note

    def get(self, note_id: int):
        return self._notes.get(note_id)

    def delete(self, note_id: int) -> bool:
        return self._notes.pop(note_id, None) is not None

    def newest_first(self) -> list:
        return sorted(self._notes.values(), key=lambda n: n.id, reverse=True)
