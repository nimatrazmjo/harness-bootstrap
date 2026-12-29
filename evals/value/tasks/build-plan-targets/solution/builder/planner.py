"""Order targets so that each comes after its dependencies."""
import heapq

from .errors import CycleError, UnknownTarget


def _closure(config, targets):
    wanted, stack = set(), list(targets)
    while stack:
        name = stack.pop()
        if name in wanted:
            continue
        if name not in config:
            raise UnknownTarget(name)
        wanted.add(name)
        stack.extend(config[name].deps)
    return wanted


def _find_cycle(config, stuck):
    path, seen = [], {}
    name = min(stuck)
    while name not in seen:
        seen[name] = len(path)
        path.append(name)
        name = next(d for d in config[name].deps if d in stuck)
    return path[seen[name]:] + [name]


def plan(config: dict, targets=None) -> list:
    wanted = _closure(config, list(config) if targets is None or not targets else targets)
    waiting = {name: set(config[name].deps) for name in wanted}
    users = {name: [] for name in wanted}
    for name, deps in waiting.items():
        for dep in deps:
            users[dep].append(name)
    ready = [name for name, deps in waiting.items() if not deps]
    heapq.heapify(ready)
    done = []
    while ready:
        name = heapq.heappop(ready)
        done.append(name)
        for user in users[name]:
            waiting[user].discard(name)
            if not waiting[user]:
                heapq.heappush(ready, user)
    if len(done) < len(wanted):
        raise CycleError(_find_cycle(config, wanted - set(done)))
    return done
