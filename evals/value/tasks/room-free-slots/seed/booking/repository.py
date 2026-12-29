from .models import Booking


class Repository:
    """In-memory store. Returns bookings in the order they were added."""

    def __init__(self):
        self._bookings: dict[int, Booking] = {}
        self._next_id = 1

    def add(self, room, owner, start, end) -> Booking:
        booking = Booking(self._next_id, room, owner, start, end)
        self._bookings[booking.id] = booking
        self._next_id += 1
        return booking

    def get(self, booking_id: int) -> Booking:
        return self._bookings[booking_id]

    def for_room(self, room: str) -> list[Booking]:
        return [b for b in self._bookings.values() if b.room == room]
