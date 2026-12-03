#!/usr/bin/env python3
"""
Utilidad del arnes QA semana-05: muta UNA linea exacta de un archivo YAML por numero de
linea (1-based), verificando primero que el contenido (tras strip()) coincide exactamente
con lo esperado. Si no coincide, termina con exit 1 y NO toca el archivo: mejor fallar
fuerte que mutar en silencio el lugar equivocado (por ejemplo un comentario que contenga
por casualidad el mismo texto).

Uso: mutate_line_at.py <archivo> <numero_de_linea> <linea_esperada_stripped> <linea_nueva_sin_indent>

La indentacion original de la linea se preserva; solo se reemplaza el contenido.
"""
import sys

if len(sys.argv) != 5:
    print("uso: mutate_line_at.py <archivo> <lineno> <linea_esperada> <linea_nueva>", file=sys.stderr)
    sys.exit(2)

path, lineno_s, expected, nueva = sys.argv[1:5]
lineno = int(lineno_s)

with open(path, encoding="utf-8") as f:
    lines = f.read().split("\n")

if lineno < 1 or lineno > len(lines):
    print(f"ERROR: numero de linea fuera de rango: {lineno} (archivo tiene {len(lines)} lineas)", file=sys.stderr)
    sys.exit(1)

original = lines[lineno - 1]
if original.strip() != expected:
    print(f"ERROR: la linea {lineno} de {path} no coincide con lo esperado.", file=sys.stderr)
    print(f"  esperado: {expected!r}", file=sys.stderr)
    print(f"  obtenido: {original.strip()!r}", file=sys.stderr)
    sys.exit(1)

indent = original[: len(original) - len(original.lstrip())]
lines[lineno - 1] = indent + nueva

with open(path, "w", encoding="utf-8") as f:
    f.write("\n".join(lines))

print(f"mutacion aplicada en {path}:{lineno}: {expected!r} -> {nueva!r}")
