"""Piloto de mutación automática (semanas 00 y 01): cada caso aplica UN mutante de
tests/mutacion/operadores.py sobre una copia de la solución y corre el oráculo de ese reto
(tests/mutacion/oraculos.py). Un mutante muerto es lo esperado y pasa; uno sobreviviente se
registra pero NUNCA hace fallar el caso -- solo un error de evaluación falla el caso."""
from __future__ import annotations

import hashlib
import json
import os
import re
import subprocess
import sys
from datetime import datetime
from importlib.metadata import version
from pathlib import Path
from types import SimpleNamespace

import pytest

from mutacion import operadores, oraculos

RAIZ = Path(__file__).resolve().parent.parent
FORK = Path(os.environ.get("FORK", "~/k8s/Fundamentos-Kubernetes")).expanduser()
SEMANA = os.environ.get("KCQA_SEMANA", "00")

NOTAS_OPERADOR = {
    "docker_cambiar_puerto_expose": "EXPOSE es documentación; el oráculo golpea el puerto publicado por -p "
                                    "(fijo en el escenario), no el de EXPOSE -> candidato a equivalente.",
    "docker_borrar_instruccion": "depende de la instrucción borrada; revisar si cambia lo que el oráculo "
                                 "pregunta o si es irrelevante para él (p. ej. WORKDIR con COPY de ruta implícita).",
    "docker_quitar_user": "quita USER -> el proceso vuelve a correr como root; si sobrevive es una brecha real "
                          "del oráculo de ese reto (no mide el usuario).",
    "docker_alterar_cmd_entrypoint": "cambia los argumentos de CMD/ENTRYPOINT; revisar si el binario principal sigue siendo el mismo.",
    "k8s_puerto_mas_uno": "cambia un puerto declarado; si el oráculo de ese reto no golpea justo ese puerto, candidato a equivalente.",
    "k8s_sufijo_imagen": "la imagen con sufijo casi siempre no existe (ImagePullBackOff); si sobrevive, revisar la espera del oráculo.",
    "k8s_cambiar_valor_label": "cambia un valor de label; equivalente si ningún selector de ese reto depende de él.",
    "k8s_recurso_x100": "multiplica el recurso x100; si sobrevive, revisar si el clúster de CI tenía capacidad de sobra.",
    "k8s_borrar_clave": "borra una clave puntual (env/volumeMounts/probe); si sobrevive, el oráculo de ese reto no la mira.",
    "k8s_cambiar_ruta_probe": "cambia la ruta de un probe; solo mata mutantes en retos cuyo oráculo pregunte por ese probe.",
    "k8s_invertir_booleano": "invierte un booleano puntual; revisar cuál -- puede no tener aserción propia en ese reto.",
}


def _casos_semana_00() -> list[dict]:
    base = FORK / "aportes-comunidad" / "soluciones-retos" / "criguex" / "semana-00"
    casos = []
    for reto in oraculos.ORACULOS_SEMANA_00:
        dockerfile = base / reto / "Dockerfile"
        if not dockerfile.is_file():
            continue
        for mutante in operadores.generar_mutantes_reto({"Dockerfile": dockerfile}, reto):
            casos.append({"semana": "00", "reto": reto, "mutante": mutante, "origen": base / reto})
    return casos


def _casos_semana_01() -> list[dict]:
    base = FORK / "aportes-comunidad" / "soluciones-retos" / "criguex" / "semana-01"
    casos = []
    for reto in oraculos.ORACULOS_SEMANA_01:
        archivo = base / f"{reto}.yaml"
        if not archivo.is_file():
            continue
        for mutante in operadores.generar_mutantes_reto({archivo.name: archivo}, reto):
            casos.append({"semana": "01", "reto": reto, "mutante": mutante, "origen": archivo})
    return casos


CASOS_00 = _casos_semana_00()
CASOS_01 = _casos_semana_01()


def _salida(*argv: str) -> str:
    try:
        return subprocess.run(list(argv), capture_output=True, text=True, timeout=30).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return "no disponible"


def _escribir_entorno(carpeta: Path) -> None:
    lineas = [
        f"fecha_corrida: {datetime.now().astimezone().isoformat(timespec='seconds')}",
        f"semana: {SEMANA}",
        f"tope_mutantes_por_reto: {operadores.TOPE_MUTANTES_POR_RETO} (ver docstring de generar_mutantes_reto)",
        f"python: {sys.version.split()[0]}",
        f"pytest: {version('pytest')}",
        f"fork: {FORK}",
        f"fork_rama: {_salida('git', '-C', str(FORK), 'branch', '--show-current')}",
        f"fork_commit: {_salida('git', '-C', str(FORK), 'rev-parse', 'HEAD')}",
    ]
    (carpeta / "entorno.txt").write_text("\n".join(lineas) + "\n", encoding="utf-8")


def _escribir_triage(carpeta: Path, registro: list[dict]) -> None:
    sobrevivientes = [f for f in registro if f["veredicto"] == "sobrevive"]
    lineas = ["# Triage de mutantes sobrevivientes (borrador por operador; la clasificación final la hace un humano)", ""]
    if not sobrevivientes:
        lineas.append("Ningún mutante sobrevivió en esta corrida.")
    for f in sobrevivientes:
        nota = NOTAS_OPERADOR.get(f["operador"], "sin nota general para este operador; clasificar a mano.")
        lineas.append(f"- `{f['mutante']}` ({f['reto']}, {f['archivo']}:{f['linea']}): "
                      f"`{f['antes']}` -> `{f['despues']}`. {nota}")
    (carpeta / "triage.md").write_text("\n".join(lineas) + "\n", encoding="utf-8")


@pytest.fixture(scope="session")
def evidencia_mutacion():
    """Carpeta evidencias/mutacion/<semana>/<fecha>/ de esta corrida; escribe resultados.json y triage.md al cerrar."""
    destino = os.environ.get("KCQA_EVID_MUT")
    carpeta = Path(destino) if destino else RAIZ / "evidencias" / "mutacion" / SEMANA / f"{datetime.now():%Y%m%d-%H%M%S}"
    if not carpeta.is_absolute():
        carpeta = RAIZ / carpeta
    (carpeta / "logs").mkdir(parents=True, exist_ok=True)
    _escribir_entorno(carpeta)
    estado = SimpleNamespace(carpeta=carpeta, registro=[])
    yield estado
    (carpeta / "resultados.json").write_text(json.dumps(estado.registro, ensure_ascii=False, indent=2) + "\n",
                                              encoding="utf-8")
    _escribir_triage(carpeta, estado.registro)


def _etiqueta(mutante_id: str) -> str:
    base = re.sub(r"[^a-z0-9]+", "-", mutante_id.lower()).strip("-")[:20].strip("-")
    sufijo = hashlib.sha1(mutante_id.encode()).hexdigest()[:8]
    return f"{base}-{sufijo}"


def _ejecutar_caso(caso: dict, tmp_path: Path, evidencia) -> None:
    mutante = caso["mutante"]
    bitacora = [f"mutante: {mutante['id']}", f"operador: {mutante['operador']}",
                f"archivo: {mutante['archivo']} linea {mutante['linea']}",
                f"antes: {mutante['antes']!r}", f"despues: {mutante['despues']!r}"]
    veredicto, detalle = "error", ""
    try:
        sobrevive = oraculos.evaluar(caso["semana"], caso["reto"], mutante, caso["origen"], tmp_path / "mut",
                                     _etiqueta(mutante["id"]))
        veredicto = "sobrevive" if sobrevive else "muerto"
        bitacora.append(f"veredicto: {veredicto} (el oráculo de la positiva dio cumple={sobrevive})")
    except Exception as exc:  # cualquier fallo de evaluación es "error", nunca "muerto" en silencio
        detalle = f"{type(exc).__name__}: {exc}"
        bitacora.append(f"veredicto: error ({detalle})")
    finally:
        evidencia.registro.append({
            "semana": caso["semana"], "reto": caso["reto"], "mutante": mutante["id"], "operador": mutante["operador"],
            "archivo": mutante["archivo"], "linea": mutante["linea"], "antes": mutante["antes"],
            "despues": mutante["despues"], "veredicto": veredicto,
        })
        nombre = mutante["id"].replace(":", "_").replace("/", "_")
        (evidencia.carpeta / "logs" / f"{nombre}.log").write_text("\n".join(bitacora) + "\n", encoding="utf-8")
    if veredicto == "error":
        pytest.fail(f"mutante no evaluable (se reporta como error, no como muerto): {detalle}")


@pytest.mark.mutacion
@pytest.mark.mutacion_semana_00
@pytest.mark.parametrize("caso", CASOS_00, ids=[c["mutante"]["id"] for c in CASOS_00])
def test_mutacion_semana_00(caso, tmp_path, evidencia_mutacion):
    _ejecutar_caso(caso, tmp_path, evidencia_mutacion)


@pytest.mark.mutacion
@pytest.mark.mutacion_semana_01
@pytest.mark.parametrize("caso", CASOS_01, ids=[c["mutante"]["id"] for c in CASOS_01])
def test_mutacion_semana_01(caso, tmp_path, evidencia_mutacion):
    _ejecutar_caso(caso, tmp_path, evidencia_mutacion)
