"""Money rule: integer cents; fractions of a cent round half up, per line."""
from decimal import ROUND_HALF_UP, Decimal

from .rates import TAX_RATES, UnknownCategory


def _cents(value: Decimal) -> int:
    return int(value.quantize(Decimal(1), rounding=ROUND_HALF_UP))


def line_total_cents(line) -> int:
    gross = line.quantity * line.unit_cents
    return _cents(gross * (100 - line.discount_percent) / 100)


def subtotal_cents(invoice) -> int:
    return sum(line_total_cents(line) for line in invoice.lines)


def line_tax_cents(line) -> int:
    if line.category not in TAX_RATES:
        raise UnknownCategory(line.category)
    return _cents(line_total_cents(line) * TAX_RATES[line.category] / 100)


def tax_cents(invoice) -> int:
    return sum(line_tax_cents(line) for line in invoice.lines)


def grand_total_cents(invoice) -> int:
    return subtotal_cents(invoice) + tax_cents(invoice)
