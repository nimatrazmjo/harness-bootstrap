from dataclasses import dataclass
from datetime import datetime, timedelta


@dataclass(frozen=True)
class Room:
    name: str
    seats: int
    cleanup_minutes: int = 0

    @property
    def cleanup(self) -> timedelta:
        return timedelta(minutes=self.cleanup_minutes)


@dataclass
class Booking:
    id: int
    room: str
    owner: str
    start: datetime
    end: datetime
    cancelled: bool = False

    @property
    def minutes(self) -> int:
        return int((self.end - self.start).total_seconds() // 60)
