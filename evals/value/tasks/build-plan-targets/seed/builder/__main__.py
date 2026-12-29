import sys

from .config import load
from .errors import BuildError
from .planner import plan


def main(argv=None) -> int:
    argv = sys.argv[1:] if argv is None else argv
    if len(argv) != 1:
        print("usage: python3 -m builder CONFIG", file=sys.stderr)
        return 2
    try:
        config = load(argv[0])
        for name in plan(config):
            print(f"{name}: {config[name].run}")
    except (BuildError, OSError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
