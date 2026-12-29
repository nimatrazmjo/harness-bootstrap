from datetime import date

from .models import Post
from .slug import unique_slug


class Library:
    def __init__(self):
        self._posts: dict[str, Post] = {}

    def add(self, title: str, body: str = "") -> Post:
        if not title.strip():
            raise ValueError("title is required")
        slug = unique_slug(title, self._posts)
        post = Post(title.strip(), slug, body)
        self._posts[slug] = post
        return post

    def find(self, slug: str):
        return self._posts.get(slug)

    def publish(self, slug: str, on: date) -> None:
        self._posts[slug].published = on

    def published(self) -> list:
        posts = [p for p in self._posts.values() if not p.draft]
        return sorted(posts, key=lambda p: p.published, reverse=True)
