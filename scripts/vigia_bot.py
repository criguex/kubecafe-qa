#!/usr/bin/env python3
"""Vigía del bot del curso: mutantes del validador contra la línea base y etiquetas que exigen los workflows."""
import argparse
import glob
import json
import os
import re
import subprocess
import sys
import tempfile

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE = os.path.join(RAIZ, "evidencias", "validador", "mutantes-bot-corregido.json")
UPSTREAM = "edwinbermudez91/Fundamentos-Kubernetes"


def correr_mutantes(fork):
    with tempfile.TemporaryDirectory() as tmp:
        salida = os.path.join(tmp, "mutantes.json")
        subprocess.run(["node", os.path.join(RAIZ, "qa", "validador", "mutantes.cjs"), salida],
                       env={**os.environ, "FORK": fork}, check=True, stdout=subprocess.DEVNULL)
        with open(salida, encoding="utf-8") as f:
            return {c["id"]: c for c in json.load(f)["casos"]}


def etiquetas_pedidas(fork):
    pedidas = {}
    for ruta in glob.glob(os.path.join(fork, ".github", "ISSUE_TEMPLATE", "*")):
        with open(ruta, encoding="utf-8") as f:
            m = re.search(r"^labels:\s*\[(.*?)\]", f.read(), re.M)
        if m:
            for nombre in re.findall(r"[\"']([^\"']+)[\"']", m.group(1)):
                pedidas.setdefault(nombre, []).append(os.path.basename(ruta))
    criticas = {}
    for ruta in glob.glob(os.path.join(fork, ".github", "workflows", "*.yml")):
        with open(ruta, encoding="utf-8") as f:
            for nombre in re.findall(r"contains\(github\.event\.issue\.labels\.\*\.name,\s*'([^']+)'\)", f.read()):
                criticas.setdefault(nombre, []).append(os.path.basename(ruta))
    return pedidas, criticas


def etiquetas_existentes():
    r = subprocess.run(["gh", "api", f"repos/{UPSTREAM}/labels", "--paginate", "-q", ".[].name"],
                       capture_output=True, text=True, check=True)
    return set(r.stdout.split("\n")) - {""}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--fork", required=True, help="clon del repo del curso (upstream main)")
    ap.add_argument("--salida", help="archivo donde dejar el resumen en Markdown")
    args = ap.parse_args()
    fork = os.path.abspath(args.fork)

    with open(BASE, encoding="utf-8") as f:
        base = {c["id"]: c for c in json.load(f)["casos"]}
    actual = correr_mutantes(fork)
    cambios = [(i, base[i]["veredicto"], actual.get(i, {}).get("veredicto", "sin resultado"), base[i]["titulo"])
               for i in base if actual.get(i, {}).get("veredicto") != base[i]["veredicto"]]
    bien = sum(c["veredicto"] == "bot correcto" for c in actual.values())

    pedidas, criticas = etiquetas_pedidas(fork)
    existen = etiquetas_existentes()
    faltan_criticas = sorted(n for n in criticas if n not in existen)
    faltan_otras = sorted(n for n in pedidas if n not in existen and n not in criticas)

    lineas = [f"## Vigía del bot del curso",
              f"Mutantes del validador: **{bien} de {len(actual)}** bien calificados (línea base: "
              f"{sum(c['veredicto'] == 'bot correcto' for c in base.values())} de {len(base)}).", ""]
    if cambios:
        lineas += ["| Mutante | Línea base | Ahora | Qué prueba |", "|---|---|---|---|"]
        lineas += [f"| {i} | {a} | {b} | {t} |" for i, a, b, t in cambios]
        lineas.append("")
    for n in faltan_criticas:
        lineas.append(f"- **Falta la etiqueta `{n}`**, que exige {', '.join(criticas[n])}: el bot ignora esos issues.")
    for n in faltan_otras:
        lineas.append(f"- Falta la etiqueta `{n}` (la piden {', '.join(pedidas[n])}); no bloquea al bot.")
    texto = "\n".join(lineas)
    print(texto)
    if args.salida:
        with open(args.salida, "w", encoding="utf-8") as f:
            f.write(texto + "\n")
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as f:
            f.write(texto + "\n")
    sys.exit(1 if cambios or faltan_criticas else 0)


if __name__ == "__main__":
    main()
