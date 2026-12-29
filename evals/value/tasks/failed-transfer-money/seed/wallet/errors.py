class WalletError(Exception):
    pass


class UnknownAccount(WalletError):
    pass


class InsufficientFunds(WalletError):
    pass


class AccountFrozen(WalletError):
    pass


class LimitExceeded(WalletError):
    pass


class InvalidAmount(WalletError):
    pass
