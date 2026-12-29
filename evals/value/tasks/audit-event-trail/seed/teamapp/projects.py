from .errors import Invalid, NotFound
from .models import Project


class ProjectService:
    def __init__(self, users, audit):
        self.users = users
        self.audit = audit
        self._projects: dict[int, Project] = {}

    def create(self, title: str) -> Project:
        title = title.strip()
        if not title:
            raise Invalid("title is required")
        project = Project(len(self._projects) + 1, title)
        self._projects[project.id] = project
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

    def add_member(self, project_id: int, user_id: int) -> None:
        project = self._open(project_id)
        if not self.users.get(user_id).active:
            raise Invalid("user is deactivated")
        project.members.add(user_id)

    def remove_member(self, project_id: int, user_id: int) -> None:
        self._open(project_id).members.discard(user_id)

    def archive(self, project_id: int) -> None:
        self.get(project_id).archived = True
