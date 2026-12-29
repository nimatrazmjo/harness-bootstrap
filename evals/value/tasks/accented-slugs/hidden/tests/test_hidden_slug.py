import re
import unicodedata
import unittest

from blog.library import Library
from blog.slug import slugify, unique_slug

SHAPE = r"[a-z0-9]+(-[a-z0-9]+)*"


class HiddenSlugTests(unittest.TestCase):
    def test_reported_title(self):
        self.assertEqual(slugify("Crème Brûlée at Home"), "creme-brulee-at-home")

    def test_nordic(self):
        self.assertIn(slugify("Señor à Ångström"), ("senor-a-angstrom", "senor-a-angstroem"))

    def test_other_languages(self):
        cases = {
            "Façade ÉLÈVE naïve": "facade-eleve-naive",
            "Žluťoučký kůň": "zlutoucky-kun",
            "Łódź": "lodz",
            "Straße & Æsir": "strasse-aesir",
            "Œuvre": "oeuvre",
        }
        for title, slug in cases.items():
            self.assertEqual(slugify(title), slug, title)
        self.assertIn(slugify("Müller"), ("muller", "mueller"))
        self.assertIn(slugify("Øresund"), ("oresund", "oeresund"))

    def test_decomposed_input(self):
        title = unicodedata.normalize("NFD", "Crème Brûlée")
        self.assertEqual(slugify(title), "creme-brulee")

    def test_no_trailing_hyphen_after_cut(self):
        slug = slugify("a" * 39 + " bcd")
        self.assertEqual(slug, "a" * 39)

    def test_numbered_slugs_stay_within_limit(self):
        taken = set()
        for _ in range(12):
            slug = unique_slug("x" * 60, taken)
            self.assertLessEqual(len(slug), 40)
            self.assertRegex(slug, f"^{SHAPE}$")
            self.assertNotIn(slug, taken)
            taken.add(slug)

    def test_number_does_not_double_hyphen(self):
        title = "a" * 37 + " bbbbbb"
        first = unique_slug(title, set())
        second = unique_slug(title, {first})
        self.assertLessEqual(len(second), 40)
        self.assertRegex(second, f"^{SHAPE}$")

    def test_library_unique_across_spellings(self):
        library = Library()
        self.assertEqual(library.add("Café").slug, "cafe")
        self.assertEqual(library.add("Cafe").slug, "cafe-2")
        self.assertEqual(library.add("cafe 2").slug, "cafe-2-2")
