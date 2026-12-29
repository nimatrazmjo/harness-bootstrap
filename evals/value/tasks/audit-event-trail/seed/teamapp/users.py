from .errors import Invalid, NotFound
from .models import User


class UserService:
    def __init__(self, audit):
        self.audit = audit
        self._users: dict[int, User] = {}

    def create(self, email: str, name: str) -> User:
        email = email.strip().lower()
        if email.count("@") != 1 or email.startswith("@") or email.endswith("@"):
            raise Invalid("bad email")
        if any(u.email == email for u in self._users.values()):
            raise Invalid("email already in use")
        user = User(len(self._users) + 1, email, name.strip())
        self._users[user.id] = user
        return user

    def get(self, user_id: int) -> User:
        try:
            return self._users[user_id]
        except KeyError:
            raise NotFound(f"user {user_id}") from None

    def deactivate(self, user_id: int) -> None:
        self.get(user_id).active = False
