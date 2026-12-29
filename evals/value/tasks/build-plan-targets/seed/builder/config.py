import json
from dataclasses import dataclass

from .errors import ConfigError


@dataclass(frozen=True)
class Target:
    name: str
    deps: tuple
    run: str


def parse(data: dict) -> dict:
    """Turn the decoded JSON into {name: Target}.

    Dependencies are not resolved here.
    """
    targets = data.get("targets")
    if not isinstance(targets, dict):
        raise ConfigError("config needs a 'targets' object")
    parsed = {}
    for name, body in targets.items():
        deps = body.get("deps", [])
        if not isinstance(deps, list):
            raise ConfigError(f"{name}: deps must be a list")
        parsed[name] = Target(name, tuple(deps), body.get("run", ""))
    return parsed


def load(path) -> dict:
    with open(path, encoding="utf-8") as handle:
        try:
            data = json.load(handle)
        except json.JSONDecodeError as error:
            raise ConfigError(f"bad JSON: {error}") from None
    return parse(data)
