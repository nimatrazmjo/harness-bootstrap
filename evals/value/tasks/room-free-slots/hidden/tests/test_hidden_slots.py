import unittest
from datetime import datetime

from booking.errors import UnknownRoom
from booking.models import Room
from booking.service import BookingService


def at(hour, minute=0, day=3):
    return datetime(2025, 3, day, hour, minute)


class HiddenSlotTests(unittest.TestCase):
    def setUp(self):
        self.service = BookingService(
            [Room("oak", 6, cleanup_minutes=10), Room("elm", 4)])

    def book(self, start, end, room="oak"):
        return self.service.book(room, "x", start, end)

    def slots(self, start, end, room="oak", **kw):
        return [tuple(s) for s in self.service.free_slots(room, start, end, **kw)]

    def test_empty_room_is_one_slot(self):
        self.assertEqual(self.slots(at(9), at(17)), [(at(9), at(17))])

    def test_cleanup_on_both_sides(self):
        self.book(at(11), at(12))
        self.assertEqual(self.slots(at(9), at(17)),
                         [(at(9), at(10, 50)), (at(12, 10), at(17))])

    def test_unordered_and_cancelled(self):
        self.book(at(14), at(15), "elm")
        self.book(at(10), at(11), "elm")
        gone = self.book(at(12), at(13), "elm")
        self.service.cancel(gone.id)
        self.assertEqual(self.slots(at(9), at(16), "elm"),
                         [(at(9), at(10)), (at(11), at(14)), (at(15), at(16))])

    def test_booking_before_window_still_cleaning(self):
        self.book(at(8), at(8, 55))
        self.assertEqual(self.slots(at(9), at(10)), [(at(9, 5), at(10))])

    def test_booking_just_after_window(self):
        self.book(at(17, 5), at(18))
        self.assertEqual(self.slots(at(16), at(17)), [(at(16), at(16, 55))])

    def test_booking_over_both_edges(self):
        self.book(at(8), at(18))
        self.assertEqual(self.slots(at(9), at(17)), [])

    def test_booking_from_previous_day(self):
        self.book(at(23, day=2), at(1, day=3), "elm")
        self.assertEqual(self.slots(at(0), at(2), "elm"), [(at(1), at(2))])

    def test_minimum_is_inclusive_and_default_is_15(self):
        self.book(at(9, 15), at(10), "elm")
        self.book(at(10, 14), at(11), "elm")
        self.assertEqual(self.slots(at(9), at(11), "elm"), [(at(9), at(9, 15))])
        self.assertEqual(
            self.slots(at(9), at(11), "elm", min_minutes=14),
            [(at(9), at(9, 15)), (at(10), at(10, 14))])

    def test_every_slot_can_be_booked(self):
        for start, end in [(at(9, 30), at(10)), (at(13), at(14)),
                           (at(10, 30), at(11)), (at(17, 2), at(18))]:
            self.book(start, end)
        found = self.slots(at(9), at(17), min_minutes=1)
        self.assertTrue(found)
        for start, end in found:
            self.book(start, end)

    def test_errors(self):
        with self.assertRaises(UnknownRoom):
            self.service.free_slots("nope", at(9), at(10))
