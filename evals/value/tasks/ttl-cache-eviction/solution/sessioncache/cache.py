from collections import OrderedDict

from .clock import MonotonicClock
from .entry import Entry
from .stats import Stats


class SessionCache:
    """A least-recently-used cache with expiry.

    * ``capacity`` is the largest number of live entries held at once.
    * An entry set at time t with a lifetime of n seconds is live while
      now < t + n, and expired from t + n on.
    * ``set`` takes an optional ``ttl``; without one, ``default_ttl`` applies.
    * ``get`` and ``set`` mark an entry as recently used. ``in``, ``len`` and
      ``keys`` only look, and do not.
    * ``keys`` lists live keys, least recently used first.
    * ``stats.evictions`` counts live entries pushed out to make room.
      Expired entries being cleared away are not evictions.
    """

    def __init__(self, capacity: int, default_ttl: float = 1800, clock=None):
        if capacity < 1:
            raise ValueError("capacity must be at least 1")
        self.capacity = capacity
        self.default_ttl = default_ttl
        self.clock = clock or MonotonicClock()
        self.stats = Stats()
        self._entries: "OrderedDict[str, Entry]" = OrderedDict()

    def _purge(self) -> None:
        now = self.clock.now()
        for key in [k for k, e in self._entries.items() if e.expired(now)]:
            del self._entries[key]

    def set(self, key: str, value: object, ttl: float = None) -> None:
        lifetime = self.default_ttl if ttl is None else ttl
        self._purge()
        self._entries.pop(key, None)
        if lifetime <= 0:
            return
        if len(self._entries) >= self.capacity:
            self._entries.popitem(last=False)
            self.stats.evictions += 1
        self._entries[key] = Entry(value, self.clock.now() + lifetime)

    def get(self, key: str, default: object = None) -> object:
        self._purge()
        entry = self._entries.get(key)
        if entry is None:
            self.stats.misses += 1
            return default
        self._entries.move_to_end(key)
        self.stats.hits += 1
        return entry.value

    def delete(self, key: str) -> bool:
        self._purge()
        return self._entries.pop(key, None) is not None

    def __contains__(self, key: str) -> bool:
        self._purge()
        return key in self._entries

    def __len__(self) -> int:
        self._purge()
        return len(self._entries)

    def keys(self) -> list:
        self._purge()
        return list(self._entries)
