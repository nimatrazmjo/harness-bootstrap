from .errors import AccountFrozen, InsufficientFunds, InvalidAmount, LimitExceeded


def check_amount(amount) -> None:
    if type(amount) is not int or amount <= 0:
        raise InvalidAmount(f"amount must be a positive whole number: {amount!r}")


class Account:
    """A frozen account can neither pay nor be paid.

    ``max_balance`` is the most the account may hold, if set.
    """

    def __init__(self, name: str, balance: int = 0, max_balance: int = None):
        self.name = name
        self.balance = balance
        self.max_balance = max_balance
        self.frozen = False

    def withdraw(self, amount: int) -> None:
        check_amount(amount)
        if self.frozen:
            raise AccountFrozen(self.name)
        if amount > self.balance:
            raise InsufficientFunds(self.name)
        self.balance -= amount

    def deposit(self, amount: int) -> None:
        check_amount(amount)
        if self.frozen:
            raise AccountFrozen(self.name)
        if self.max_balance is not None and self.balance + amount > self.max_balance:
            raise LimitExceeded(self.name)
        self.balance += amount
