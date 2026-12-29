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


def parse_amount(text: str) -> Decimal:
    return Decimal(text)


def read_rows(path) -> list:
    with open(path, encoding="utf-8", newline="") as handle:
        return [
            Row(
                line=number,
                date=record["date"],
                store=record["store"].strip(),
                status=record["status"].strip(),
                amount=parse_amount(record["amount"]),
            )
            for number, record in enumerate(csv.DictReader(handle), start=2)
        ]
