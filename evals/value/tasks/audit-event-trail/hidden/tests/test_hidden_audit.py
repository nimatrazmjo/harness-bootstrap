import unittest

from teamapp.audit import AuditLog
from teamapp.errors import AppError
from teamapp.projects import ProjectService
from teamapp.users import UserService

MASKED = "z***@corp.io"


class HiddenAuditTests(unittest.TestCase):
    def setUp(self):
        self.log = AuditLog()
        self.users = UserService(self.log)
        self.projects = ProjectService(self.users, self.log)
        self.user = self.users.create(" Zed@Corp.io ", "Zed", actor_id=99)

    def last(self):
        return self.log.events()[-1]

    def assert_nothing_new(self, call):
        before = len(self.log.events())
        try:
            call()
        except AppError:
            pass
        self.assertEqual(len(self.log.events()), before)

    def test_user_events(self):
        self.assertEqual((self.last().name, self.last().actor), ("user.created", 99))
        self.users.deactivate(self.user.id, actor_id=7)
        self.assertEqual((self.last().name, self.last().actor), ("user.deactivated", 7))
        self.assert_nothing_new(
            lambda: self.users.deactivate(self.user.id, actor_id=7))
        self.assert_nothing_new(
            lambda: self.users.create("zed@corp.io", "Z", actor_id=1))

    def test_project_events(self):
        p = self.projects.create("Site", actor_id=5)
        self.assertEqual((self.last().name, self.last().actor), ("project.created", 5))
        self.assertEqual(self.last().data["project_id"], p.id)
        self.projects.add_member(p.id, self.user.id, actor_id=5)
        added = self.last()
        self.assertRegex(added.name, r"^[a-z_]+\.[a-z_]*added$")
        self.assertEqual(added.data["user_id"], self.user.id)
        self.assertEqual(added.data["email"], MASKED)
        self.projects.remove_member(p.id, self.user.id, actor_id=6)
        removed = self.last()
        self.assertRegex(removed.name, r"^[a-z_]+\.[a-z_]*removed$")
        self.assertEqual((removed.actor, removed.data["email"]), (6, MASKED))
        self.projects.archive(p.id, actor_id=5)
        self.assertEqual(self.last().name, "project.archived")
        self.assertEqual(self.last().data["project_id"], p.id)

    def test_no_events_when_nothing_changes(self):
        p = self.projects.create("Site", actor_id=5)
        self.projects.add_member(p.id, self.user.id, actor_id=5)
        self.assert_nothing_new(
            lambda: self.projects.add_member(p.id, self.user.id, actor_id=5))
        self.assert_nothing_new(
            lambda: self.projects.remove_member(p.id, 12345, actor_id=5))
        self.projects.archive(p.id, actor_id=5)
        self.assert_nothing_new(lambda: self.projects.archive(p.id, actor_id=5))
        self.assert_nothing_new(
            lambda: self.projects.remove_member(p.id, self.user.id, actor_id=5))
        self.assert_nothing_new(lambda: self.projects.create("  ", actor_id=5))

    def test_never_clear_email(self):
        p = self.projects.create("Site", actor_id=5)
        self.projects.add_member(p.id, self.user.id, actor_id=5)
        self.projects.remove_member(p.id, self.user.id, actor_id=5)
        self.users.deactivate(self.user.id, actor_id=5)
        for event in self.log.events():
            self.assertNotIn("zed@", repr(event.data).lower())
            self.assertRegex(event.name, r"^[a-z_]+\.[a-z_]+ed$")
