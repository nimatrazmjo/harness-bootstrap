import unittest

from sessioncache.cache import SessionCache
from sessioncache.clock import ManualClock
from sessioncache.sessions import SessionStore


class CacheTests(unittest.TestCase):
    def test_set_and_get(self):
        cache = SessionCache(2, clock=ManualClock())
        cache.set("a", 1)
        self.assertEqual(cache.get("a"), 1)

    def test_expires(self):
        clock = ManualClock()
        cache = SessionCache(2, default_ttl=10, clock=clock)
        cache.set("a", 1)
        clock.advance(11)
        self.assertIsNone(cache.get("a"))

    def test_capacity(self):
        cache = SessionCache(2, clock=ManualClock())
        for key in "abc":
            cache.set(key, key)
        self.assertEqual(cache.keys(), ["b", "c"])

    def test_login_logout(self):
        store = SessionStore(SessionCache(5, clock=ManualClock()))
        token = store.login("u1")
        self.assertEqual(store.user_for(token), "u1")
        self.assertTrue(store.logout(token))
        self.assertIsNone(store.user_for(token))
