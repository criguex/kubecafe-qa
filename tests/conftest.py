"""Fixtures compartidas: semana 00 (Docker, tal como estaba) y la base genérica para semanas 01-06 (Kubernetes)."""
from __future__ import annotations

import json
import os
import platform
import shutil
import subprocess
import sys
from dataclasses import dataclass, field
from datetime import datetime
from importlib.metadata import version
from pathlib import Path

import pytest

from screenplay import Actor, Command, UseDocker, UseHelm, UseKubectl

QA_ROOT = Path(__file__).resolve().parents[1]
PREFIJO = "kcqa-bdd-"
ORIGINAL = "semana-00-fundamentos-docker/2.reto-roto"
CORREGIDO = "aportes-comunidad/soluciones-retos/criguex/semana-00"

REQUISITOS = {
    "01": "REQ-01: el proceso principal (PID 1) debe correr Nginx en primer plano ('daemon off'); si no, el contenedor se apaga solo",
    "02": "REQ-02: APP_SECRET_TOKEN debe estar disponible (ENV por defecto o docker run -e); sin ella la app hace sys.exit(1) y nunca responde",
    "03": "REQ-03: el contenedor debe ejecutar el proceso con un usuario sin privilegios (id -u distinto de 0)",
    "04": "REQ-04: la imagen construida no debe contener el archivo .env con secretos",
    "05": "REQ-05: la app debe escuchar en 0.0.0.0:8080 para aceptar el tráfico reenviado por docker run -p (curl al host debe responder 200)",
}
SUFIJO_IMAGEN = {"negativa": "orig", "positiva": "fix", "mutante": "mut"}


def _sin_home(texto: str) -> str:
    return texto.replace(str(Path.home()), "~")


@dataclass
class Rutas:
    """Dónde están los retos originales del curso y mis soluciones dentro del fork."""

    fork: Path

    @property
    def original(self) -> Path:
        return self.fork / ORIGINAL

    @property
    def corregido(self) -> Path:
        return self.fork / CORREGIDO


@dataclass
class Caso:
    """Lo que pasa en un escenario: qué reto, qué caso, qué se esperaba y qué se obtuvo."""

    tmp: Path
    reto: str = ""
    caso: str = ""
    req_id: str = ""
    esperado: str = ""
    obtenido: str = ""
    estado: str = "FALLA"
    evidencia: str = ""
    comandos: list[str] = field(default_factory=list)
    contexto: Path | None = None
    puerto: int | None = None
    respuesta: object = None
    arrancado: bool = False
    etiqueta: str = ""

    @property
    def numero(self) -> str:
        return self.reto[:2]

    @property
    def imagen(self) -> str:
        return f"{PREFIJO}{self.numero}-{SUFIJO_IMAGEN[self.caso]}"

    @property
    def contenedor(self) -> str:
        return f"{PREFIJO}{self.numero}-{self.caso}-run"

    def preparar(self, reto: str, caso: str, contexto: Path, etiqueta: str) -> None:
        self.reto, self.caso, self.contexto = reto, caso, contexto
        self.req_id = REQUISITOS[reto[:2]]
        self.etiqueta = etiqueta

    def volver_mutante(self) -> None:
        if self.caso == "mutante":
            return
        copia = self.tmp / self.reto
        shutil.copytree(self.contexto, copia)
        self.caso, self.contexto, self.etiqueta = "mutante", copia, "<copia temporal de la solución>"

    @property
    def build(self) -> str:
        return f"docker build -t {self.imagen} {self.etiqueta}"

    def comprobar(self, comando: str, esperado: str, obtenido: str, cumple: bool) -> None:
        if comando:
            self.comandos.append(comando)
        self.esperado, self.obtenido = esperado, obtenido
        assert cumple, f"{self.reto} {self.caso}: se esperaba {esperado} y se obtuvo {obtenido}"

    def fila(self) -> dict:
        return {
            "reto": self.reto,
            "caso": self.caso,
            "req_id": self.req_id,
            "comando": "; ".join([self.build, *self.comandos]),
            "esperado": self.esperado,
            "obtenido": self.obtenido,
            "estado": self.estado,
            "evidencia": self.evidencia,
        }


def pytest_configure(config: pytest.Config) -> None:
    destino = os.environ.get("KCQA_EVID")
    if destino:
        ruta = Path(destino)
        ruta = ruta if ruta.is_absolute() else QA_ROOT / ruta
    else:
        ruta = QA_ROOT / "evidencias" / "semana-00" / f"pytest-bdd-{datetime.now():%Y%m%d-%H%M%S}"
    config._kcqa_evidencia = ruta
    config._kcqa_registro = []


def pytest_bdd_before_scenario(request: pytest.FixtureRequest, feature, scenario) -> None:
    request.node._kcqa_escenario = scenario.name


@pytest.hookimpl(wrapper=True)
def pytest_runtest_makereport(item: pytest.Item, call: pytest.CallInfo):
    reporte = yield
    caso = getattr(item, "_kcqa_caso", None)
    if caso is not None and reporte.when == "call":
        caso.estado = "PASA" if reporte.passed else "FALLA"
        if reporte.failed and not caso.obtenido and call.excinfo is not None:
            caso.obtenido = f"error antes de la aserción: {call.excinfo.typename}: {call.excinfo.value}"
    return reporte


def pytest_sessionfinish(session: pytest.Session) -> None:
    registro = getattr(session.config, "_kcqa_registro", [])
    if registro:
        destino = session.config._kcqa_evidencia / "resultados.json"
        destino.write_text(json.dumps(registro, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


@pytest.fixture(scope="session")
def rutas() -> Rutas:
    return Rutas(Path(os.environ.get("FORK", "~/k8s/Fundamentos-Kubernetes")).expanduser())


@pytest.fixture(scope="session")
def evidencia(pytestconfig: pytest.Config, rutas: Rutas):
    """Carpeta de evidencia de la corrida, con entorno.txt y limpieza de kcqa-bdd-* antes y después."""
    carpeta: Path = pytestconfig._kcqa_evidencia
    carpeta.mkdir(parents=True, exist_ok=True)
    docker = UseDocker()
    _limpiar(docker)
    _escribir_entorno(carpeta, rutas)
    yield carpeta
    _limpiar(docker)
    (carpeta / "limpieza.log").write_text(_sin_home("".join(docker.log)), encoding="utf-8")


@pytest.fixture
def actor() -> Actor:
    return Actor("Cristian").who_can(UseDocker())


@pytest.fixture
def caso(request: pytest.FixtureRequest, actor: Actor, evidencia: Path, tmp_path: Path):
    """El caso en curso; al cerrar borra su contenedor, guarda su bitácora y anota la fila."""
    actual = Caso(tmp=tmp_path)
    request.node._kcqa_caso = actual
    yield actual
    docker = actor.ability_to(UseDocker)
    if actual.arrancado:
        docker.run("docker", "rm", "-f", actual.contenedor)
    if actual.reto:
        log = evidencia / actual.reto / f"{actual.caso}.log"
        log.parent.mkdir(parents=True, exist_ok=True)
        escenario = getattr(request.node, "_kcqa_escenario", request.node.name)
        texto = f"# {escenario}\n# {actual.req_id}\n\n" + "".join(docker.log)
        log.write_text(_sin_home(texto.replace(str(tmp_path), "$TMP")), encoding="utf-8")
        actual.evidencia = str(log.relative_to(QA_ROOT)) if log.is_relative_to(QA_ROOT) else _sin_home(str(log))
        request.config._kcqa_registro.append(actual.fila())


def _limpiar(docker: UseDocker) -> None:
    """Borra solo contenedores e imágenes kcqa-bdd-*; el listado de la máquina no se guarda en la evidencia."""
    nombres = docker.run("docker", "ps", "-a", "--format", "{{.Names}}", hide_stdout=True).stdout.split()
    propios = [n for n in nombres if n.startswith(PREFIJO)]
    if propios:
        docker.run("docker", "rm", "-f", *propios)
    imagenes = docker.run("docker", "images", "--format", "{{.Repository}}", hide_stdout=True).stdout.split()
    propias = sorted({i for i in imagenes if i.startswith(PREFIJO)})
    if propias:
        docker.run("docker", "rmi", "-f", *propias)


def _salida(*argv: str) -> str:
    try:
        return subprocess.run(list(argv), capture_output=True, text=True, timeout=30).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return "no disponible"


def _escribir_entorno(carpeta: Path, rutas: Rutas) -> None:
    lineas = [
        f"fecha_corrida: {datetime.now().astimezone().isoformat(timespec='seconds')}",
        f"docker: {_salida('docker', '--version')}",
        f"python: {sys.version.split()[0]}",
        f"pytest: {version('pytest')}",
        f"pytest-bdd: {version('pytest-bdd')}",
        f"sistema: {platform.system()} {platform.release()}",
        f"fork: {rutas.fork}",
        f"fork_rama: {_salida('git', '-C', str(rutas.fork), 'branch', '--show-current')}",
        f"fork_commit: {_salida('git', '-C', str(rutas.fork), 'rev-parse', 'HEAD')}",
        f"prefijo_docker: {PREFIJO}* (solo se crean y se borran recursos con este prefijo)",
    ]
    (carpeta / "entorno.txt").write_text(_sin_home("\n".join(lineas)) + "\n", encoding="utf-8")


# Base genérica para semanas 01-06 (Kubernetes/Helm): reusa los hooks de arriba; fixtures con sufijo _k8s a propósito, para no tocar las de la semana 00.

SEMANA_DIRS = {
    "00": "semana-00-fundamentos-docker",
    "01": "semana-01-arquitectura",
    "02": "semana-02-deployments",
    "03": "semana-03-services-gateway",
    "04": "semana-04-configuracion-almacenamiento",
    "05": "semana-05-operacion-seguridad",
    "06": "semana-06-helm",
}


@dataclass
class ForkPaths:
    """Dónde están los retos originales del curso y las soluciones de criguex, para una semana dada."""

    fork: Path
    semana: str

    @property
    def original(self) -> Path:
        return self.fork / SEMANA_DIRS[self.semana] / "2.reto-roto"

    @property
    def corregido(self) -> Path:
        return self.fork / "aportes-comunidad" / "soluciones-retos" / "criguex" / f"semana-{self.semana}"


@dataclass
class CasoK8s:
    """Lo que pasa en un escenario de Kubernetes: qué reto, qué caso, qué se esperaba/obtuvo y su namespace propio."""

    tmp: Path
    semana: str
    reto: str = ""
    caso: str = ""
    req_id: str = ""
    esperado: str = ""
    obtenido: str = ""
    estado: str = "FALLA"
    evidencia: str = ""
    comandos: list[str] = field(default_factory=list)
    contexto: Path | None = None
    respuesta: object = None
    namespace: str = ""
    namespace_creado: bool = False
    mediciones: list[tuple[str, str]] = field(default_factory=list)
    resultado_apply: Command | None = None
    resultados_estaticos: list = field(default_factory=list)

    @property
    def numero(self) -> str:
        return self.reto[:2]

    def preparar(self, reto: str, caso: str, contexto: Path, req_id: str) -> None:
        self.reto, self.caso, self.contexto, self.req_id = reto, caso, contexto, req_id
        # fijo: no debe recalcularse si el caso muta más adelante, o deja de ser el que creó CreateNamespace.
        self.namespace = f"{PREFIJO}s{self.semana}-r{reto[:2]}-{caso}"[:63]

    def volver_mutante(self, nombre: str = "") -> None:
        if self.caso.startswith("mutante"):
            return
        self.caso = f"mutante-{nombre}" if nombre else "mutante"
        destino_dir = self.tmp / self.reto
        destino_dir.mkdir(parents=True, exist_ok=True)
        destino = destino_dir / self.contexto.name
        if self.contexto.is_dir():
            shutil.copytree(self.contexto, destino)
        else:
            shutil.copy2(self.contexto, destino)
        self.contexto = destino

    def comprobar(self, comando: str, esperado: str, obtenido: str, cumple: bool) -> None:
        if comando:
            self.comandos.append(comando)
        self.esperado, self.obtenido = esperado, obtenido
        assert cumple, f"{self.reto} {self.caso}: se esperaba {esperado} y se obtuvo {obtenido}"

    def fila(self) -> dict:
        return {
            "reto": self.reto,
            "caso": self.caso,
            "req_id": self.req_id,
            "comando": "; ".join(self.comandos),
            "esperado": self.esperado,
            "obtenido": self.obtenido,
            "estado": self.estado,
            "evidencia": self.evidencia,
        }


@pytest.fixture(scope="session")
def semana() -> str:
    """Número de semana de esta corrida (dos dígitos), de KCQA_SEMANA; fija rutas del fork y el prefijo de namespace."""
    return os.environ.get("KCQA_SEMANA", "01")


@pytest.fixture(scope="session")
def rutas_k8s(semana: str) -> ForkPaths:
    fork = Path(os.environ.get("FORK", "~/k8s/Fundamentos-Kubernetes")).expanduser()
    return ForkPaths(fork, semana)


@pytest.fixture(scope="session")
def evidencia_k8s(pytestconfig: pytest.Config, rutas_k8s: ForkPaths):
    """Carpeta de evidencia de la corrida, con entorno.txt y limpieza de namespaces kcqa-bdd-s0X-* antes y después."""
    carpeta: Path = pytestconfig._kcqa_evidencia
    carpeta.mkdir(parents=True, exist_ok=True)
    kubectl, helm = UseKubectl(), UseHelm()
    _limpiar_namespaces(kubectl, rutas_k8s.semana)
    _escribir_entorno_k8s(carpeta, rutas_k8s)
    yield carpeta
    _limpiar_namespaces(kubectl, rutas_k8s.semana)
    (carpeta / "limpieza.log").write_text(_sin_home("".join(kubectl.log + helm.log)), encoding="utf-8")


@pytest.fixture
def actor_k8s() -> Actor:
    return Actor("Cristian").who_can(UseKubectl(), UseHelm())


@pytest.fixture
def caso_k8s(request: pytest.FixtureRequest, actor_k8s: Actor, evidencia_k8s: Path, rutas_k8s: ForkPaths,
             tmp_path: Path):
    """El caso K8s en curso; al cerrar borra su namespace (si lo creó), guarda su bitácora y anota la fila."""
    actual = CasoK8s(tmp=tmp_path, semana=rutas_k8s.semana)
    request.node._kcqa_caso = actual
    yield actual
    kubectl = actor_k8s.ability_to(UseKubectl)
    if actual.namespace_creado:
        kubectl.run("delete", "ns", actual.namespace, "--ignore-not-found=true", "--wait=true", "--timeout=90s")
    if actual.reto:
        log = evidencia_k8s / actual.reto / f"{actual.caso}.log"
        log.parent.mkdir(parents=True, exist_ok=True)
        escenario = getattr(request.node, "_kcqa_escenario", request.node.name)
        helm = actor_k8s.ability_to(UseHelm)
        texto = f"# {escenario}\n# {actual.req_id}\n\n" + "".join(kubectl.log + helm.log)
        log.write_text(_sin_home(texto.replace(str(tmp_path), "$TMP")), encoding="utf-8")
        actual.evidencia = str(log.relative_to(QA_ROOT)) if log.is_relative_to(QA_ROOT) else _sin_home(str(log))
        request.config._kcqa_registro.append(actual.fila())


def _limpiar_namespaces(kubectl: UseKubectl, semana_actual: str) -> None:
    """Borra solo namespaces kcqa-bdd-s0X-* de ESTA semana; nunca toca el cluster ni otros namespaces."""
    prefijo = f"{PREFIJO}s{semana_actual}-"
    nombres = kubectl.run("get", "ns", "-o", "name", hide_stdout=True).stdout.split()
    propios = [n.split("/", 1)[1] for n in nombres if n.startswith(f"namespace/{prefijo}")]
    for ns in propios:
        kubectl.run("delete", "ns", ns, "--ignore-not-found=true", "--wait=true", "--timeout=90s")


def _escribir_entorno_k8s(carpeta: Path, rutas: ForkPaths) -> None:
    lineas = [
        f"fecha_corrida: {datetime.now().astimezone().isoformat(timespec='seconds')}",
        f"kubectl_cliente: {_salida('kubectl', 'version', '--client')}",
        f"kubectl_servidor: {_salida('kubectl', 'version')}",
        f"helm: {_salida('helm', 'version')}",
        f"kind_clusters: {_salida('kind', 'get', 'clusters')}",
        f"nodos: {_salida('kubectl', 'get', 'nodes', '--no-headers')}",
        f"python: {sys.version.split()[0]}",
        f"pytest: {version('pytest')}",
        f"pytest-bdd: {version('pytest-bdd')}",
        f"sistema: {platform.system()} {platform.release()}",
        f"fork: {rutas.fork}",
        f"fork_rama: {_salida('git', '-C', str(rutas.fork), 'branch', '--show-current')}",
        f"fork_commit: {_salida('git', '-C', str(rutas.fork), 'rev-parse', 'HEAD')}",
        f"prefijo_namespaces: {PREFIJO}s{rutas.semana}-* (solo se crean y se borran namespaces con este prefijo)",
    ]
    (carpeta / "entorno.txt").write_text(_sin_home("\n".join(lineas)) + "\n", encoding="utf-8")
