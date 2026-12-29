from .format import money
from .totals import (grand_total_cents, line_total_cents, subtotal_cents,
                     tax_cents)


def render(invoice) -> str:
    out = [f"Invoice {invoice.number}", f"Bill to: {invoice.customer}", ""]
    for line in invoice.lines:
        off = f" (-{line.discount_percent}%)" if line.discount_percent else ""
        out.append(
            f"{line.quantity} x {line.description} @ {money(line.unit_cents)}"
            f"{off} = {money(line_total_cents(line))}"
        )
    out.append("")
    out.append(f"Subtotal: {money(subtotal_cents(invoice))}")
    out.append(f"Tax: {money(tax_cents(invoice))}")
    out.append(f"Total: {money(grand_total_cents(invoice))}")
    return "\n".join(out)
