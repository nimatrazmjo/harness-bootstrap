from .errors import InvalidTime


def check_times(start, end) -> None:
    if end <= start:
        raise InvalidTime("end must be after start")


def clashes(room, start, end, other) -> bool:
    """Whether [start, end) clashes with an existing booking.

    A room is busy from a booking's start until its cleaning is done.
    """
    if other.cancelled:
        return False
    return start < other.end + room.cleanup and other.start < end + room.cleanup
