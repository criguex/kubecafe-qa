#!/usr/bin/env python3
"""
Utilidad del arnes QA semana-00: muta UNA linea exacta de un archivo (Dockerfile o
app.py), por coincidencia exacta tras strip(), para reintroducir un defecto puntual sin
tocar comentarios ni otras lineas que por casualidad contengan el mismo texto como prosa.

Uso: mutate_line.py <archivo> <linea_objetivo> <linea_comentario_nueva> <linea_reemplazo>

Si la linea objetivo no aparece (coincidencia exacta de una sola linea completa), termina
con exit 1 y NO toca el archivo: mejor fallar fuerte que mutar en silencio el lugar
equivocado (o no mutar nada y dar un falso "mutante muerto").
"""
import sys

if len(sys.argv) != 5:
    print("uso: mutate_line.py <archivo> <linea_objetivo> <linea_comentario> <linea_reemplazo>", file=sys.stderr)
    sys.exit(2)

path, target, comentario, nueva_linea = sys.argv[1:5]

with open(path, encoding="utf-8") as f:
    lines = f.read().split("\n")

out = []
replaced = False
for line in lines:
    if (not replaced) and line.strip() == target:
        out.append(comentario)
        out.append(nueva_linea)
        replaced = True
    else:
        out.append(line)

if not replaced:
    print(f"ERROR: no se encontro la linea objetivo exacta {target!r} en {path}", file=sys.stderr)
    sys.exit(1)

with open(path, "w", encoding="utf-8") as f:
    f.write("\n".join(out))

print(f"mutacion aplicada en {path}: {target!r} -> {nueva_linea!r}")
