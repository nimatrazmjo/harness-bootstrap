import csv

from .catalogue import Catalogue
from .models import ImportResult, RowError
from .validate import to_product

REQUIRED = ("sku", "name", "quantity", "price")


def import_stock(path, catalogue: Catalogue) -> ImportResult:
    with open(path, encoding="utf-8-sig", newline="") as handle:
        reader = csv.reader(handle)
        header = [column.strip().lower() for column in next(reader, [])]
        missing = [column for column in REQUIRED if column not in header]
        if missing:
            raise ValueError(f"missing columns: {', '.join(missing)}")

        result = ImportResult()
        start = reader.line_num + 1
        for fields in reader:
            number, start = start, reader.line_num + 1
            if not any(value.strip() for value in fields):
                continue
            try:
                catalogue.upsert(to_product(dict(zip(header, fields))))
                result.imported += 1
            except (KeyError, ValueError) as error:
                result.errors.append(RowError(number, str(error)))
    return result
