"""Tax rates in percent, by line category."""
from decimal import Decimal

TAX_RATES = {
    "general": Decimal("20"),
    "food": Decimal("5"),
    "books": Decimal("0"),
    "services": Decimal("12.5"),
}


class UnknownCategory(Exception):
    pass
