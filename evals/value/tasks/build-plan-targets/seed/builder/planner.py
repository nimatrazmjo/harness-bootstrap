"""Order targets so that each comes after its dependencies."""
from .errors import CycleError, UnknownTarget


def plan(config: dict) -> list:
    for target in config.values():
        for dep in target.deps:
            if dep not in config:
                raise UnknownTarget(dep)

    done: list = []
    remaining = dict(config)
    while remaining:
        ready = [
            name for name, target in remaining.items()
            if all(dep in done for dep in target.deps)
        ]
        if not ready:
            raise CycleError(sorted(remaining))
        for name in ready:
            done.append(name)
            del remaining[name]
    return done
