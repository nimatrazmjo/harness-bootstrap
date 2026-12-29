from datetime import timedelta

from .errors import Conflict, UnknownRoom
from .models import Booking, Room
from .repository import Repository
from .rules import check_times, clashes


class BookingService:
    def __init__(self, rooms: list[Room], repository: Repository = None):
        self.rooms = {room.name: room for room in rooms}
        self.repository = repository or Repository()

    def _room(self, name: str) -> Room:
        try:
            return self.rooms[name]
        except KeyError:
            raise UnknownRoom(name) from None

    def book(self, room_name, owner, start, end) -> Booking:
        room = self._room(room_name)
        check_times(start, end)
        for other in self.repository.for_room(room_name):
            if clashes(room, start, end, other):
                raise Conflict(other.id)
        return self.repository.add(room_name, owner, start, end)

    def cancel(self, booking_id: int) -> None:
        self.repository.get(booking_id).cancelled = True

    def agenda(self, room_name, day) -> list[Booking]:
        self._room(room_name)
        found = [
            b for b in self.repository.for_room(room_name)
            if not b.cancelled and b.start.date() == day
        ]
        return sorted(found, key=lambda b: b.start)

    def used_minutes(self, room_name, day) -> int:
        return sum(b.minutes for b in self.agenda(room_name, day))

    def free_slots(self, room_name, start, end, min_minutes=15) -> list:
        room = self._room(room_name)
        check_times(start, end)
        busy = sorted(
            (b for b in self.repository.for_room(room_name) if not b.cancelled),
            key=lambda b: b.start,
        )
        shortest = timedelta(minutes=min_minutes)
        slots, cursor = [], start
        for booking in busy:
            gap_end = min(booking.start - room.cleanup, end)
            if gap_end > cursor and gap_end - cursor >= shortest:
                slots.append((cursor, gap_end))
            cursor = max(cursor, booking.end + room.cleanup)
        if end > cursor and end - cursor >= shortest:
            slots.append((cursor, end))
        return slots
