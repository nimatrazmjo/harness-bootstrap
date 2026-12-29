from dataclasses import dataclass, field


@dataclass
class User:
    id: int
    email: str
    name: str
    active: bool = True


@dataclass
class Project:
    id: int
    title: str
    members: set = field(default_factory=set)
    archived: bool = False
