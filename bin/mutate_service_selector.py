#!/usr/bin/env python3
"""
Variante de mutate_line.py para el reto 01 de semana-03.

mutate_line.py reemplaza la PRIMERA linea que coincide exactamente (tras strip()) con el
texto objetivo. En 01-service-selector-roto.yaml (corregido) la linea "app: kubecafe-barra"
aparece 4 veces (metadata.labels del Deployment, spec.selector.matchLabels, el label del
Pod template, y el selector del Service): mutar la primera ocurrencia mutaria una etiqueta
cosmetica del Deployment, no el selector real del Service, y el mutante NO reproduciria el
defecto original (Endpoints: <none>).

Por eso esta variante solo muta la linea objetivo DESPUES de ver un marcador de contexto
("name: barra-svc", el metadata.name del Service), para apuntar sin ambiguedad al selector
del Service. No toca comentarios ni ninguna otra linea.

Uso: mutate_service_selector.py <archivo> <marcador_contexto> <linea_objetivo>
     <linea_comentario> <linea_reemplazo>
"""
import sys

if len(sys.argv) != 6:
    print("uso: mutate_service_selector.py <archivo> <marcador> <linea_objetivo> <comentario> <reemplazo>", file=sys.stderr)
    sys.exit(2)

path, marker, target, comentario, nueva_linea = sys.argv[1:6]

with open(path, encoding="utf-8") as f:
    lines = f.read().split("\n")

out = []
seen_marker = False
replaced = False
for line in lines:
    if (not seen_marker) and line.strip() == marker:
        seen_marker = True
    if seen_marker and (not replaced) and line.strip() == target:
        out.append(comentario)
        out.append(nueva_linea)
        replaced = True
    else:
        out.append(line)

if not seen_marker:
    print(f"ERROR: no se encontro el marcador de contexto {marker!r} en {path}", file=sys.stderr)
    sys.exit(1)
if not replaced:
    print(f"ERROR: no se encontro la linea objetivo {target!r} despues del marcador en {path}", file=sys.stderr)
    sys.exit(1)

with open(path, "w", encoding="utf-8") as f:
    f.write("\n".join(out))

print(f"mutacion aplicada en {path}: tras {marker!r} -> {target!r} => {nueva_linea!r}")
