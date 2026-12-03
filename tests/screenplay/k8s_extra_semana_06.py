"""Tareas y preguntas propias de la semana 06 (Helm) que no existen en la capa Screenplay
compartida."""
from __future__ import annotations

import time
from dataclasses import dataclass, field
from pathlib import Path

from .k8s_abilities import UseKubectl
from .tasks import TaskFailed


@dataclass
class WaitPodStateBySelector:
    """Reintenta hasta max_tries veces (cada 3s) a que el PRIMER Pod con ese selector de
    etiquetas esté Ready; igual que wait_pod_state() del arnés bash (los nombres de Pod de un
    chart Helm llevan el prefijo del release, que varía, así que no se puede medir por nombre
    fijo como en las demás semanas). Guarda la última fase/reinicios/ready vistos, Ready o no."""

    namespace: str
    selector: str
    max_tries: int = 10
    fase: str = field(default="", init=False)
    reinicios: str = field(default="", init=False)
    listo: str = field(default="false", init=False)

    def perform_as(self, actor) -> None:
        kubectl = actor.ability_to(UseKubectl)
        for _ in range(self.max_tries):
            time.sleep(3)
            nombre = kubectl.run("get", "pods", "-n", self.namespace, "-l", self.selector, "--no-headers").stdout
            if not nombre.strip():
                continue
            self.fase = kubectl.run("get", "pods", "-n", self.namespace, "-l", self.selector, "-o",
                                    "jsonpath={.items[0].status.phase}").stdout.strip()
            self.reinicios = kubectl.run("get", "pods", "-n", self.namespace, "-l", self.selector, "-o",
                                         "jsonpath={.items[0].status.containerStatuses[0].restartCount}").stdout.strip()
            self.listo = kubectl.run("get", "pods", "-n", self.namespace, "-l", self.selector, "-o",
                                     "jsonpath={.items[0].status.containerStatuses[0].ready}").stdout.strip()
            if self.listo == "true":
                return
        kubectl.run("get", "pods", "-n", self.namespace, "-l", self.selector, "-o", "wide")

    @property
    def command(self) -> str:
        return (f"wait_pod_state: reintentar (cada 3s, hasta {self.max_tries} veces) "
                f"kubectl get pods -n {self.namespace} -l {self.selector}")


@dataclass
class AnyBadImageReason:
    """Busca, entre TODOS los Pods que calzan con el selector (no solo el primero), algún
    contenedor en waiting.reason de ErrImagePull o ImagePullBackOff. Necesario porque un 'helm
    upgrade' que además sube replicaCount puede dejar un Pod viejo sano conviviendo con Pods
    nuevos rotos, igual que any_bad_image_reason() del arnés bash."""

    namespace: str
    selector: str

    def answered_by(self, actor) -> str:
        cmd = actor.ability_to(UseKubectl).run(
            "get", "pods", "-n", self.namespace, "-l", self.selector, "-o",
            'jsonpath={range .items[*]}{range .status.containerStatuses[*]}{.state.waiting.reason}{"\\n"}{end}{end}')
        for linea in cmd.stdout.splitlines():
            if linea.strip() in ("ErrImagePull", "ImagePullBackOff"):
                return linea.strip()
        return ""

    @property
    def command(self) -> str:
        return (f"kubectl get pods -n {self.namespace} -l {self.selector} -o jsonpath "
                "(waiting.reason de cualquier pod/contenedor)")


@dataclass
class MutateManifestRaw:
    """Como MutateManifest, pero SIN insertar una línea de comentario antes del reemplazo
    (igual que mutate_raw() del arnés bash semana-06): necesario cuando la línea objetivo
    empieza con '{{-' (recorte de espacio a la izquierda de Go template), que se come el salto
    de línea anterior. Una línea de comentario insertada ahí quedaría pegada sin salto de línea
    al YAML generado por 'toYaml' y cambiaría el defecto que se quiere reproducir (comprobado
    en vivo por el arnés original: con el comentario, yamllint ya no detecta el error)."""

    path: Path
    before: str
    after: str

    def perform_as(self, actor) -> None:
        lineas = self.path.read_text(encoding="utf-8").split("\n")
        for i, linea in enumerate(lineas):
            if linea.strip() == self.before:
                sangria = linea[: len(linea) - len(linea.lstrip())]
                lineas[i] = self.after if self.after[:1].isspace() else sangria + self.after
                self.path.write_text("\n".join(lineas), encoding="utf-8")
                return
        raise TaskFailed(f"no se encontró la línea objetivo exacta {self.before!r} en {self.path.name}")

    @property
    def command(self) -> str:
        return f"mutate_raw (sin comentario) {self.path.name}: {self.before!r} -> {self.after!r}"
