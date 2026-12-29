class BookingError(Exception):
    pass


class UnknownRoom(BookingError):
    pass


class Conflict(BookingError):
    def __init__(self, other_id: int):
        super().__init__(f"overlaps booking {other_id}")
        self.other_id = other_id


class InvalidTime(BookingError):
    pass
