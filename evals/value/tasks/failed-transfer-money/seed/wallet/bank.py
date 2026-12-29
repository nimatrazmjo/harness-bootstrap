from .account import Account
from .errors import UnknownAccount
from .journal import Journal


class Bank:
    def __init__(self):
        self.journal = Journal()
        self._accounts: dict[str, Account] = {}

    def open(self, name: str, max_balance: int = None) -> Account:
        account = Account(name, max_balance=max_balance)
        self._accounts[name] = account
        return account

    def account(self, name: str) -> Account:
        try:
            return self._accounts[name]
        except KeyError:
            raise UnknownAccount(name) from None

    def deposit(self, name: str, amount: int) -> None:
        self.account(name).deposit(amount)
        self.journal.add("deposit", name, amount)

    def transfer(self, source: str, target: str, amount: int) -> None:
        self.account(source).withdraw(amount)
        self.journal.add("debit", source, amount)
        self.account(target).deposit(amount)
        self.journal.add("credit", target, amount)

    def transfer_many(self, source: str, payments: list) -> None:
        """payments is a list of (target, amount)."""
        for target, amount in payments:
            self.transfer(source, target, amount)
