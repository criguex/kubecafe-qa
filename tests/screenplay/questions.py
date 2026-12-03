"""Preguntas del actor: miden el comportamiento real del contenedor, no el texto del archivo."""
from __future__ import annotations

from dataclasses import dataclass

from .abilities import UseDocker


@dataclass
class ContainerRunning:
    """¿El contenedor sigue corriendo? Responde "true" o "false" según docker inspect."""

    name: str

    def answered_by(self, actor) -> str:
        docker = actor.ability_to(UseDocker)
        cmd = docker.run("docker", "inspect", "-f", "{{.State.Running}}", self.name)
        docker.run("docker", "logs", "--tail", "20", self.name)
        return cmd.stdout.strip() if cmd.returncode == 0 else "false"

    @property
    def command(self) -> str:
        return f"docker inspect -f {{{{.State.Running}}}} {self.name}"


@dataclass
class HttpStatus:
    """¿Qué código HTTP devuelve la URL? curl escribe 000 cuando no hay respuesta."""

    url: str

    def answered_by(self, actor) -> str:
        cmd = actor.ability_to(UseDocker).run("curl", "-sS", "-o", "/dev/null", "-w", "%{http_code}",
                                              "--max-time", "3", self.url)
        return cmd.stdout.strip() or "000"

    @property
    def command(self) -> str:
        return f"curl -sS -o /dev/null -w %{{http_code}} --max-time 3 {self.url}"


@dataclass
class HttpBody:
    """¿Qué cuerpo devuelve la URL? Cadena vacía cuando no hay respuesta."""

    url: str

    def answered_by(self, actor) -> str:
        return actor.ability_to(UseDocker).run("curl", "-sS", "--max-time", "3", self.url).stdout

    @property
    def command(self) -> str:
        return f"curl -sS --max-time 3 {self.url}"


@dataclass
class UserId:
    """¿Con qué uid corre el proceso dentro de la imagen? Lo dice id -u."""

    image: str

    def answered_by(self, actor) -> str:
        return actor.ability_to(UseDocker).run("docker", "run", "--rm", self.image, "id", "-u").stdout.strip()

    @property
    def command(self) -> str:
        return f"docker run --rm {self.image} id -u"


@dataclass
class FileReadable:
    """Código de salida de cat <ruta> dentro de la imagen: 0 significa que el archivo está ahí."""

    image: str
    path: str

    def answered_by(self, actor) -> int:
        cmd = actor.ability_to(UseDocker).run("docker", "run", "--rm", self.image, "cat", self.path,
                                              hide_stdout=True)
        return cmd.returncode

    @property
    def command(self) -> str:
        return f"docker run --rm {self.image} cat {self.path}"
