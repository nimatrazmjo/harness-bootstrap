from .format import money
from .totals import line_total_cents, subtotal_cents


def render(invoice) -> str:
    out = [f"Invoice {invoice.number}", f"Bill to: {invoice.customer}", ""]
    for line in invoice.lines:
        out.append(
            f"{line.quantity} x {line.description} @ {money(line.unit_cents)}"
            f" = {money(line_total_cents(line))}"
        )
    out.append("")
    out.append(f"Subtotal: {money(subtotal_cents(invoice))}")
    return "\n".join(out)
