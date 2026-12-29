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
        self.transfer_many(source, [(target, amount)])

    def transfer_many(self, source: str, payments: list) -> None:
        """payments is a list of (target, amount). All happen, or none do."""
        payer = self.account(source)
        before = {source: payer.balance}
        moves = []
        try:
            for target, amount in payments:
                payee = self.account(target)
                before.setdefault(target, payee.balance)
                payer.withdraw(amount)
                payee.deposit(amount)
                moves.append((target, amount))
        except Exception:
            for name, balance in before.items():
                self.account(name).balance = balance
            raise
        for target, amount in moves:
            self.journal.add("debit", source, amount)
            self.journal.add("credit", target, amount)
