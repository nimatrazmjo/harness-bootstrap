class AppError(Exception):
    pass


class NotFound(AppError):
    pass


class Invalid(AppError):
    pass
