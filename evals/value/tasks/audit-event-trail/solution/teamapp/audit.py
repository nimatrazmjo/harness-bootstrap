"""Append-only audit log.

Conventions: names are <thing>.<past_tense>; actor is a user id; emails are
only written through mask_email; failed or no-op calls record nothing.
"""
from dataclasses import dataclass
from datetime import datetime, timezone


def mask_email(email: str) -> str:
    local, _, domain = email.partition("@")
    return f"{local[:1]}***@{domain}"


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
