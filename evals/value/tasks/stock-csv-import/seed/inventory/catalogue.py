from decimal import Decimal

from .models import Product


class Catalogue:
    def __init__(self):
        self._products: dict[str, Product] = {}

    def upsert(self, product: Product) -> None:
        self._products[product.sku] = product

    def get(self, sku: str):
        return self._products.get(sku)

    def __len__(self) -> int:
        return len(self._products)

    def stock_value(self) -> Decimal:
        return sum(
            (p.price * p.quantity for p in self._products.values()), Decimal(0))

    def out_of_stock(self) -> list:
        return sorted(p.sku for p in self._products.values() if p.quantity == 0)
