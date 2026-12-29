from .catalogue import Catalogue
from .models import ImportResult, RowError
from .validate import to_product

REQUIRED = ("sku", "name", "quantity", "price")


def import_stock(path, catalogue: Catalogue) -> ImportResult:
    with open(path, encoding="utf-8") as handle:
        lines = handle.read().split("\n")
    header = lines[0].split(",")
    missing = [column for column in REQUIRED if column not in header]
    if missing:
        raise ValueError(f"missing columns: {', '.join(missing)}")

    result = ImportResult()
    for number, line in enumerate(lines[1:], start=2):
        if not line:
            continue
        row = dict(zip(header, line.split(",")))
        try:
            catalogue.upsert(to_product(row))
            result.imported += 1
        except (KeyError, ValueError) as error:
            result.errors.append(RowError(number, str(error)))
    return result
