from html import escape


def render_feed(library, base_url: str) -> str:
    base = base_url.rstrip("/")
    items = [
        f'<li><a href="{base}/{p.slug}">{escape(p.title)}</a></li>'
        for p in library.published()
    ]
    return "<ul>\n" + "\n".join(items) + "\n</ul>"
