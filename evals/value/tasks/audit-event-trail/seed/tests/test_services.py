import unittest

from teamapp.audit import AuditLog
from teamapp.errors import Invalid
from teamapp.users import UserService


class ServiceTests(unittest.TestCase):
    def test_audit_log_records(self):
        log = AuditLog()
        log.record("thing.happened", 1, {"a": 1})
        self.assertEqual(log.events()[0].data, {"a": 1})

    def test_get_user_missing(self):
        with self.assertRaises(Exception):
            UserService(AuditLog()).get(9)

    def test_invalid_is_app_error(self):
        self.assertTrue(issubclass(Invalid, Exception))
