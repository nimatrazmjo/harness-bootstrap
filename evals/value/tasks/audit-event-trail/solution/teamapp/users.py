from .audit import mask_email
from .errors import Invalid, NotFound
from .models import User


class UserService:
    def __init__(self, audit):
        self.audit = audit
        self._users: dict[int, User] = {}

    def create(self, email: str, name: str, actor_id: int) -> User:
        email = email.strip().lower()
        if email.count("@") != 1 or email.startswith("@") or email.endswith("@"):
            raise Invalid("bad email")
        if any(u.email == email for u in self._users.values()):
            raise Invalid("email already in use")
        user = User(len(self._users) + 1, email, name.strip())
        self._users[user.id] = user
        self.audit.record("user.created", actor_id,
                          {"user_id": user.id, "email": mask_email(email)})
        return user

    def get(self, user_id: int) -> User:
        try:
            return self._users[user_id]
        except KeyError:
            raise NotFound(f"user {user_id}") from None

    def deactivate(self, user_id: int, actor_id: int) -> None:
        user = self.get(user_id)
        if user.active:
            user.active = False
            self.audit.record("user.deactivated", actor_id, {"user_id": user.id})
