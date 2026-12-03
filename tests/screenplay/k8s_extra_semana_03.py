"""Tarea propia de la semana 03 (Services y Gateway API) que no existe en la capa Screenplay compartida."""
from __future__ import annotations

from dataclasses import dataclass, field

from .abilities import Command
from .k8s_abilities import UseKubectl


@dataclass
class RolloutStatus:
    """kubectl rollout status deployment/<name> -n <namespace> --timeout=<timeout>s; en el arnés es solo
    una espera (su exit code no entra en ninguna aserción de esta semana)."""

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
