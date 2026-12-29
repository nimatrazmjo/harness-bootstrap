import unittest
from datetime import date

from blog.feed import render_feed
from blog.library import Library
from blog.slug import slugify


class BlogTests(unittest.TestCase):
    def test_basic(self):
        self.assertEqual(slugify("Hello, World!"), "hello-world")

    def test_nothing_usable(self):
        self.assertEqual(slugify("!!!"), "post")

    def test_duplicates_numbered(self):
        library = Library()
        self.assertEqual(library.add("Tea").slug, "tea")
        self.assertEqual(library.add("Tea").slug, "tea-2")

    def test_feed(self):
        library = Library()
        library.add("A & B")
        library.publish("a-b", date(2025, 1, 1))
        self.assertIn('href="/x/a-b">A &amp; B<', render_feed(library, "/x/"))
