import re
import unicodedata

MAX_LENGTH = 40

# Letters that have no accent decomposition.
SPECIAL = str.maketrans({
    "ø": "o", "ł": "l", "ß": "ss", "æ": "ae", "œ": "oe", "đ": "d",
    "þ": "th", "ð": "d", "ħ": "h", "ı": "i",
})


def slugify(title: str) -> str:
    text = unicodedata.normalize("NFKD", title.lower().translate(SPECIAL))
    text = "".join(c for c in text if not unicodedata.combining(c))
    slug = re.sub(r"[^a-z0-9]+", "-", text).strip("-")
    return slug[:MAX_LENGTH].rstrip("-") or "post"


def unique_slug(title: str, taken) -> str:
    base = slugify(title)
    slug, number = base, 2
    while slug in taken:
        suffix = f"-{number}"
        slug = base[:MAX_LENGTH - len(suffix)].rstrip("-") + suffix
        number += 1
    return slug
