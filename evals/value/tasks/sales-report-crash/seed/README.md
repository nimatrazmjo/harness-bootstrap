# sales

Nightly report of takings per store, from the till export.

    python3 -m sales data/latest.csv

## Export format

Columns: `date,store,status,amount`.

`status` is `sale`, `refund` or `void`. Voided rows were never charged.

`amount` is written by the till in the store's own settings, so any of these
can appear:

- `12.50`
- `1,234.50` (comma groups thousands)
- `£12.50` or `-£12.50`
- `(12.50)`, the accounting way of writing a negative number

A refund takes money away from takings whether or not the till wrote its amount
as negative. Void rows may have an empty amount.

An amount that can't be read on a sale or refund must make the run fail (non-zero
exit): the totals are never printed as good with a row left out.

Run the tests: `python3 -m unittest -q`
