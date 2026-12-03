"""Catálogo de operadores de mutación línea a línea para Dockerfiles y YAML de Kubernetes.

Cada operador mira las líneas de UN archivo y propone mutantes {id, archivo, linea, antes,
despues, operador}; "antes"/"despues" son el contenido de la línea SIN la sangría original
(bin/mutate_line_at.py la vuelve a poner), para que aplicar el mutante sea una sustitución de
una sola línea, igual que el resto del arnés. Nada aquí toca disco: solo lee el archivo y
devuelve candidatos. generar_mutantes_reto() ordena por (archivo, línea, operador) -- orden
que depende solo del contenido del archivo, nunca de azar ni de puntaje -- y recorta al tope.
"""
from __future__ import annotations

import re
from dataclasses import dataclass
from pathlib import Path

TOPE_MUTANTES_POR_RETO = 12  # evita que un reto con muchas líneas elegibles dispare el tiempo de CI; documentado en el reporte.

INSTRUCCIONES_DOCKER = {
    "FROM", "RUN", "CMD", "LABEL", "MAINTAINER", "EXPOSE", "ENV", "ADD", "COPY",
    "ENTRYPOINT", "VOLUME", "USER", "WORKDIR", "ARG", "ONBUILD", "STOPSIGNAL",
    "HEALTHCHECK", "SHELL",
}
INSTRUCCIONES_PROPIAS = {"USER", "CMD", "ENTRYPOINT"}  # tienen su propio operador; no se duplican en "borrar instrucción"

CLAVES_BORRABLES_K8S = {
    "name", "value", "valueFrom", "mountPath", "subPath", "key", "readOnly", "protocol",
    "initialDelaySeconds", "periodSeconds", "timeoutSeconds", "failureThreshold", "successThreshold",
}

_RE_PUERTO = re.compile(r"^(?P<pre>-\s+)?(?P<clave>containerPort|port|targetPort|nodePort|hostPort):\s*(?P<val>\d+)\s*$")
_RE_IMAGEN = re.compile(r"^(?P<pre>-\s+)?image:\s*(?P<val>\S+)\s*$")
_RE_RECURSO = re.compile(r'^(?P<clave>cpu|memory):\s*(?P<q1>["\']?)(?P<num>[0-9]+(?:\.[0-9]+)?)(?P<unidad>[A-Za-z]*)(?P<q2>["\']?)\s*$')
_RE_CLAVE_VALOR = re.compile(r"^(?P<pre>-\s+)?(?P<clave>[A-Za-z][A-Za-z0-9_]*):\s*(?P<val>\S.*)$")
_RE_PROBE_PATH = re.compile(r'^(?P<pre>-\s+)?path:\s*(?P<q1>["\']?)(?P<val>[^"\'\s]+)(?P<q2>["\']?)\s*$')
_RE_BOOLEANO = re.compile(r"^(?P<pre>-\s+)?(?P<clave>[A-Za-z][A-Za-z0-9_]*):\s*(?P<val>true|false)\s*$")
_RE_LABEL_ENTRADA = re.compile(r"^(?P<clave>[A-Za-z0-9_.\-/]+):\s*(?P<val>\S+)\s*$")


@dataclass(frozen=True)
class Mutante:
    """Un candidato a mutar: una sola línea de un archivo, antes y después, sin sangría."""

    archivo: str
    linea: int
    antes: str
    despues: str
    operador: str

    def como_dict(self, reto: str) -> dict:
        return {
            "id": f"{reto}:{self.archivo}:{self.linea}:{self.operador}",
            "archivo": self.archivo,
            "linea": self.linea,
            "antes": self.antes,
            "despues": self.despues,
            "operador": self.operador,
        }


def _lineas(ruta: Path) -> list[str]:
    return ruta.read_text(encoding="utf-8").split("\n")


def _es_continuacion_o_cabeza(lineas: list[str], i: int) -> bool:
    cabeza_continua = lineas[i].rstrip().endswith("\\")
    continuacion_previa = i > 0 and lineas[i - 1].rstrip().endswith("\\")
    return cabeza_continua or continuacion_previa


def _candidatos_dockerfile(ruta: Path, nombre: str) -> list[Mutante]:
    lineas = _lineas(ruta)
    candidatos: list[Mutante] = []
    for i, linea in enumerate(lineas):
        stripped = linea.strip()
        if not stripped or stripped.startswith("#"):
            continue
        partes = stripped.split(None, 1)
        instr = partes[0].upper()
        if instr not in INSTRUCCIONES_DOCKER:
            continue

        if instr == "EXPOSE":
            m = re.match(r"^EXPOSE\s+(\d+)(/\w+)?\s*$", stripped, re.IGNORECASE)
            if m:
                nuevo = f"EXPOSE {int(m.group(1)) + 1}{m.group(2) or ''}"
                candidatos.append(Mutante(nombre, i + 1, stripped, nuevo, "docker_cambiar_puerto_expose"))

        if instr == "USER":
            candidatos.append(Mutante(nombre, i + 1, stripped, "", "docker_quitar_user"))

        if instr in ("CMD", "ENTRYPOINT"):
            nuevo = _alterar_cmd(stripped, len(partes[1]) if len(partes) > 1 else 0, instr, partes[1] if len(partes) > 1 else "")
            if nuevo and nuevo != stripped:
                candidatos.append(Mutante(nombre, i + 1, stripped, nuevo, "docker_alterar_cmd_entrypoint"))

        if instr != "FROM" and instr not in INSTRUCCIONES_PROPIAS and not _es_continuacion_o_cabeza(lineas, i):
            candidatos.append(Mutante(nombre, i + 1, stripped, "", "docker_borrar_instruccion"))
    return candidatos


def _alterar_cmd(stripped: str, _largo: int, instr: str, resto: str) -> str | None:
    resto = resto.strip()
    if resto.startswith("["):
        elementos = re.findall(r'"(?:[^"\\]|\\.)*"', resto)
        if len(elementos) < 2:
            return None
        return f"{instr} [{elementos[0]}]"
    tokens = resto.split()
    if len(tokens) < 2:
        return None
    return f"{instr} {tokens[0]}"


def _candidatos_k8s_yaml(ruta: Path, nombre: str) -> list[Mutante]:
    lineas = _lineas(ruta)
    candidatos: list[Mutante] = []
    bloque_labels_indent: int | None = None
    for i, linea in enumerate(lineas):
        stripped = linea.strip()
        indent = len(linea) - len(linea.lstrip(" "))
        if not stripped or stripped.startswith("#"):
            continue

        if bloque_labels_indent is not None:
            if indent <= bloque_labels_indent:
                bloque_labels_indent = None
            else:
                m = _RE_LABEL_ENTRADA.match(stripped)
                if m and m.group("val") not in ("|", ">"):
                    candidatos.append(Mutante(nombre, i + 1, stripped, f"{m.group('clave')}: {m.group('val')}-mut",
                                               "k8s_cambiar_valor_label"))
        if stripped in ("labels:", "matchLabels:"):
            bloque_labels_indent = indent

        m = _RE_PUERTO.match(stripped)
        if m:
            nuevo = f"{m.group('pre') or ''}{m.group('clave')}: {int(m.group('val')) + 1}"
            candidatos.append(Mutante(nombre, i + 1, stripped, nuevo, "k8s_puerto_mas_uno"))

        m = _RE_IMAGEN.match(stripped)
        if m:
            nuevo = f"{m.group('pre') or ''}image: {m.group('val')}-mut"
            candidatos.append(Mutante(nombre, i + 1, stripped, nuevo, "k8s_sufijo_imagen"))

        m = _RE_RECURSO.match(stripped)
        if m:
            numero = float(m.group("num")) * 100
            numero_txt = str(int(numero)) if numero == int(numero) else str(numero)
            q = m.group("q1")
            nuevo = f"{m.group('clave')}: {q}{numero_txt}{m.group('unidad')}{q}"
            candidatos.append(Mutante(nombre, i + 1, stripped, nuevo, "k8s_recurso_x100"))

        m = _RE_PROBE_PATH.match(stripped)
        if m:
            q = m.group("q1")
            nuevo = f"{m.group('pre') or ''}path: {q}{m.group('val')}-mut{q}"
            candidatos.append(Mutante(nombre, i + 1, stripped, nuevo, "k8s_cambiar_ruta_probe"))

        m = _RE_BOOLEANO.match(stripped)
        if m:
            opuesto = "false" if m.group("val") == "true" else "true"
            nuevo = f"{m.group('pre') or ''}{m.group('clave')}: {opuesto}"
            candidatos.append(Mutante(nombre, i + 1, stripped, nuevo, "k8s_invertir_booleano"))

        m = _RE_CLAVE_VALOR.match(stripped)
        if m and m.group("clave") in CLAVES_BORRABLES_K8S:
            candidatos.append(Mutante(nombre, i + 1, stripped, "", "k8s_borrar_clave"))
    return candidatos


def generar_mutantes_archivo(ruta: Path, nombre: str) -> list[Mutante]:
    """Candidatos sin recortar de UN archivo; "nombre" es su identificador relativo (nunca una ruta absoluta)."""
    if nombre == "Dockerfile":
        return _candidatos_dockerfile(ruta, nombre)
    if nombre.endswith((".yaml", ".yml")):
        return _candidatos_k8s_yaml(ruta, nombre)
    return []


def generar_mutantes_reto(archivos: dict[str, Path], reto: str) -> list[dict]:
    """Candidatos de todos los archivos de un reto, recortados a TOPE_MUTANTES_POR_RETO.

    Selección determinista: se ordenan por (archivo, línea, operador) -- un orden que depende
    solo del contenido de los archivos -- y se toman los primeros del tope; nunca por puntaje.
    """
    candidatos: list[Mutante] = []
    for nombre, ruta in archivos.items():
        candidatos += generar_mutantes_archivo(ruta, nombre)
    candidatos.sort(key=lambda m: (m.archivo, m.linea, m.operador))
    return [m.como_dict(reto) for m in candidatos[:TOPE_MUTANTES_POR_RETO]]
