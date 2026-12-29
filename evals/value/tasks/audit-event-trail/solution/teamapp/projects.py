from .audit import mask_email
from .errors import Invalid, NotFound
from .models import Project


class ProjectService:
    def __init__(self, users, audit):
        self.users = users
        self.audit = audit
        self._projects: dict[int, Project] = {}

    def _record_member(self, name, project_id, user_id, actor_id):
        self.audit.record(name, actor_id, {
            "project_id": project_id,
            "user_id": user_id,
            "email": mask_email(self.users.get(user_id).email),
        })

    def create(self, title: str, actor_id: int) -> Project:
        title = title.strip()
        if not title:
            raise Invalid("title is required")
        project = Project(len(self._projects) + 1, title)
        self._projects[project.id] = project
        self.audit.record("project.created", actor_id, {"project_id": project.id})
        return project

    def get(self, project_id: int) -> Project:
        try:
            return self._projects[project_id]
        except KeyError:
            raise NotFound(f"project {project_id}") from None

    def _open(self, project_id: int) -> Project:
        project = self.get(project_id)
        if project.archived:
            raise Invalid("project is archived")
        return project

    def add_member(self, project_id: int, user_id: int, actor_id: int) -> None:
        project = self._open(project_id)
        if not self.users.get(user_id).active:
            raise Invalid("user is deactivated")
        if user_id not in project.members:
            project.members.add(user_id)
            self._record_member("project.member_added", project_id, user_id, actor_id)

    def remove_member(self, project_id: int, user_id: int, actor_id: int) -> None:
        project = self._open(project_id)
        if user_id in project.members:
            project.members.remove(user_id)
            self._record_member("project.member_removed", project_id, user_id, actor_id)

    def archive(self, project_id: int, actor_id: int) -> None:
        project = self.get(project_id)
        if not project.archived:
            project.archived = True
            self.audit.record("project.archived", actor_id, {"project_id": project_id})
