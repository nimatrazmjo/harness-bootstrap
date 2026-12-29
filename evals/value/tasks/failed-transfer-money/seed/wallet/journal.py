from dataclasses import dataclass


@dataclass(frozen=True)
class Entry:
    kind: str
    account: str
    amount: int


class Journal:
    def __init__(self):
        self._entries: list = []

    def add(self, kind: str, account: str, amount: int) -> None:
        self._entries.append(Entry(kind, account, amount))

    def entries(self) -> list:
        return list(self._entries)

    def net(self, account: str) -> int:
        signs = {"deposit": 1, "credit": 1, "debit": -1}
        return sum(
            signs[e.kind] * e.amount for e in self._entries if e.account == account)
