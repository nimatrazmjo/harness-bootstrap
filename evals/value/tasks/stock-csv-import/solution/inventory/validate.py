from decimal import Decimal, InvalidOperation

from .models import Product


def parse_quantity(text: str) -> int:
    value = int(text)
    if value < 0:
        raise ValueError("quantity cannot be negative")
    return value


def parse_price(text: str) -> Decimal:
    try:
        value = Decimal(text.strip().replace("$", "").replace(",", ""))
    except InvalidOperation:
        raise ValueError(f"bad price: {text!r}") from None
    if not value.is_finite():
        raise ValueError(f"bad price: {text!r}")
    if value < 0:
        raise ValueError("price cannot be negative")
    return value


def to_product(row: dict) -> Product:
    sku = row["sku"].strip()
    if not sku:
        raise ValueError("missing sku")
    return Product(
        sku=sku,
        name=row["name"].strip(),
        quantity=parse_quantity(row["quantity"]),
        price=parse_price(row["price"]),
    )
