"""Shared rules for every list endpoint.

Response {"items", "next_cursor"}; limit defaults to 20 and is capped at 50;
bad limit or cursor is a 400; next_cursor is null on the last page.
"""
import base64
import binascii
import re

from .http import BadRequest

DEFAULT, MAXIMUM = 20, 50


def _limit(query):
    if "limit" not in query:
        return DEFAULT
    text = query["limit"]
    if not re.fullmatch(r"[0-9]+", text) or int(text) < 1:
        raise BadRequest("limit must be a positive whole number")
    return min(int(text), MAXIMUM)


def _cursor(query):
    if "cursor" not in query:
        return None
    try:
        text = base64.urlsafe_b64decode(query["cursor"].encode()).decode()
    except (binascii.Error, ValueError):
        raise BadRequest("bad cursor") from None
    match = re.fullmatch(r"before:([0-9]+)", text)
    if not match:
        raise BadRequest("bad cursor")
    return int(match.group(1))


def page(notes, query):
    """notes must be newest first."""
    limit, before = _limit(query), _cursor(query)
    if before is not None:
        notes = [n for n in notes if n.id < before]
    items = notes[:limit]
    token = None
    if len(notes) > limit:
        token = base64.urlsafe_b64encode(f"before:{items[-1].id}".encode()).decode()
    return {"items": [n.to_dict() for n in items], "next_cursor": token}
