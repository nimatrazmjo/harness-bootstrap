class BuildError(Exception):
    pass


class ConfigError(BuildError):
    pass


class UnknownTarget(BuildError):
    def __init__(self, name: str):
        super().__init__(f"unknown target: {name}")
        self.name = name


class CycleError(BuildError):
    def __init__(self, cycle: list):
        super().__init__("dependency cycle: " + " -> ".join(cycle))
        self.cycle = cycle
