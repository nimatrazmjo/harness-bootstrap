from dataclasses import dataclass, field
from decimal import Decimal


@dataclass
class Product:
    sku: str
    name: str
    quantity: int
    price: Decimal


@dataclass
class RowError:
    line: int
    message: str


@dataclass
class ImportResult:
    imported: int = 0
    errors: list = field(default_factory=list)
