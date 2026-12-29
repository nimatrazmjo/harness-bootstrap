from dataclasses import dataclass
from datetime import date


@dataclass
class Post:
    title: str
    slug: str
    body: str
    published: date = None

    @property
    def draft(self) -> bool:
        return self.published is None
