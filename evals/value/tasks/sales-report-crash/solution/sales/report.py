from collections import defaultdict
from decimal import Decimal


def totals_by_store(rows) -> dict:
    totals = defaultdict(Decimal)
    for row in rows:
        if row.status == "void":
            continue
        if row.status == "refund":
            totals[row.store] -= abs(row.amount)
        else:
            totals[row.store] += row.amount
    return dict(totals)


def format_report(totals: dict) -> str:
    lines = [f"{store:<10}{total:>12.2f}" for store, total in sorted(totals.items())]
    grand = sum(totals.values(), Decimal(0))
    lines.append(f"{'TOTAL':<10}{grand:>12.2f}")
    return "\n".join(lines)
