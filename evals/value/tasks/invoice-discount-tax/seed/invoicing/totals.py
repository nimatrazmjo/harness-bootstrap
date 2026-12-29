def line_total_cents(line) -> int:
    return line.quantity * line.unit_cents


def subtotal_cents(invoice) -> int:
    return sum(line_total_cents(line) for line in invoice.lines)
