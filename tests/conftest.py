"""Fixtures de la semana 00: rutas del fork, actor, caso en curso, limpieza y evidencia."""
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

from screenplay import Actor, UseDocker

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
