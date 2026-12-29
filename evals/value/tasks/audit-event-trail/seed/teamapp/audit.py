"""Append-only audit log."""
from dataclasses import dataclass
from datetime import datetime, timezone


@dataclass(frozen=True)
class Event:
    name: str
    actor: int
    data: dict
    at: datetime


class AuditLog:
    def __init__(self):
        self._events: list = []

    def record(self, name: str, actor: int, data: dict) -> Event:
        event = Event(name, actor, dict(data), datetime.now(timezone.utc))
        self._events.append(event)
        return event

    def events(self) -> list:
        return list(self._events)
