"""Tareas propias de la semana 04 (ConfigMaps, Secrets y Storage) que no existen en la capa
Screenplay compartida."""
from __future__ import annotations

from dataclasses import dataclass

from .k8s_abilities import UseKubectl


@dataclass
class WaitPodReady:
    """kubectl wait --for=condition=Ready pod/<name> -n <namespace> --timeout=<timeout>s; en el
    arnés es solo una espera (el estado real se mide después con PodPhase/PodRestartCount)."""

    namespace: str
    name: str
    timeout: int = 60

    def perform_as(self, actor) -> None:
        actor.ability_to(UseKubectl).run("wait", "--for=condition=Ready", f"pod/{self.name}", "-n",
                                         self.namespace, f"--timeout={self.timeout}s")

    @property
    def command(self) -> str:
        return f"kubectl wait --for=condition=Ready pod/{self.name} -n {self.namespace} --timeout={self.timeout}s"


@dataclass
class DeletePersistentVolume:
    """kubectl delete pv <name> --ignore-not-found --wait, bloqueante; limpia el PV de CLUSTER
    (no namespaced) del reto 03 antes de cada fase, igual que reto03_cleanup() en el arnés bash
    (si no, un PV ya 'Bound' en una fase anterior queda 'Released' y no vuelve a admitir un PVC
    nuevo, aunque el defecto bajo prueba ya esté corregido)."""

    name: str
    timeout: int = 60

    def perform_as(self, actor) -> None:
        actor.ability_to(UseKubectl).run("delete", "pv", self.name, "--ignore-not-found=true", "--wait=true",
                                         f"--timeout={self.timeout}s")

    @property
    def command(self) -> str:
        return f"kubectl delete pv {self.name} --ignore-not-found=true --wait=true --timeout={self.timeout}s"
