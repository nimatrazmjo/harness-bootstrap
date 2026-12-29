import unittest

from wallet.bank import Bank
from wallet.errors import AccountFrozen, InsufficientFunds


class BankTests(unittest.TestCase):
    def setUp(self):
        self.bank = Bank()
        for name in ("ana", "bo"):
            self.bank.open(name)
        self.bank.deposit("ana", 1000)

    def test_transfer(self):
        self.bank.transfer("ana", "bo", 300)
        self.assertEqual(self.bank.account("ana").balance, 700)
        self.assertEqual(self.bank.account("bo").balance, 300)
        self.assertEqual(self.bank.journal.net("ana"), 700)

    def test_insufficient(self):
        with self.assertRaises(InsufficientFunds):
            self.bank.transfer("ana", "bo", 2000)

    def test_frozen_target_raises(self):
        self.bank.account("bo").frozen = True
        with self.assertRaises(AccountFrozen):
            self.bank.transfer("ana", "bo", 1)
