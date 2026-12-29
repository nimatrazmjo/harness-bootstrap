from urllib.parse import parse_qs, urlsplit


class BadRequest(Exception):
    pass


class NotFound(Exception):
    pass


def split(url: str):
    """Return (path, {name: value}); the last value wins for repeated names."""
    parts = urlsplit(url)
    query = parse_qs(parts.query, keep_blank_values=True)
    return parts.path.rstrip("/") or "/", {k: v[-1] for k, v in query.items()}
