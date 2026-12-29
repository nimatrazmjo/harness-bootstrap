import unittest
from datetime import datetime

from booking.errors import Conflict
from booking.models import Room
from booking.service import BookingService


def at(hour, minute=0, day=3):
    return datetime(2025, 3, day, hour, minute)


class BookingTests(unittest.TestCase):
    def setUp(self):
        self.service = BookingService([Room("oak", 6, cleanup_minutes=10)])

    def test_conflict_includes_cleanup(self):
        self.service.book("oak", "ana", at(9), at(10))
        with self.assertRaises(Conflict):
            self.service.book("oak", "bo", at(10, 5), at(11))
        self.service.book("oak", "bo", at(10, 10), at(11))

    def test_cancel_frees_room(self):
        b = self.service.book("oak", "ana", at(9), at(10))
        self.service.cancel(b.id)
        self.service.book("oak", "bo", at(9), at(10))

    def test_agenda_sorted(self):
        self.service.book("oak", "ana", at(13), at(14))
        self.service.book("oak", "bo", at(9), at(10))
        owners = [b.owner for b in self.service.agenda("oak", at(0).date())]
        self.assertEqual(owners, ["bo", "ana"])
