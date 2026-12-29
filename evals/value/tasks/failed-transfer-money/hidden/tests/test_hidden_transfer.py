import unittest

from wallet.bank import Bank
from wallet.errors import (AccountFrozen, InsufficientFunds, InvalidAmount,
                           LimitExceeded, UnknownAccount)


class HiddenTransferTests(unittest.TestCase):
    def setUp(self):
        self.bank = Bank()
        for name in ("ana", "bo", "cy"):
            self.bank.open(name)
        self.bank.open("small", max_balance=100)
        self.bank.deposit("ana", 1000)
        self.bank.account("cy").frozen = True

    def snapshot(self):
        balances = {n: self.bank.account(n).balance
                    for n in ("ana", "bo", "cy", "small")}
        return balances, self.bank.journal.entries()

    def assert_untouched(self, error, call):
        before = self.snapshot()
        with self.assertRaises(error):
            call()
        self.assertEqual(self.snapshot(), before)

    def test_single_failures(self):
        for error, target, amount in [
            (AccountFrozen, "cy", 10), (LimitExceeded, "small", 101),
            (UnknownAccount, "ghost", 10), (InvalidAmount, "bo", -5),
            (InsufficientFunds, "bo", 1001),
        ]:
            self.assert_untouched(
                error, lambda: self.bank.transfer("ana", target, amount))

    def test_batch_late_failures(self):
        for error, last in [
            (AccountFrozen, ("cy", 1)), (UnknownAccount, ("ghost", 1)),
            (InvalidAmount, ("bo", 0)), (InsufficientFunds, ("bo", 601)),
        ]:
            self.assert_untouched(
                error,
                lambda: self.bank.transfer_many("ana", [("bo", 400), last]))

    def test_batch_cumulative_limit(self):
        self.assert_untouched(
            LimitExceeded,
            lambda: self.bank.transfer_many("ana", [("small", 60), ("small", 60)]))

    def test_batch_success(self):
        self.bank.transfer_many("ana", [("bo", 400), ("small", 100), ("bo", 500)])
        self.assertEqual(self.bank.account("ana").balance, 0)
        self.assertEqual(self.bank.account("bo").balance, 900)
        self.assertEqual(self.bank.journal.net("bo"), 900)
        self.assertEqual(self.bank.journal.net("ana"), 0)
        self.assertEqual(len(self.bank.journal.entries()), 7)
