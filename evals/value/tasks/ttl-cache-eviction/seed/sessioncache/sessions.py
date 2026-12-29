"""Login sessions on top of the cache."""
import secrets

from .cache import SessionCache


class SessionStore:
    def __init__(self, cache: SessionCache):
        self.cache = cache

    def login(self, user_id: str, remember: bool = False) -> str:
        token = secrets.token_hex(16)
        ttl = 30 * 24 * 3600 if remember else None
        self.cache.set(token, {"user": user_id}, ttl=ttl)
        return token

    def user_for(self, token: str):
        session = self.cache.get(token)
        return session["user"] if session else None

    def logout(self, token: str) -> bool:
        return self.cache.delete(token)
