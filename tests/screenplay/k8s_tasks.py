"""Tareas del actor sobre Kubernetes y Helm: namespaces, apply, dry-run, mutar, helm, pod cliente."""
from __future__ import annotations

import sys
import time
from dataclasses import dataclass, field
from pathlib import Path

from .abilities import Command
from .k8s_abilities import UseHelm, UseKubectl
from .tasks import TaskFailed

MUTATE_LINE = Path(__file__).resolve().parents[2] / "bin" / "mutate_line.py"
MUTATE_AFTER_MARKER = Path(__file__).resolve().parents[2] / "bin" / "mutate_service_selector.py"


@dataclass
class CreateNamespace:
    """kubectl create ns <name>; si falla (ya existe), la prueba no puede seguir."""

    name: str

    def perform_as(self, actor) -> None:
        cmd = actor.ability_to(UseKubectl).run("create", "ns", self.name)
        if cmd.returncode != 0:
            raise TaskFailed(f"no se pudo crear el namespace {self.name}: exit {cmd.returncode}")


@dataclass
class DeleteNamespace:
    """kubectl delete ns <name> --ignore-not-found --wait, bloqueante; nunca falla la prueba (limpieza)."""

    name: str
    timeout: int = 90

    def perform_as(self, actor) -> None:
        actor.ability_to(UseKubectl).run("delete", "ns", self.name, "--ignore-not-found=true", "--wait=true",
                                         f"--timeout={self.timeout}s")


@dataclass
class ApplyManifest:
    """kubectl apply -f <path> -n <namespace>; no lanza falla: el exit code ES el dato a verificar."""

    path: Path
    namespace: str
    result: Command | None = field(default=None, init=False)

    def perform_as(self, actor) -> None:
        self.result = actor.ability_to(UseKubectl).run("apply", "-n", self.namespace, "-f", str(self.path))

    @property
    def command(self) -> str:
        return f"kubectl apply -n {self.namespace} -f {self.path.name}"


@dataclass
class ServerDryRun:
    """kubectl apply --dry-run=server -f <path> -n <namespace>; el exit code es el dato a verificar."""

    path: Path
    namespace: str = "default"
    result: Command | None = field(default=None, init=False)

    def perform_as(self, actor) -> None:
        self.result = actor.ability_to(UseKubectl).run("apply", "--dry-run=server", "-n", self.namespace,
                                                        "-f", str(self.path))

    @property
    def command(self) -> str:
        return f"kubectl apply --dry-run=server -n {self.namespace} -f {self.path.name}"


def _con_sangria_original(path: Path, before: str, after: str) -> str:
    """Si 'after' no trae sangría propia (celdas Gherkin llegan recortadas), le pone la de 'before' en el archivo."""
    if after[:1].isspace():
        return after
    for linea in path.read_text(encoding="utf-8").split("\n"):
        if linea.strip() == before:
            return linea[: len(linea) - len(linea.lstrip())] + after
    return after


@dataclass
class MutateManifest:
    """Reintroduce un defecto en una copia del manifiesto con bin/mutate_line.py (coincidencia exacta de 1 línea)."""

    path: Path
    before: str
    after: str

    def perform_as(self, actor) -> None:
        after = _con_sangria_original(self.path, self.before, self.after)
        comment = f"# MUTANTE QA (pytest-bdd): {self.before} -> {after}"
        cmd = actor.ability_to(UseKubectl).run_raw(sys.executable, str(MUTATE_LINE), str(self.path),
                                                    self.before, comment, after)
        if cmd.returncode != 0:
            raise TaskFailed(f"no se pudo mutar {self.path.name}: la línea {self.before!r} no está")


@dataclass
class MutateManifestAfterMarker:
    """Como MutateManifest, pero solo muta la línea objetivo tras ver un marcador de contexto (bin/mutate_service_selector.py), para líneas duplicadas sin ambigüedad."""

    path: Path
    marker: str
    before: str
    after: str

    def perform_as(self, actor) -> None:
        after = _con_sangria_original(self.path, self.before, self.after)
        comment = f"# MUTANTE QA (pytest-bdd): {self.before} -> {after}"
        cmd = actor.ability_to(UseKubectl).run_raw(sys.executable, str(MUTATE_AFTER_MARKER), str(self.path),
                                                    self.marker, self.before, comment, after)
        if cmd.returncode != 0:
            raise TaskFailed(f"no se pudo mutar {self.path.name} tras el marcador {self.marker!r}")


@dataclass
class WaitSeconds:
    """Espera unos segundos a que el clúster muestre cómo queda; deja constancia en la bitácora."""

    seconds: int

    def perform_as(self, actor) -> None:
        actor.ability_to(UseKubectl).note(f"sleep {self.seconds}")
        time.sleep(self.seconds)


@dataclass
class RunClientPod:
    """kubectl run <name> --image=<image> -- sleep 120 y espera a que quede Ready; pod efímero para HTTP/exec."""

    namespace: str
    name: str
    image: str = "curlimages/curl:8.10.1"
    ready_timeout: int = 60
    result: Command | None = field(default=None, init=False)

    def perform_as(self, actor) -> None:
        kubectl = actor.ability_to(UseKubectl)
        kubectl.run("delete", "pod", self.name, "-n", self.namespace, "--ignore-not-found=true", "--wait=true",
                    "--timeout=30s")
        self.result = kubectl.run("run", self.name, f"--image={self.image}", "-n", self.namespace,
                                  "--restart=Never", "--command", "--", "sleep", "120")
        if self.result.returncode != 0:
            raise TaskFailed(f"no se pudo crear el pod cliente {self.name}: exit {self.result.returncode}")
        kubectl.run("wait", "--for=condition=Ready", f"pod/{self.name}", "-n", self.namespace,
                    f"--timeout={self.ready_timeout}s")

    @property
    def command(self) -> str:
        return f"kubectl run {self.name} --image={self.image} -n {self.namespace} -- sleep 120"


@dataclass
class DeletePod:
    """kubectl delete pod <name> -n <namespace>, al vuelo (no bloquea); para liberar un nombre dentro del mismo escenario."""

    namespace: str
    name: str

    def perform_as(self, actor) -> None:
        actor.ability_to(UseKubectl).run("delete", "pod", self.name, "-n", self.namespace, "--ignore-not-found=true",
                                         "--wait=false")


def _values_args(values_files: tuple[str, ...]) -> list[str]:
    args: list[str] = []
    for vf in values_files:
        args += ["-f", str(vf)]
    return args


@dataclass
class HelmLint:
    """helm lint <chart_dir>; el exit code es el dato a verificar."""

    chart_dir: Path
    result: Command | None = field(default=None, init=False)

    def perform_as(self, actor) -> None:
        self.result = actor.ability_to(UseHelm).run("lint", str(self.chart_dir))

    @property
    def command(self) -> str:
        return f"helm lint {self.chart_dir.name}"


@dataclass
class HelmTemplate:
    """helm template <release> <chart_dir> [-f values]; exit code y el YAML renderizado (stdout) son el dato."""

    release: str
    chart_dir: Path
    values_files: tuple[str, ...] = ()
    result: Command | None = field(default=None, init=False)

    def perform_as(self, actor) -> None:
        self.result = actor.ability_to(UseHelm).run("template", self.release, str(self.chart_dir),
                                                     *_values_args(self.values_files))

    @property
    def command(self) -> str:
        return f"helm template {self.release} {self.chart_dir.name}"


@dataclass
class HelmInstall:
    """helm install <release> <chart_dir> -n <namespace> [-f values]; el exit code es el dato a verificar."""

    release: str
    chart_dir: Path
    namespace: str
    values_files: tuple[str, ...] = ()
    result: Command | None = field(default=None, init=False)

    def perform_as(self, actor) -> None:
        self.result = actor.ability_to(UseHelm).run("install", "-n", self.namespace, self.release,
                                                     str(self.chart_dir), *_values_args(self.values_files))

    @property
    def command(self) -> str:
        return f"helm install -n {self.namespace} {self.release} {self.chart_dir.name}"


@dataclass
class HelmUpgrade:
    """helm upgrade <release> <chart_dir> -n <namespace> [-f values]; el exit code es el dato a verificar."""

    release: str
    chart_dir: Path
    namespace: str
    values_files: tuple[str, ...] = ()
    result: Command | None = field(default=None, init=False)

    def perform_as(self, actor) -> None:
        self.result = actor.ability_to(UseHelm).run("upgrade", "-n", self.namespace, self.release,
                                                     str(self.chart_dir), *_values_args(self.values_files))

    @property
    def command(self) -> str:
        return f"helm upgrade -n {self.namespace} {self.release} {self.chart_dir.name}"


@dataclass
class HelmRollback:
    """helm rollback <release> <revision> -n <namespace>; el exit code es el dato a verificar."""

    release: str
    revision: int
    namespace: str
    result: Command | None = field(default=None, init=False)

    def perform_as(self, actor) -> None:
        self.result = actor.ability_to(UseHelm).run("rollback", "-n", self.namespace, self.release,
                                                     str(self.revision))

    @property
    def command(self) -> str:
        return f"helm rollback -n {self.namespace} {self.release} {self.revision}"


@dataclass
class HelmTest:
    """helm test <release> -n <namespace> --logs; el exit code es el dato a verificar (Phase: Succeeded/Failed)."""

    release: str
    namespace: str
    result: Command | None = field(default=None, init=False)

    def perform_as(self, actor) -> None:
        self.result = actor.ability_to(UseHelm).run("test", "-n", self.namespace, self.release, "--logs")

    @property
    def command(self) -> str:
        return f"helm test -n {self.namespace} {self.release} --logs"
