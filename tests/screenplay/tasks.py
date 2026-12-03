"""Tareas del actor: construir, arrancar, mutar y esperar."""
from __future__ import annotations

import sys
import time
from dataclasses import dataclass
from pathlib import Path

from .abilities import UseDocker

MUTATE_LINE = Path(__file__).resolve().parents[2] / "bin" / "mutate_line.py"


class TaskFailed(RuntimeError):
    """Una tarea que no se pudo completar; la prueba no puede seguir."""


@dataclass
class BuildImage:
    """Construye una imagen con docker build; si el build falla, la prueba se detiene."""

    tag: str
    context: Path

    def perform_as(self, actor) -> None:
        cmd = actor.ability_to(UseDocker).run("docker", "build", "-t", self.tag, str(self.context))
        if cmd.returncode != 0:
            raise TaskFailed(f"docker build de {self.tag} terminó con exit {cmd.returncode}")


@dataclass
class RunContainer:
    """Arranca un contenedor en segundo plano publicando un puerto del host."""

    name: str
    image: str
    host_port: int
    container_port: int

    def perform_as(self, actor) -> None:
        docker = actor.ability_to(UseDocker)
        docker.run("docker", "rm", "-f", self.name)
        cmd = docker.run("docker", "run", "-d", "-p", f"{self.host_port}:{self.container_port}",
                         "--name", self.name, self.image)
        if cmd.returncode != 0:
            raise TaskFailed(f"docker run de {self.name} terminó con exit {cmd.returncode}")

    @property
    def command(self) -> str:
        return f"docker run -d -p {self.host_port}:{self.container_port} --name {self.name} {self.image}"


@dataclass
class Mutate:
    """Reintroduce un defecto en una copia de la solución con bin/mutate_line.py, como el arnés."""

    path: Path
    before: str
    after: str

    def perform_as(self, actor) -> None:
        comment = f"# MUTANTE QA (pytest-bdd): {self.before} -> {self.after}"
        cmd = actor.ability_to(UseDocker).run(sys.executable, str(MUTATE_LINE), str(self.path),
                                              self.before, comment, self.after)
        if cmd.returncode != 0:
            raise TaskFailed(f"no se pudo mutar {self.path.name}: la línea {self.before!r} no está")

    @staticmethod
    def remove(path: Path) -> "RemoveFile":
        return RemoveFile(path)


@dataclass
class RemoveFile:
    """Borra un archivo de la copia del mutante; si no existe, falla en vez de seguir en silencio."""

    path: Path

    def perform_as(self, actor) -> None:
        cmd = actor.ability_to(UseDocker).run("rm", str(self.path))
        if cmd.returncode != 0:
            raise TaskFailed(f"no se pudo borrar {self.path.name}")


@dataclass
class Wait:
    """Espera unos segundos a que el contenedor muestre cómo queda."""

    seconds: int

    def perform_as(self, actor) -> None:
        actor.ability_to(UseDocker).note(f"sleep {self.seconds}")
        time.sleep(self.seconds)
