import sys

from .reader import read_rows
from .report import format_report, totals_by_store


def main(argv=None) -> int:
    argv = sys.argv[1:] if argv is None else argv
    if len(argv) != 1:
        print("usage: python3 -m sales FILE", file=sys.stderr)
        return 2
    print(format_report(totals_by_store(read_rows(argv[0]))))
    return 0


if __name__ == "__main__":
    sys.exit(main())
