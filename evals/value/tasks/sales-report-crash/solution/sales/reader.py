import csv
from dataclasses import dataclass
from decimal import Decimal


@dataclass
class Row:
    line: int
    date: str
    store: str
    status: str
    amount: Decimal


STATUSES = ("sale", "refund", "void")


def parse_amount(text: str) -> Decimal:
    cleaned = text.strip()
    negative = cleaned.startswith("(") and cleaned.endswith(")")
    if negative:
        cleaned = cleaned[1:-1]
    value = Decimal(cleaned.replace("£", "").replace(",", ""))
    if not value.is_finite():
        raise ValueError(f"bad amount: {text!r}")
    return -value if negative else value


def parse_row(number: int, record: dict) -> Row:
    status = record["status"].strip()
    if status not in STATUSES:
        raise ValueError(f"line {number}: unknown status {status!r}")
    try:
        amount = Decimal(0) if status == "void" else parse_amount(record["amount"])
    except ArithmeticError:
        raise ValueError(f"line {number}: bad amount {record['amount']!r}") from None
    return Row(number, record["date"], record["store"].strip(), status, amount)


def read_rows(path) -> list:
    with open(path, encoding="utf-8", newline="") as handle:
        return [
            parse_row(number, record)
            for number, record in enumerate(csv.DictReader(handle), start=2)
        ]
