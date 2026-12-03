"""Oráculo de mutación por reto: para semanas 00 y 01, exactamente la aserción del escenario
@positiva de ese reto (misma pregunta, mismo umbral, misma espera), reutilizando Screenplay y
los predicados ya extraídos en tests/steps/semana_0X.py -- nunca una aserción nueva ni más floja."""
from __future__ import annotations

import subprocess
import sys
import time
from pathlib import Path
import shutil

from screenplay import (ApplyManifest, Actor, BuildImage, ContainerRunning, CreateNamespace, FileReadable,
                        HttpBody, HttpStatus, PodPhase, PodRestartCount, RunContainer, TaskFailed, UseDocker, UseKubectl,
                        UserId)
from steps.semana_00 import (cumple_archivo_ausente, cumple_archivo_presente, cumple_contenedor_vivo, cumple_http,
                              cumple_pagina_contiene, cumple_usuario_no_root)
from steps.semana_01 import cumple_mediciones_estables, cumple_mediciones_running

MUTATE_LINE_AT = Path(__file__).resolve().parents[2] / "bin" / "mutate_line_at.py"


class OraculoError(RuntimeError):
    """El mutante no se pudo evaluar (fallo ajeno a la mutación misma); nunca se cuenta como "muerto"."""


def aplicar_mutante(origen: Path, destino: Path, mutante: dict) -> Path:
    """Copia origen (archivo o carpeta) a destino y aplica EXACTAMENTE un cambio de línea con
    bin/mutate_line_at.py; devuelve la carpeta (semana 00) o el archivo (semana 01) ya mutado."""
    if origen.is_dir():
        shutil.copytree(origen, destino)
        objetivo = destino / mutante["archivo"]
    else:
        destino.mkdir(parents=True, exist_ok=True)
        objetivo = destino / origen.name
        shutil.copy2(origen, objetivo)
    resultado = subprocess.run(
        [sys.executable, str(MUTATE_LINE_AT), str(objetivo), str(mutante["linea"]), mutante["antes"], mutante["despues"]],
        capture_output=True, text=True,
    )
    if resultado.returncode != 0:
        raise OraculoError(f"no se pudo aplicar el mutante {mutante['id']}: {resultado.stderr.strip()}")
    return destino if origen.is_dir() else objetivo


def _actor_docker() -> Actor:
    return Actor("mutacion").who_can(UseDocker())


def _oraculo_http(contexto: Path, etiqueta: str, host_port: int, container_port: int, espera: int) -> bool:
    actor = _actor_docker()
    docker = actor.ability_to(UseDocker)
    imagen, contenedor = f"{etiqueta}-img", f"{etiqueta}-run"
    try:
        actor.attempts_to(BuildImage(imagen, contexto))
    except TaskFailed as exc:
        raise OraculoError(str(exc)) from exc
    try:
        actor.attempts_to(RunContainer(contenedor, imagen, host_port, container_port))
        time.sleep(espera)
        codigo = actor.asks_for(HttpStatus(f"http://localhost:{host_port}"))
        return cumple_http(codigo, "200")
    finally:
        docker.run("docker", "rm", "-f", contenedor)
        docker.run("docker", "rmi", "-f", imagen)


def oraculo_00_01(contexto: Path, etiqueta: str) -> bool:
    """Reto 01: build, correr 18101->80, esperar 3s, sigue corriendo, HTTP 200 y sirve el index.html del reto."""
    actor = _actor_docker()
    docker = actor.ability_to(UseDocker)
    imagen, contenedor = f"{etiqueta}-img", f"{etiqueta}-run"
    try:
        actor.attempts_to(BuildImage(imagen, contexto))
    except TaskFailed as exc:
        raise OraculoError(str(exc)) from exc
    try:
        actor.attempts_to(RunContainer(contenedor, imagen, 18101, 80))
        time.sleep(3)
        corriendo = actor.asks_for(ContainerRunning(contenedor))
        codigo = actor.asks_for(HttpStatus("http://localhost:18101"))
        cuerpo = actor.asks_for(HttpBody("http://localhost:18101"))
        return (cumple_contenedor_vivo(corriendo) and cumple_http(codigo, "200")
                and cumple_pagina_contiene(cuerpo, "lograste mantener con vida el contenedor"))
    finally:
        docker.run("docker", "rm", "-f", contenedor)
        docker.run("docker", "rmi", "-f", imagen)


def oraculo_00_02(contexto: Path, etiqueta: str) -> bool:
    """Reto 02: build, correr 18102->8080, esperar 2s, HTTP 200."""
    return _oraculo_http(contexto, etiqueta, 18102, 8080, 2)


def oraculo_00_03(contexto: Path, etiqueta: str) -> bool:
    """Reto 03: build, preguntar el uid (no root), correr 18103->8080, esperar 2s y la app lo confirma."""
    actor = _actor_docker()
    docker = actor.ability_to(UseDocker)
    imagen, contenedor = f"{etiqueta}-img", f"{etiqueta}-run"
    try:
        actor.attempts_to(BuildImage(imagen, contexto))
    except TaskFailed as exc:
        raise OraculoError(str(exc)) from exc
    try:
        uid = actor.asks_for(UserId(imagen))
        actor.attempts_to(RunContainer(contenedor, imagen, 18103, 8080))
        time.sleep(2)
        cuerpo = actor.asks_for(HttpBody("http://localhost:18103"))
        return cumple_usuario_no_root(uid) and cumple_pagina_contiene(
            cuerpo, "EXCELENTE: El contenedor corre con un usuario sin privilegios")
    finally:
        docker.run("docker", "rm", "-f", contenedor)
        docker.run("docker", "rmi", "-f", imagen)


def oraculo_00_04(contexto: Path, etiqueta: str) -> bool:
    """Reto 04: build, .env no debe existir dentro de la imagen y app.py sí."""
    actor = _actor_docker()
    docker = actor.ability_to(UseDocker)
    imagen = f"{etiqueta}-img"
    try:
        actor.attempts_to(BuildImage(imagen, contexto))
    except TaskFailed as exc:
        raise OraculoError(str(exc)) from exc
    try:
        salida = actor.asks_for(FileReadable(imagen, ".env"))
        copiado = actor.asks_for(FileReadable(imagen, "app.py"))
        return cumple_archivo_ausente(salida) and cumple_archivo_presente(copiado)
    finally:
        docker.run("docker", "rmi", "-f", imagen)


def oraculo_00_05(contexto: Path, etiqueta: str) -> bool:
    """Reto 05: build, correr 18105->8080, esperar 2s, HTTP 200."""
    return _oraculo_http(contexto, etiqueta, 18105, 8080, 2)


def _medir(actor: Actor, namespace: str, pod: str) -> tuple[str, str]:
    fase = actor.asks_for(PodPhase(namespace, pod))
    reinicios = actor.asks_for(PodRestartCount(namespace, pod))
    return fase, reinicios


def _namespace_unico(etiqueta: str) -> str:
    return f"kcqa-mut-{etiqueta}"[:63].rstrip("-")


def _oraculo_pod(contexto: Path, etiqueta: str, pod: str, espera1: int, espera2: int, predicado) -> bool:
    actor = Actor("mutacion").who_can(UseKubectl())
    kubectl = actor.ability_to(UseKubectl)
    ns = _namespace_unico(etiqueta)
    try:
        actor.attempts_to(CreateNamespace(ns))
    except TaskFailed as exc:
        raise OraculoError(str(exc)) from exc
    try:
        actor.attempts_to(ApplyManifest(contexto, ns))
        time.sleep(espera1)
        m1 = _medir(actor, ns, pod)
        time.sleep(espera2)
        m2 = _medir(actor, ns, pod)
        return predicado([m1, m2])
    finally:
        kubectl.run("delete", "ns", ns, "--ignore-not-found=true", "--wait=false")


def oraculo_01_01(contexto: Path, etiqueta: str) -> bool:
    """Reto 01: aplicar, medir a los 10s y a los 30s, Running con 0 reinicios en ambas."""
    return _oraculo_pod(contexto, etiqueta, "reto-01-imagen", 10, 20, cumple_mediciones_estables)


def oraculo_01_02(contexto: Path, etiqueta: str) -> bool:
    """Reto 02: aplicar, medir a los 5s y a los 25s, Running con 0 reinicios en ambas."""
    return _oraculo_pod(contexto, etiqueta, "reto-02-crash", 5, 20, cumple_mediciones_estables)


def oraculo_01_03(contexto: Path, etiqueta: str) -> bool:
    """Reto 03: aplicar, medir a los 10s y a los 30s, Running en ambas (sin exigir 0 reinicios)."""
    return _oraculo_pod(contexto, etiqueta, "reto-03-exigente", 10, 20, cumple_mediciones_running)


def oraculo_01_04(contexto: Path, etiqueta: str) -> bool:
    """Reto 04: aplicar, medir a los 10s y a los 30s, Running en ambas (sin exigir 0 reinicios)."""
    return _oraculo_pod(contexto, etiqueta, "reto-04-sintaxis", 10, 20, cumple_mediciones_running)


ORACULOS_SEMANA_00 = {
    "01-dockerfile-roto": oraculo_00_01,
    "02-variable-entorno-faltante": oraculo_00_02,
    "03-contenedor-como-root": oraculo_00_03,
    "04-dockerignore-y-archivos-secretos": oraculo_00_04,
    "05-puerto-y-host-desalineado": oraculo_00_05,
}
ORACULOS_SEMANA_01 = {
    "01-pod-con-errores": oraculo_01_01,
    "02-pod-crashloop": oraculo_01_02,
    "03-pod-pendiente-infinito": oraculo_01_03,
    "04-pod-yaml-molesto": oraculo_01_04,
}


def evaluar(semana: str, reto: str, mutante: dict, origen: Path, destino: Path, etiqueta: str) -> bool:
    """Aplica un mutante sobre una copia y corre el oráculo del reto; True = el requisito se
    sigue cumpliendo (mutante sobrevive), False = deja de cumplirse (mutante muerto)."""
    registro = ORACULOS_SEMANA_00 if semana == "00" else ORACULOS_SEMANA_01
    contexto = aplicar_mutante(origen, destino, mutante)
    return registro[reto](contexto, etiqueta)
