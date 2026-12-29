from dataclasses import dataclass, field


@dataclass(frozen=True)
class Line:
    description: str
    quantity: int
    unit_cents: int
    category: str


@dataclass
class Invoice:
    customer: str
    number: str
    lines: list = field(default_factory=list)

    def add_line(self, description, quantity, unit_cents, category="general"):
        if quantity < 1:
            raise ValueError("quantity must be at least 1")
        if unit_cents < 0:
            raise ValueError("unit price cannot be negative")
        line = Line(description, quantity, unit_cents, category)
        self.lines.append(line)
        return line
