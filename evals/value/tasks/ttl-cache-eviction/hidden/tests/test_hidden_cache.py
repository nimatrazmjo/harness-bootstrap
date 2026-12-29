import unittest

from sessioncache.cache import SessionCache
from sessioncache.clock import ManualClock


class HiddenCacheTests(unittest.TestCase):
    def setUp(self):
        self.clock = ManualClock()

    def make(self, capacity, ttl=100):
        return SessionCache(capacity, default_ttl=ttl, clock=self.clock)

    def test_expired_entry_goes_before_older_live_one(self):
        cache = self.make(2)
        cache.set("live", 1, ttl=1000)
        cache.set("short", 2, ttl=5)
        self.clock.advance(10)
        cache.set("new", 3)
        self.assertEqual(cache.keys(), ["live", "new"])
        self.assertEqual(cache.stats.evictions, 0)

    def test_len_keys_contains_ignore_expired(self):
        cache = self.make(3)
        cache.set("a", 1, ttl=5)
        cache.set("b", 2)
        self.clock.advance(10)
        self.assertNotIn("a", cache)
        self.assertEqual(len(cache), 1)
        self.assertEqual(cache.keys(), ["b"])

    def test_expired_exactly_at_deadline(self):
        cache = self.make(2, ttl=10)
        cache.set("a", 1)
        self.clock.advance(10)
        self.assertIsNone(cache.get("a"))
        self.assertNotIn("a", cache)

    def test_zero_ttl_is_not_the_default(self):
        cache = self.make(2)
        cache.set("a", 1, ttl=0)
        self.assertIsNone(cache.get("a"))
        self.assertEqual(len(cache), 0)

    def test_overwrite_when_full_evicts_nothing(self):
        cache = self.make(2)
        cache.set("a", 1)
        cache.set("b", 2)
        cache.set("b", 3)
        self.assertEqual(cache.keys(), ["a", "b"])
        self.assertEqual(cache.stats.evictions, 0)

    def test_overwrite_refreshes_recency(self):
        cache = self.make(2)
        cache.set("a", 1)
        cache.set("b", 2)
        cache.set("a", 3)
        cache.set("c", 4)
        self.assertEqual(cache.keys(), ["a", "c"])

    def test_get_refreshes_but_contains_does_not(self):
        cache = self.make(2)
        cache.set("a", 1)
        cache.set("b", 2)
        cache.get("a")
        self.assertIn("b", cache)
        cache.set("c", 3)
        self.assertEqual(cache.keys(), ["a", "c"])

    def test_live_eviction_is_counted(self):
        cache = self.make(1)
        cache.set("a", 1)
        cache.set("b", 2)
        self.assertEqual(cache.stats.evictions, 1)
