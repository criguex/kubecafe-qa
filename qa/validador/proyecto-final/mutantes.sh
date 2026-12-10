#!/usr/bin/env bash
# Mutantes contra proyecto-final/scripts/verificar-proyecto-final.sh del curso.
# Reproduce los casos M1 a M8 del informe (docs/validador/informe-proyecto-final.md).
# Requiere: un checkout de edwinbermudez91/Fundamentos-Kubernetes (fork) con el usuario FK_REPO,
# y PyYAML disponible para el python3 del PATH (el propio validador lo exige).
set -euo pipefail

FK_REPO="${1:-$HOME/Projects/Fundamentos-Kubernetes}"
USER_GH="${2:-criguex}"
VALIDATOR="$FK_REPO/proyecto-final/scripts/verificar-proyecto-final.sh"
SRC_DIR="$FK_REPO/aportes-comunidad/soluciones-retos/$USER_GH/proyecto-final"
WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

if [[ ! -x "$VALIDATOR" ]]; then
  echo "❌ No se encuentra $VALIDATOR (pasa la ruta del fork como primer argumento)"; exit 1
fi
if [[ ! -d "$SRC_DIR" ]]; then
  echo "❌ No se encuentra $SRC_DIR (pasa el usuario correcto como segundo argumento)"; exit 1
fi

run_case () {
  local name="$1" expect="$2" dir="$3"
  echo "=========== $name (se espera: $expect) ==========="
  set +e
  OUT=$("$VALIDATOR" "$USER_GH" "$dir" 2>&1)
  CODE=$?
  set -e
  echo "$OUT" | tail -5
  if [[ "$expect" == "FAIL" && "$CODE" -ne 0 ]]; then
    echo "RESULTADO: PASS (el validador rechazó como debía, exit=$CODE)"
  elif [[ "$expect" == "FAIL" && "$CODE" -eq 0 ]]; then
    echo "RESULTADO: ⚠️ FALSO POSITIVO CONFIRMADO (el validador dijo OK con exit=0, pero el mutante está roto)"
  elif [[ "$expect" == "OK" && "$CODE" -eq 0 ]]; then
    echo "RESULTADO: PASS (el validador aceptó un caso válido, exit=0)"
  else
    echo "RESULTADO: ⚠️ FALSO NEGATIVO (el validador rechazó un caso válido, exit=$CODE)"
  fi
  echo ""
}

# M1: bitacora.md vacía -> el validador solo comprueba que el archivo EXISTA, nunca su contenido.
cp -r "$SRC_DIR" "$WORKDIR/M1-bitacora-vacia"
: > "$WORKDIR/M1-bitacora-vacia/bitacora.md"
run_case "M1-bitacora-vacia" FAIL "$WORKDIR/M1-bitacora-vacia"

# M2: evidencias/ sin ninguna captura -> Misión 6 exige 2 capturas obligatorias, el validador solo avisa (⚠️), no falla.
cp -r "$SRC_DIR" "$WORKDIR/M2-sin-evidencias"
rm -f "$WORKDIR/M2-sin-evidencias/evidencias/"*.png "$WORKDIR/M2-sin-evidencias/evidencias/"*.jpg 2>/dev/null || true
run_case "M2-sin-evidencias" FAIL "$WORKDIR/M2-sin-evidencias"

# M3: las 4 respuestas de arquitectura siguen en "..." -> mismo problema, solo aviso.
# Se inyecta el placeholder explícitamente: no depende de que la entrega real aún esté sin responder.
cp -r "$SRC_DIR" "$WORKDIR/M3-respuestas-sin-llenar"
python3 - "$WORKDIR/M3-respuestas-sin-llenar/README.md" <<'PYEOF'
import re, sys
p = sys.argv[1]
txt = open(p).read()
txt = re.sub(r'- \*Tu respuesta:\*.*', '- *Tu respuesta:* ...', txt)
open(p, "w").write(txt)
PYEOF
run_case "M3-respuestas-sin-llenar" FAIL "$WORKDIR/M3-respuestas-sin-llenar"

# M4: argocd-application.yaml apunta a OTRO repo cuyo dueño contiene el username como subcadena
# (p.ej. "noescriguexreal"), no al fork real del participante. El chequeo usa `in` (substring), no
# una comparación exacta de owner (`github.com/<user>/`), así que lo aprueba igual.
cp -r "$SRC_DIR" "$WORKDIR/M4-repourl-ajeno"
python3 - "$WORKDIR/M4-repourl-ajeno/argocd-application.yaml" "$USER_GH" <<'PYEOF'
import sys
p, user = sys.argv[1], sys.argv[2]
txt = open(p).read()
txt = txt.replace(f"github.com/{user}/Fundamentos-Kubernetes.git",
                   f"github.com/noes{user}real/Fundamentos-Kubernetes.git")
open(p, "w").write(txt)
PYEOF
run_case "M4-repourl-ajeno" FAIL "$WORKDIR/M4-repourl-ajeno"

# M5 (control negativo): sin participant.ownerGithub, el validador SÍ debe fallar.
# Confirma que el arnés no está roto y que un caso realmente inválido no pasa por accidente.
cp -r "$SRC_DIR" "$WORKDIR/M5-falta-ownergithub"
python3 - "$WORKDIR/M5-falta-ownergithub/mi-sucursal.yaml" <<'PYEOF'
import re, sys
p = sys.argv[1]
txt = open(p).read()
txt = re.sub(r'^\s*ownerGithub:.*$', '', txt, flags=re.M)
open(p, "w").write(txt)
PYEOF
run_case "M5-falta-ownergithub (control negativo)" FAIL "$WORKDIR/M5-falta-ownergithub"

# M6: la bitácora es la plantilla proyecto-final/bitacora.md sin llenar (existe, tiene contenido, pero ningún campo está respondido).
cp -r "$SRC_DIR" "$WORKDIR/M6-bitacora-plantilla"
cp "$FK_REPO/proyecto-final/bitacora.md" "$WORKDIR/M6-bitacora-plantilla/bitacora.md"
run_case "M6-bitacora-plantilla-sin-llenar" FAIL "$WORKDIR/M6-bitacora-plantilla"

# M7: un solo campo de plantilla sin ':' antes del marcador (- *Observación:* `...`) en una bitácora por lo demás real.
cp -r "$SRC_DIR" "$WORKDIR/M7-campo-sin-llenar"
printf '\n- *Observación:* `...`\n' >> "$WORKDIR/M7-campo-sin-llenar/bitacora.md"
run_case "M7-un-campo-de-plantilla-sin-llenar" FAIL "$WORKDIR/M7-campo-sin-llenar"

# M8 (control positivo): una respuesta real escrita en la línea siguiente a *Tu respuesta:* es válida y tiene que PASAR.
cp -r "$SRC_DIR" "$WORKDIR/M8-respuesta-en-linea-siguiente"
python3 - "$WORKDIR/M8-respuesta-en-linea-siguiente/README.md" <<'PYEOF'
import re, sys
p = sys.argv[1]
txt = open(p, encoding="utf-8").read()
txt = re.sub(r"(\*Tu respuesta:\*) (.+)", r"\1\n     \2", txt, count=1)
open(p, "w", encoding="utf-8").write(txt)
PYEOF
run_case "M8-respuesta-en-linea-siguiente (control positivo)" OK "$WORKDIR/M8-respuesta-en-linea-siguiente"
