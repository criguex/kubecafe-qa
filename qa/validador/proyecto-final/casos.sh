#!/usr/bin/env bash
# Casos extra contra el validador arreglado: positivas, negativas y los dos huecos encontrados en la revisión.
set -uo pipefail
WT="$1"
V="$WT/proyecto-final/scripts/verificar-proyecto-final.sh"
REAL="$WT/aportes-comunidad/soluciones-retos/criguex/proyecto-final"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
pass=0; fail=0

caso () {  # nombre, esperado (PASA|FALLA), dir, [--borrador]
  local n="$1" e="$2" d="$3" flag="${4:-}"
  if [[ -n "$flag" ]]; then out=$("$V" "$flag" criguex "$d" 2>&1); c=$?; else out=$("$V" criguex "$d" 2>&1); c=$?; fi
  if { [[ "$e" == PASA && $c -eq 0 ]] || [[ "$e" == FALLA && $c -ne 0 ]]; }; then r=OK; pass=$((pass+1)); else r=MAL; fail=$((fail+1)); fi
  printf '%-4s %-62s esperado=%-5s exit=%s\n' "$r" "$n" "$e" "$c"
  [[ "$r" == MAL ]] && echo "$out" | tail -4 | sed 's/^/       /'
}
copia () { rm -rf "${T:?}/$1"; cp -R "$REAL" "$T/$1"; echo "$T/$1"; }

caso "entrega real de criguex (modo entrega)" PASA "$REAL"

d=$(copia tpl); cp "$WT/proyecto-final/bitacora.md" "$d/bitacora.md"
caso "bitácora = plantilla sin llenar (entrega)" FALLA "$d"
caso "bitácora = plantilla sin llenar (--borrador)" PASA "$d" --borrador

d=$(copia obs); printf '\n- *Observación:* `...`\n' >> "$d/bitacora.md"
caso "un campo de plantilla sin ':' antes del marcador queda pendiente" FALLA "$d"

d=$(copia argo); printf '\n- **Prueba A (`Auto-Sync` desde tu Fork):** `...`\n' >> "$d/bitacora.md"
caso "campo con negrita antes del marcador queda pendiente" FALLA "$d"

d=$(copia multi)
python3 - "$d/README.md" <<'EOF'
import sys,re
p=sys.argv[1]; t=open(p,encoding="utf-8").read()
t=re.sub(r"(\*Tu respuesta:\*) (.+)", r"\1\n     \2", t, count=1)
open(p,"w",encoding="utf-8").write(t)
EOF
caso "respuesta escrita en la línea siguiente es válida" PASA "$d"

d=$(copia una)
python3 - "$d/README.md" <<'EOF'
import sys,re
p=sys.argv[1]; t=open(p,encoding="utf-8").read()
t=re.sub(r"(\*Tu respuesta:\*) .+", r"\1 ...", t, count=1)
open(p,"w",encoding="utf-8").write(t)
EOF
caso "una sola respuesta en '...'" FALLA "$d"

d=$(copia ultima)
python3 - "$d/README.md" <<'EOF'
import sys,re
p=sys.argv[1]; t=open(p,encoding="utf-8").read()
partes=t.split("*Tu respuesta:*")
partes[-1]=re.sub(r"^.*", "", partes[-1], count=1)
open(p,"w",encoding="utf-8").write("*Tu respuesta:*".join(partes))
EOF
caso "última respuesta vacía antes de '## Evidencias'" FALLA "$d"

d=$(copia sello); rm -f "$d"/evidencias/sello-capitan-k8s.*
caso "falta solo la captura del sello" FALLA "$d"

d=$(copia ssh); python3 - "$d/argocd-application.yaml" 'https://github.com/criguex/' 'git@github.com:criguex/' <<'EOF'
import sys
p,a,b=sys.argv[1:]
t=open(p,encoding="utf-8").read().replace(a,b)
open(p,"w",encoding="utf-8").write(t)
EOF
caso "repoURL por SSH del propio Fork es válido" PASA "$d"

d=$(copia mayus); python3 - "$d/argocd-application.yaml" 'github.com/criguex/' 'github.com/Criguex/' <<'EOF'
import sys
p,a,b=sys.argv[1:]
t=open(p,encoding="utf-8").read().replace(a,b)
open(p,"w",encoding="utf-8").write(t)
EOF
caso "repoURL con mayúsculas en el dueño es válido" PASA "$d"

d=$(copia sub); python3 - "$d/argocd-application.yaml" 'github.com/criguex/' 'github.com/criguex-otro/' <<'EOF'
import sys
p,a,b=sys.argv[1:]
t=open(p,encoding="utf-8").read().replace(a,b)
open(p,"w",encoding="utf-8").write(t)
EOF
caso "repoURL de 'criguex-otro' (prefijo) se rechaza" FALLA "$d"

echo "---- $pass OK, $fail MAL"
[[ $fail -eq 0 ]]
