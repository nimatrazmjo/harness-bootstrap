from dataclasses import dataclass, field
from decimal import Decimal, InvalidOperation


@dataclass(frozen=True)
class Line:
    description: str
    quantity: int
    unit_cents: int
    category: str
    discount_percent: Decimal = Decimal(0)


@dataclass
class Invoice:
    customer: str
    number: str
    lines: list = field(default_factory=list)

    def add_line(self, description, quantity, unit_cents, category="general",
                 discount_percent="0"):
        if quantity < 1:
            raise ValueError("quantity must be at least 1")
        if unit_cents < 0:
            raise ValueError("unit price cannot be negative")
        try:
            discount = Decimal(discount_percent)
        except InvalidOperation:
            raise ValueError("bad discount") from None
        if not discount.is_finite() or not 0 <= discount <= 100:
            raise ValueError("discount must be between 0 and 100")
        line = Line(description, quantity, unit_cents, category, discount)
        self.lines.append(line)
        return line
