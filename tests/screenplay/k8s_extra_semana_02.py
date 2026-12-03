"""Tareas y preguntas propias de la semana 02 (Deployments) que no existen en la capa Screenplay compartida."""
from __future__ import annotations

from dataclasses import dataclass, field

from .abilities import Command
from .k8s_abilities import UseKubectl


@dataclass
class RolloutStatus:
    """kubectl rollout status deployment/<name> -n <namespace> --timeout=<timeout>s; el exit code es el dato a verificar."""

    namespace: str
    name: str
    timeout: int = 60
    result: Command | None = field(default=None, init=False)

    def perform_as(self, actor) -> None:
        self.result = actor.ability_to(UseKubectl).run("rollout", "status", f"deployment/{self.name}", "-n",
                                                        self.namespace, f"--timeout={self.timeout}s")

    @property
    def command(self) -> str:
        return f"kubectl rollout status deployment/{self.name} -n {self.namespace} --timeout={self.timeout}s"


@dataclass
class SetImage:
    """kubectl set image deployment/<name> <container>=<image> -n <namespace>; el exit code es el dato a verificar."""

    namespace: str
    name: str
    container: str
    image: str
    result: Command | None = field(default=None, init=False)

    def perform_as(self, actor) -> None:
        self.result = actor.ability_to(UseKubectl).run("set", "image", f"deployment/{self.name}",
                                                        f"{self.container}={self.image}", "-n", self.namespace)

    @property
    def command(self) -> str:
        return f"kubectl set image deployment/{self.name} {self.container}={self.image} -n {self.namespace}"


@dataclass
class RolloutUndo:
    """kubectl rollout undo deployment/<name> -n <namespace>; el exit code es el dato a verificar."""

    namespace: str
    name: str
    result: Command | None = field(default=None, init=False)

    def perform_as(self, actor) -> None:
        self.result = actor.ability_to(UseKubectl).run("rollout", "undo", f"deployment/{self.name}", "-n",
                                                        self.namespace)

    @property
    def command(self) -> str:
        return f"kubectl rollout undo deployment/{self.name} -n {self.namespace}"


@dataclass
class PodsRunningCount:
    """Cuenta los Pods en status.phase=Running que coinciden con un selector de etiquetas."""

    namespace: str
    selector: str

    def answered_by(self, actor) -> int:
        cmd = actor.ability_to(UseKubectl).run("get", "pods", "-n", self.namespace, "-l", self.selector,
                                               "--field-selector=status.phase=Running", "-o", "name")
        return len([linea for linea in cmd.stdout.splitlines() if linea.strip()])

    @property
    def command(self) -> str:
        return (f"kubectl get pods -n {self.namespace} -l {self.selector} "
                f"--field-selector=status.phase=Running -o name | wc -l")
