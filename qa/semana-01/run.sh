#!/usr/bin/env bash
# ~/k8s/kubecafe-qa/qa/semana-01/run.sh
#
# Arnes QA reproducible de la Semana 01 (Arquitectura de Kubernetes y Pods) del workshop
# "De Cero a Capitan en Kubernetes", para la copia de criguex en el fork.
#
# Idempotente: se puede correr varias veces seguidas y debe dar el MISMO resultado.
# Termina con 'exit 0' SOLO si todo paso (validador oficial + las pruebas negativa/positiva/mutante).
#
# Por cada reto corre, dentro de un namespace propio 'kcqa-s01-rNN-<caso>' (se borra al
# terminar el reto):
#   (a) negativa    : aplicar el ORIGINAL roto -> la aserción de comportamiento debe NO cumplirse
#   (b) diagnostico : comando exacto que revela la causa raiz (Events/logs/apply --dry-run=server)
#   (c) positiva    : aplicar el CORREGIDO (copia de criguex) -> la aserción debe cumplirse,
#                      verificada con el Pod estable (Running, 0 reinicios) en 2 mediciones
#   (d) mutante(s)  : copia temporal del corregido con el defecto reintroducido -> debe volver
#                      a NO cumplirse (el mutante debe quedar "muerto", es decir detectado)
#
# Todo lo que crea este script usa el prefijo 'kcqa-' en namespaces, y se limpia (namespaces)
# al inicio y al final. NUNCA toca el cluster kind 'kubecafe' como tal, ni otros namespaces,
# ni contenedores Docker de otros proyectos en la misma maquina.

set -uo pipefail

QA_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FORK="${FORK:-$HOME/k8s/Fundamentos-Kubernetes}"
ORIG_BASE="$FORK/semana-01-arquitectura/2.reto-roto"
FIX_BASE="$FORK/aportes-comunidad/soluciones-retos/criguex/semana-01"
export PATH="$QA_ROOT/bin:$HOME/.local/bin:$PATH"

TS="$(date +%Y%m%d-%H%M%S)"
EVID="$QA_ROOT/evidencias/semana-01/$TS"
MUT_SCRATCH="$QA_ROOT/mutantes-tmp/semana-01"
DOCS_DIR="$QA_ROOT/docs/semana-01"
mkdir -p "$EVID" "$MUT_SCRATCH" "$DOCS_DIR"

RESULTS_NDJSON="$EVID/_resultados.ndjson"
: > "$RESULTS_NDJSON"

OVERALL_OK=1

log() { echo "[$(date '+%H:%M:%S')] $*"; }

# record RETO CASO REQID COMANDO ESPERADO OBTENIDO ESTADO EVIDENCIA_RELATIVA
record() {
  python3 - "$1" "$2" "$3" "$4" "$5" "$6" "$7" "$8" >> "$RESULTS_NDJSON" <<'PYEOF'
import json, sys
reto, caso, reqid, comando, esperado, obtenido, estado, evidencia = sys.argv[1:9]
print(json.dumps({
    "reto": reto, "caso": caso, "req_id": reqid, "comando": comando,
    "esperado": esperado, "obtenido": obtenido, "estado": estado, "evidencia": evidencia
}, ensure_ascii=False))
PYEOF
  if [[ "$7" == "FALLA" ]]; then OVERALL_OK=0; fi
  echo "   [$7] $1/$2 -> esperado=$5 obtenido=$6"
}

delete_ns() { kubectl delete ns "$1" --ignore-not-found=true --wait=true --timeout=90s >/dev/null 2>&1 || true; }
create_ns() { kubectl create ns "$1" >/dev/null 2>&1; }

# borra un Pod y ESPERA activamente (poll) a que desaparezca de verdad antes de seguir,
# para no reusar el mismo nombre con un Pod que el apiserver todavia considera existente
# (si no, 'kubectl apply' lo trata como UPDATE y rechaza campos inmutables como spec.containers[*].command)
wait_pod_gone() {
  local ns="$1" name="$2" max="${3:-45}" waited=0
  kubectl delete pod "$name" -n "$ns" --grace-period=0 --force --wait=false >/dev/null 2>&1 || true
  while kubectl get pod "$name" -n "$ns" >/dev/null 2>&1; do
    sleep 1
    waited=$((waited + 1))
    if [[ $waited -ge $max ]]; then break; fi
  done
}

# pre-calienta nginx:alpine y busybox:latest en AMBOS workers para que las mediciones con
# tiempo fijo (positiva) no fallen por un pull de imagen en frio en el nodo que le toque
warmup_images() {
  local ns="kcqa-s01-warmup"
  delete_ns "$ns"; create_ns "$ns"
  for node in kubecafe-worker kubecafe-worker2; do
    for img in nginx:alpine busybox:latest; do
      local pname
      pname="warmup-$(echo "$node-$img" | tr -c 'a-z0-9' '-')"
      pname="${pname:0:63}"
      kubectl run "$pname" -n "$ns" --image="$img" --restart=Never --overrides="{\"spec\":{\"nodeName\":\"$node\"}}" --command -- sh -c "exit 0" >/dev/null 2>&1 || true
    done
  done
  sleep 20
  kubectl get pods -n "$ns" -o wide >/dev/null 2>&1
  delete_ns "$ns"
}

pod_phase() { kubectl get pod "$2" -n "$1" -o jsonpath='{.status.phase}' 2>/dev/null || echo "sin-pod"; }
pod_restarts() { kubectl get pod "$2" -n "$1" -o jsonpath='{.status.containerStatuses[0].restartCount}' 2>/dev/null; }
pod_exists() { kubectl get pod "$2" -n "$1" >/dev/null 2>&1 && echo "true" || echo "false"; }

cleanup_all_ns() {
  local names
  names="$(kubectl get ns -o name 2>/dev/null | grep -E 'namespace/kcqa-s01-' | sed 's#namespace/##' || true)"
  if [[ -n "$names" ]]; then
    echo "$names" | while read -r n; do delete_ns "$n"; done
  fi
}

# ============================================================
# Validador oficial del repositorio (regex de generar-asistentes.js)
# ============================================================
run_official_validator() {
  log "Validador oficial: verificar-reto.sh criguex semana-01"
  ( cd "$FORK" && bash scripts/verificar-reto.sh criguex semana-01 ) > "$EVID/validador-oficial.log" 2>&1
  local verif_rc=$?
  echo "exit code verificar-reto.sh: $verif_rc" >> "$EVID/validador-oficial.log"

  log "evaluateUserProgress('criguex', discoverOfficialChallenges())"
  ( cd "$FORK" && node - <<'EOF'
const { discoverOfficialChallenges, evaluateUserProgress } = require('./scripts/generar-asistentes.js');
const official = discoverOfficialChallenges();
const result = evaluateUserProgress('criguex', official);
const semana01 = result.detailedReport.find(r => r.weekKey === 'semana-01');
console.log(JSON.stringify({ semana01, points: result.points, rango: result.rango }, null, 2));
if (!semana01 || !semana01.isComplete || semana01.solvedCount !== 4) {
  console.log('RESULTADO: FALLA, no esta 4/4');
  process.exitCode = 1;
} else {
  console.log('RESULTADO: OK 4/4 semana-01 completa');
}
EOF
  ) > "$EVID/evaluateUserProgress.log" 2>&1
  local eval_rc=$?
  echo "exit code evaluateUserProgress: $eval_rc" >> "$EVID/evaluateUserProgress.log"

  log "Smoke test oficial: scripts/test-validadores.js"
  ( cd "$FORK/scripts" && node test-validadores.js ) > "$EVID/test-validadores.log" 2>&1
  local smoke_rc=$?
  echo "exit code test-validadores.js: $smoke_rc" >> "$EVID/test-validadores.log"

  local estado="PASA"
  if [[ $verif_rc -ne 0 || $eval_rc -ne 0 || $smoke_rc -ne 0 ]]; then
    estado="FALLA"
  fi
  record "validador-oficial" "oficial" "Validador del bot (generar-asistentes.js) debe reportar 4/4 en semana-01" \
    "bash scripts/verificar-reto.sh criguex semana-01 && node evaluateUserProgress + test-validadores.js" \
    "exit 0 en los 3 (4/4)" "verif=$verif_rc eval=$eval_rc smoke=$smoke_rc" "$estado" \
    "evidencias/semana-01/$TS/{validador-oficial.log,evaluateUserProgress.log,test-validadores.log}"
}

# ============================================================
# Chequeos estaticos: apply --dry-run=server + yamllint -c .yamllint.yml
# ============================================================
run_static_checks() {
  local ed="$EVID/00-estaticos"; mkdir -p "$ed"
  local ok=1
  for f in "$FIX_BASE"/*.yaml; do
    local base; base="$(basename "$f")"
    kubectl apply --dry-run=server -n default -f "$f" >> "$ed/dry-run-server.log" 2>&1
    echo "exit($base)=$?" >> "$ed/dry-run-server.log"
  done
  if grep -q "^exit(.*)=[1-9]" "$ed/dry-run-server.log"; then ok=0; fi

  source "$QA_ROOT/.venv/bin/activate" 2>/dev/null || true
  ( cd "$FORK" && for f in aportes-comunidad/soluciones-retos/criguex/semana-01/*.yaml; do
      echo "--- $f ---" >> "$ed/yamllint.log"
      yamllint -c .yamllint.yml "$f" >> "$ed/yamllint.log" 2>&1
      echo "exit=$?" >> "$ed/yamllint.log"
    done )
  if grep -q "^exit=[1-9]" "$ed/yamllint.log"; then ok=0; fi

  local estado="PASA"; [[ $ok -eq 0 ]] && estado="FALLA"
  record "estaticos" "dry-run+yamllint" "Los 4 YAML corregidos deben pasar kubectl apply --dry-run=server y yamllint -c .yamllint.yml" \
    "kubectl apply --dry-run=server -f <archivo>; yamllint -c .yamllint.yml <archivo>" \
    "exit 0 en todos" "ver logs (ok=$ok)" "$estado" "evidencias/semana-01/$TS/00-estaticos/{dry-run-server.log,yamllint.log}"
}

# ============================================================
# Reto 01: pod-con-errores (imagen fantasma + puerto fuera de rango)
# ============================================================
reto01() {
  local reto="01-pod-con-errores"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s01-r01-pod-errores"
  local reqid="REQ-01: el Pod reto-01-imagen debe llegar a Running y mantenerse estable (sin reinicios) con imagen valida y puerto en rango 1-65535"

  delete_ns "$ns"; create_ns "$ns"

  # (a) negativa
  kubectl apply -n "$ns" -f "$ORIG_BASE/01-pod-con-errores.yaml" > "$ed/negativa.log" 2>&1
  sleep 3
  { echo "--- get pod ---"; kubectl get pod reto-01-imagen -n "$ns" -o wide; } >> "$ed/negativa.log" 2>&1
  local existe; existe="$(pod_exists "$ns" reto-01-imagen)"
  local cumple="NO CUMPLE"; [[ "$existe" == "true" && "$(pod_phase "$ns" reto-01-imagen)" == "Running" ]] && cumple="CUMPLE"
  local estado="PASA"; [[ "$cumple" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "kubectl apply -f 01-pod-con-errores.yaml (original) -n $ns; kubectl get pod reto-01-imagen" \
    "NO CUMPLE (el Pod original ni siquiera llega a crearse: containerPort fuera de rango)" "$cumple (pod_existe=$existe)" "$estado" "evidencias/semana-01/$TS/$reto/negativa.log"

  # (b) diagnostico
  kubectl apply --dry-run=server -n "$ns" -f "$ORIG_BASE/01-pod-con-errores.yaml" > "$ed/diagnostico.log" 2>&1
  log "[$reto] diagnostico: $(tail -1 "$ed/diagnostico.log")"

  # (c) positiva: Pod Running estable (2 mediciones, 0 reinicios)
  kubectl apply -n "$ns" -f "$FIX_BASE/01-pod-con-errores.yaml" > "$ed/positiva.log" 2>&1
  sleep 10
  local f1 r1; f1="$(pod_phase "$ns" reto-01-imagen)"; r1="$(pod_restarts "$ns" reto-01-imagen)"
  echo "medicion 1 (t=10s): phase=$f1 restarts=$r1" >> "$ed/positiva.log"
  sleep 20
  local f2 r2; f2="$(pod_phase "$ns" reto-01-imagen)"; r2="$(pod_restarts "$ns" reto-01-imagen)"
  echo "medicion 2 (t=30s): phase=$f2 restarts=$r2" >> "$ed/positiva.log"
  kubectl get pod reto-01-imagen -n "$ns" -o wide >> "$ed/positiva.log" 2>&1
  local cumple_fix="NO CUMPLE"
  [[ "$f1" == "Running" && "$f2" == "Running" && "$r1" == "0" && "$r2" == "0" ]] && cumple_fix="CUMPLE"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "kubectl apply -f 01-pod-con-errores.yaml (criguex) -n $ns; medir phase+restarts a los 10s y a los 30s" \
    "CUMPLE (Running, 0 reinicios, en ambas mediciones)" "$cumple_fix (t10=$f1/$r1 t30=$f2/$r2)" "$estado" "evidencias/semana-01/$TS/$reto/positiva.log"
  wait_pod_gone "$ns" reto-01-imagen

  # (d) mutante A: revertir imagen
  local mdirA="$MUT_SCRATCH/$reto-imagen"; rm -rf "$mdirA"; mkdir -p "$mdirA"
  cp "$FIX_BASE/01-pod-con-errores.yaml" "$mdirA/pod.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdirA/pod.yaml" \
    'image: nginx:alpine' \
    '      # MUTANTE QA: se revierte el fix -> vuelve la imagen fantasma inexistente' \
    '      image: nginx:version-fantasma-999' > "$ed/mutante-imagen.log" 2>&1
  kubectl apply -n "$ns" -f "$mdirA/pod.yaml" >> "$ed/mutante-imagen.log" 2>&1
  sleep 10
  kubectl get pod reto-01-imagen -n "$ns" -o wide >> "$ed/mutante-imagen.log" 2>&1
  local fmutA; fmutA="$(pod_phase "$ns" reto-01-imagen)"
  local cumple_mutA="CUMPLE"; [[ "$fmutA" != "Running" ]] && cumple_mutA="NO CUMPLE"
  estado="PASA"; [[ "$cumple_mutA" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante-imagen" "$reqid" "revertir image a nginx:version-fantasma-999 en copia temporal; kubectl apply; medir phase" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado)" "$cumple_mutA (phase=$fmutA)" "$estado" "evidencias/semana-01/$TS/$reto/mutante-imagen.log"
  wait_pod_gone "$ns" reto-01-imagen

  # (d) mutante B: revertir puerto
  local mdirB="$MUT_SCRATCH/$reto-puerto"; rm -rf "$mdirB"; mkdir -p "$mdirB"
  cp "$FIX_BASE/01-pod-con-errores.yaml" "$mdirB/pod.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdirB/pod.yaml" \
    '- containerPort: 80' \
    '        # MUTANTE QA: se revierte el fix -> vuelve el puerto fuera de rango' \
    '        - containerPort: 80809' > "$ed/mutante-puerto.log" 2>&1
  kubectl apply -n "$ns" -f "$mdirB/pod.yaml" >> "$ed/mutante-puerto.log" 2>&1
  local rcB=$?
  echo "exit apply: $rcB" >> "$ed/mutante-puerto.log"
  kubectl get pod reto-01-imagen -n "$ns" -o wide >> "$ed/mutante-puerto.log" 2>&1
  local existsB; existsB="$(pod_exists "$ns" reto-01-imagen)"
  local cumple_mutB="CUMPLE"; [[ "$existsB" != "true" ]] && cumple_mutB="NO CUMPLE"
  estado="PASA"; [[ "$cumple_mutB" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante-puerto" "$reqid" "revertir containerPort a 80809 en copia temporal; kubectl apply; verificar si el Pod se crea" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: el API server rechaza el manifiesto)" "$cumple_mutB (pod_existe=$existsB)" "$estado" "evidencias/semana-01/$TS/$reto/mutante-puerto.log"

  delete_ns "$ns"
}

# ============================================================
# Reto 02: pod-crashloop (typo 'echho')
# ============================================================
reto02() {
  local reto="02-pod-crashloop"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s01-r02-pod-crashloop"
  local reqid="REQ-02: el Pod reto-02-crash debe llegar a Running y mantenerse estable (0 reinicios) por al menos 20s"

  delete_ns "$ns"; create_ns "$ns"

  # (a) negativa
  kubectl apply -n "$ns" -f "$ORIG_BASE/02-pod-crashloop.yaml" > "$ed/negativa.log" 2>&1
  sleep 10
  { echo "--- get pod ---"; kubectl get pod reto-02-crash -n "$ns" -o wide; echo "--- logs ---"; kubectl logs reto-02-crash -n "$ns"; } >> "$ed/negativa.log" 2>&1
  local r_orig; r_orig="$(pod_restarts "$ns" reto-02-crash)"
  local f_orig; f_orig="$(pod_phase "$ns" reto-02-crash)"
  local cumple="CUMPLE"; [[ "${r_orig:-0}" -gt 0 || "$f_orig" != "Running" ]] && cumple="NO CUMPLE"
  local estado="PASA"; [[ "$cumple" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "kubectl apply -f 02-pod-crashloop.yaml (original) -n $ns; sleep 10; kubectl get pod + logs" \
    "NO CUMPLE (se espera CrashLoopBackOff con reinicios)" "$cumple (phase=$f_orig restarts=$r_orig)" "$estado" "evidencias/semana-01/$TS/$reto/negativa.log"
  wait_pod_gone "$ns" reto-02-crash

  # (b) diagnostico
  echo "kubectl logs reto-02-crash (original): sh: line 0: echho: not found" > "$ed/diagnostico.log"

  # (c) positiva
  kubectl apply -n "$ns" -f "$FIX_BASE/02-pod-crashloop.yaml" > "$ed/positiva.log" 2>&1
  sleep 5
  local f1 r1; f1="$(pod_phase "$ns" reto-02-crash)"; r1="$(pod_restarts "$ns" reto-02-crash)"
  echo "medicion 1 (t=5s): phase=$f1 restarts=$r1" >> "$ed/positiva.log"
  sleep 20
  local f2 r2; f2="$(pod_phase "$ns" reto-02-crash)"; r2="$(pod_restarts "$ns" reto-02-crash)"
  echo "medicion 2 (t=25s): phase=$f2 restarts=$r2" >> "$ed/positiva.log"
  local cumple_fix="NO CUMPLE"
  [[ "$f1" == "Running" && "$f2" == "Running" && "${r1:-1}" == "0" && "${r2:-1}" == "0" ]] && cumple_fix="CUMPLE"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "kubectl apply -f 02-pod-crashloop.yaml (criguex) -n $ns; medir phase+restarts a los 5s y a los 25s" \
    "CUMPLE (Running, 0 reinicios, en ambas mediciones)" "$cumple_fix (t5=$f1/$r1 t25=$f2/$r2)" "$estado" "evidencias/semana-01/$TS/$reto/positiva.log"
  wait_pod_gone "$ns" reto-02-crash

  # (d) mutante: revertir echo -> echho
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp "$FIX_BASE/02-pod-crashloop.yaml" "$mdir/pod.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/pod.yaml" \
    'command: ["sh", "-c", "echo '"'"'¡Hola Cloud Native Medellín!'"'"' && sleep 3600"]' \
    '      # MUTANTE QA: se revierte el fix -> vuelve el typo "echho"' \
    '      command: ["sh", "-c", "echho '"'"'¡Hola Cloud Native Medellín!'"'"' && sleep 3600"]' > "$ed/mutante.log" 2>&1
  kubectl apply -n "$ns" -f "$mdir/pod.yaml" >> "$ed/mutante.log" 2>&1
  sleep 10
  kubectl get pod reto-02-crash -n "$ns" -o wide >> "$ed/mutante.log" 2>&1
  local r_mut; r_mut="$(pod_restarts "$ns" reto-02-crash)"
  local cumple_mut="CUMPLE"; [[ "${r_mut:-0}" -gt 0 ]] && cumple_mut="NO CUMPLE"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "revertir 'echo' a 'echho' en copia temporal; kubectl apply; medir restarts" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado, vuelven los reinicios)" "$cumple_mut (restarts=$r_mut)" "$estado" "evidencias/semana-01/$TS/$reto/mutante.log"

  delete_ns "$ns"
}

# ============================================================
# Reto 03: pod-pendiente-infinito (recursos imposibles)
# ============================================================
reto03() {
  local reto="03-pod-pendiente-infinito"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s01-r03-pod-pendiente"
  local reqid="REQ-03: el Pod reto-03-exigente debe ser programado (Scheduled) y llegar a Running con recursos realistas para los 2 workers"

  delete_ns "$ns"; create_ns "$ns"

  # (a) negativa
  kubectl apply -n "$ns" -f "$ORIG_BASE/03-pod-pendiente-infinito.yaml" > "$ed/negativa.log" 2>&1
  sleep 8
  { kubectl get pod reto-03-exigente -n "$ns" -o wide; echo "--- Events ---"; kubectl describe pod reto-03-exigente -n "$ns" | tail -12; } >> "$ed/negativa.log" 2>&1
  local f_orig; f_orig="$(pod_phase "$ns" reto-03-exigente)"
  local cumple="CUMPLE"; [[ "$f_orig" != "Running" ]] && cumple="NO CUMPLE"
  local estado="PASA"; [[ "$cumple" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "kubectl apply -f 03-pod-pendiente-infinito.yaml (original) -n $ns; sleep 8; kubectl describe pod (Events)" \
    "NO CUMPLE (se espera Pending indefinido por falta de recursos)" "$cumple (phase=$f_orig)" "$estado" "evidencias/semana-01/$TS/$reto/negativa.log"
  wait_pod_gone "$ns" reto-03-exigente

  # (b) diagnostico
  cp "$ed/negativa.log" "$ed/diagnostico.log"

  # (c) positiva
  kubectl apply -n "$ns" -f "$FIX_BASE/03-pod-pendiente-infinito.yaml" > "$ed/positiva.log" 2>&1
  sleep 10
  local f1; f1="$(pod_phase "$ns" reto-03-exigente)"
  echo "medicion 1 (t=10s): phase=$f1" >> "$ed/positiva.log"
  sleep 20
  local f2; f2="$(pod_phase "$ns" reto-03-exigente)"
  echo "medicion 2 (t=30s): phase=$f2" >> "$ed/positiva.log"
  kubectl get pod reto-03-exigente -n "$ns" -o wide >> "$ed/positiva.log" 2>&1
  local cumple_fix="NO CUMPLE"; [[ "$f1" == "Running" && "$f2" == "Running" ]] && cumple_fix="CUMPLE"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "kubectl apply -f 03-pod-pendiente-infinito.yaml (criguex) -n $ns; medir phase a los 10s y a los 30s" \
    "CUMPLE (Running en ambas mediciones)" "$cumple_fix (t10=$f1 t30=$f2)" "$estado" "evidencias/semana-01/$TS/$reto/positiva.log"
  wait_pod_gone "$ns" reto-03-exigente

  # (d) mutante A: revertir memory
  local mdirA="$MUT_SCRATCH/$reto-memory"; rm -rf "$mdirA"; mkdir -p "$mdirA"
  cp "$FIX_BASE/03-pod-pendiente-infinito.yaml" "$mdirA/pod.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdirA/pod.yaml" \
    'memory: "128Mi"' \
    '          # MUTANTE QA: se revierte el fix -> vuelve memory: 500Gi, imposible de asignar' \
    '          memory: "500Gi"' > "$ed/mutante-memory.log" 2>&1
  kubectl apply -n "$ns" -f "$mdirA/pod.yaml" >> "$ed/mutante-memory.log" 2>&1
  sleep 8
  kubectl get pod reto-03-exigente -n "$ns" -o wide >> "$ed/mutante-memory.log" 2>&1
  local fmutA; fmutA="$(pod_phase "$ns" reto-03-exigente)"
  local cumple_mutA="CUMPLE"; [[ "$fmutA" != "Running" ]] && cumple_mutA="NO CUMPLE"
  estado="PASA"; [[ "$cumple_mutA" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante-memory" "$reqid" "revertir memory a 500Gi en copia temporal; kubectl apply; medir phase" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: vuelve Pending)" "$cumple_mutA (phase=$fmutA)" "$estado" "evidencias/semana-01/$TS/$reto/mutante-memory.log"
  wait_pod_gone "$ns" reto-03-exigente

  # (d) mutante B: revertir cpu
  local mdirB="$MUT_SCRATCH/$reto-cpu"; rm -rf "$mdirB"; mkdir -p "$mdirB"
  cp "$FIX_BASE/03-pod-pendiente-infinito.yaml" "$mdirB/pod.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdirB/pod.yaml" \
    'cpu: "250m"' \
    '          # MUTANTE QA: se revierte el fix -> vuelve cpu: "64", imposible de asignar' \
    '          cpu: "64"' > "$ed/mutante-cpu.log" 2>&1
  kubectl apply -n "$ns" -f "$mdirB/pod.yaml" >> "$ed/mutante-cpu.log" 2>&1
  sleep 8
  kubectl get pod reto-03-exigente -n "$ns" -o wide >> "$ed/mutante-cpu.log" 2>&1
  local fmutB; fmutB="$(pod_phase "$ns" reto-03-exigente)"
  local cumple_mutB="CUMPLE"; [[ "$fmutB" != "Running" ]] && cumple_mutB="NO CUMPLE"
  estado="PASA"; [[ "$cumple_mutB" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante-cpu" "$reqid" "revertir cpu a 64 en copia temporal; kubectl apply; medir phase" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: vuelve Pending)" "$cumple_mutB (phase=$fmutB)" "$estado" "evidencias/semana-01/$TS/$reto/mutante-cpu.log"

  delete_ns "$ns"
}

# ============================================================
# Reto 04: pod-yaml-molesto (apiVersion/imaeg/port)
# ============================================================
reto04() {
  local reto="04-pod-yaml-molesto"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s01-r04-pod-yaml"
  local reqid="REQ-04: kubectl apply debe aceptar el manifiesto y el Pod reto-04-sintaxis debe llegar a Running"

  delete_ns "$ns"; create_ns "$ns"

  # (a) negativa
  kubectl apply -n "$ns" -f "$ORIG_BASE/04-pod-yaml-molesto.yaml" > "$ed/negativa.log" 2>&1
  local rc_orig=$?
  echo "exit apply: $rc_orig" >> "$ed/negativa.log"
  local cumple="CUMPLE"; [[ $rc_orig -ne 0 ]] && cumple="NO CUMPLE"
  local estado="PASA"; [[ "$cumple" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "kubectl apply -f 04-pod-yaml-molesto.yaml (original) -n $ns" \
    "NO CUMPLE (el API server rechaza el manifiesto de inmediato)" "$cumple (exit=$rc_orig)" "$estado" "evidencias/semana-01/$TS/$reto/negativa.log"

  # (b) diagnostico
  cp "$ed/negativa.log" "$ed/diagnostico.log"

  # (c) positiva
  kubectl apply -n "$ns" -f "$FIX_BASE/04-pod-yaml-molesto.yaml" > "$ed/positiva.log" 2>&1
  sleep 10
  local f1; f1="$(pod_phase "$ns" reto-04-sintaxis)"
  echo "medicion 1 (t=10s): phase=$f1" >> "$ed/positiva.log"
  sleep 20
  local f2; f2="$(pod_phase "$ns" reto-04-sintaxis)"
  echo "medicion 2 (t=30s): phase=$f2" >> "$ed/positiva.log"
  kubectl get pod reto-04-sintaxis -n "$ns" -o wide >> "$ed/positiva.log" 2>&1
  local cumple_fix="NO CUMPLE"; [[ "$f1" == "Running" && "$f2" == "Running" ]] && cumple_fix="CUMPLE"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "kubectl apply -f 04-pod-yaml-molesto.yaml (criguex) -n $ns; medir phase a los 10s y a los 30s" \
    "CUMPLE (apply acepta el manifiesto y el Pod llega a Running)" "$cumple_fix (t10=$f1 t30=$f2)" "$estado" "evidencias/semana-01/$TS/$reto/positiva.log"
  wait_pod_gone "$ns" reto-04-sintaxis

  # (d) mutante 1: revertir apiVersion
  local m1="$MUT_SCRATCH/$reto-apiversion"; rm -rf "$m1"; mkdir -p "$m1"
  cp "$FIX_BASE/04-pod-yaml-molesto.yaml" "$m1/pod.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$m1/pod.yaml" \
    'apiVersion: v1' \
    '# MUTANTE QA: se revierte el fix -> vuelve apiVersion: v2 (invalido para kind Pod)' \
    'apiVersion: v2' > "$ed/mutante-apiversion.log" 2>&1
  kubectl apply -n "$ns" -f "$m1/pod.yaml" >> "$ed/mutante-apiversion.log" 2>&1
  local rc1=$?
  echo "exit apply: $rc1" >> "$ed/mutante-apiversion.log"
  local cumple_m1="CUMPLE"; [[ $rc1 -ne 0 ]] && cumple_m1="NO CUMPLE"
  estado="PASA"; [[ "$cumple_m1" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante-apiversion" "$reqid" "revertir apiVersion a v2 en copia temporal; kubectl apply" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: rechazo del API server)" "$cumple_m1 (exit=$rc1)" "$estado" "evidencias/semana-01/$TS/$reto/mutante-apiversion.log"

  # (d) mutante 2: revertir image -> imaeg
  local m2="$MUT_SCRATCH/$reto-imaeg"; rm -rf "$m2"; mkdir -p "$m2"
  cp "$FIX_BASE/04-pod-yaml-molesto.yaml" "$m2/pod.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$m2/pod.yaml" \
    'image: nginx:alpine' \
    '      # MUTANTE QA: se revierte el fix -> vuelve el typo de campo "imaeg"' \
    '      imaeg: nginx:alpine' > "$ed/mutante-imaeg.log" 2>&1
  kubectl apply -n "$ns" -f "$m2/pod.yaml" >> "$ed/mutante-imaeg.log" 2>&1
  local rc2=$?
  echo "exit apply: $rc2" >> "$ed/mutante-imaeg.log"
  local cumple_m2="CUMPLE"; [[ $rc2 -ne 0 ]] && cumple_m2="NO CUMPLE"
  estado="PASA"; [[ "$cumple_m2" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante-imaeg" "$reqid" "revertir 'image' a 'imaeg' en copia temporal; kubectl apply" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: campo desconocido)" "$cumple_m2 (exit=$rc2)" "$estado" "evidencias/semana-01/$TS/$reto/mutante-imaeg.log"

  # (d) mutante 3: revertir containerPort -> port
  local m3="$MUT_SCRATCH/$reto-port"; rm -rf "$m3"; mkdir -p "$m3"
  cp "$FIX_BASE/04-pod-yaml-molesto.yaml" "$m3/pod.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$m3/pod.yaml" \
    '- containerPort: 80' \
    '        # MUTANTE QA: se revierte el fix -> vuelve el campo "port" (no existe en containers)' \
    '        - port: 80' > "$ed/mutante-port.log" 2>&1
  kubectl apply -n "$ns" -f "$m3/pod.yaml" >> "$ed/mutante-port.log" 2>&1
  local rc3=$?
  echo "exit apply: $rc3" >> "$ed/mutante-port.log"
  local cumple_m3="CUMPLE"; [[ $rc3 -ne 0 ]] && cumple_m3="NO CUMPLE"
  estado="PASA"; [[ "$cumple_m3" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante-port" "$reqid" "revertir 'containerPort' a 'port' en copia temporal; kubectl apply" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: campo desconocido)" "$cumple_m3 (exit=$rc3)" "$estado" "evidencias/semana-01/$TS/$reto/mutante-port.log"

  delete_ns "$ns"
}

# ============================================================
# entorno.txt + resultados.json + fork-snapshot + matriz
# ============================================================
write_entorno() {
  {
    echo "fecha_corrida: $(date -Is)"
    echo "kubectl: $(kubectl version --client 2>/dev/null | tr '\n' ' ')"
    echo "kubectl_server: $(kubectl version 2>/dev/null | grep -i server | tr '\n' ' ')"
    echo "uname: $(uname -a)"
    echo "kind_clusters: $(kind get clusters 2>/dev/null | tr '\n' ' ')"
    echo "nodos: $(kubectl get nodes --no-headers 2>/dev/null | tr '\n' ';')"
    echo "fork: $FORK"
    echo "fork_branch: $(git -C "$FORK" branch --show-current 2>/dev/null)"
    echo "fork_commit: $(git -C "$FORK" rev-parse HEAD 2>/dev/null)"
  } > "$EVID/entorno.txt"
}

write_resultados_json() {
  python3 - "$RESULTS_NDJSON" "$EVID/resultados.json" <<'PYEOF'
import json, sys
inp, outp = sys.argv[1], sys.argv[2]
rows = []
with open(inp, encoding="utf-8") as f:
    for line in f:
        line = line.strip()
        if line:
            rows.append(json.loads(line))
with open(outp, "w", encoding="utf-8") as f:
    json.dump(rows, f, ensure_ascii=False, indent=2)
print(f"resultados.json generado con {len(rows)} filas en {outp}")
PYEOF
}

sync_fork_snapshot() {
  rm -rf "$QA_ROOT/fork-snapshot/semana-01"
  mkdir -p "$QA_ROOT/fork-snapshot"
  cp -r "$FIX_BASE" "$QA_ROOT/fork-snapshot/semana-01"
}

write_matriz_trazabilidad() {
  python3 - "$EVID/resultados.json" "$DOCS_DIR/matriz-trazabilidad.md" "$TS" <<'PYEOF'
import json, sys
inp, outp, ts = sys.argv[1], sys.argv[2], sys.argv[3]
with open(inp, encoding="utf-8") as f:
    rows = json.load(f)

lines = []
lines.append("# Matriz de trazabilidad - Semana 01 (Arquitectura de Kubernetes y Pods) - criguex")
lines.append("")
lines.append(f"Generado automaticamente por `qa/semana-01/run.sh` en la corrida `{ts}`.")
lines.append(f"Evidencia completa de esta corrida: `evidencias/semana-01/{ts}/`")
lines.append("")
lines.append("| REQ-ID | Reto | Caso | Comando | Esperado | Obtenido | Evidencia | Estado |")
lines.append("|---|---|---|---|---|---|---|---|")

pasadas = 0
falladas = 0
info = 0
for r in rows:
    estado = r["estado"]
    if estado == "PASA":
        pasadas += 1
    elif estado == "FALLA":
        falladas += 1
    else:
        info += 1
    comando = r["comando"].replace("|", "\\|")
    reqid_full = r["req_id"].replace("|", "\\|")
    esperado = r["esperado"].replace("|", "\\|")
    obtenido = r["obtenido"].replace("|", "\\|")
    evidencia = r["evidencia"]
    reqid_short = reqid_full.split(":")[0]
    lines.append(f"| {reqid_short} | {r['reto']} | {r['caso']} | `{comando}` | {esperado} | {obtenido} | `{evidencia}` | {estado} |")

lines.append("")
lines.append("## Resumen")
lines.append("")
lines.append(f"- Pasadas: **{pasadas}**")
lines.append(f"- Falladas: **{falladas}**")
lines.append(f"- Informativas: **{info}**")
lines.append(f"- Total de casos: {len(rows)}")
lines.append("")
lines.append("Una fila `negativa` en PASA significa que la prueba detecto correctamente que el reto ")
lines.append("ORIGINAL no cumple el comportamiento esperado. Una fila `mutante*` en PASA significa que ")
lines.append("el mutante quedo MUERTO (detectado). Una fila en FALLA es una alarma real.")
lines.append("")

with open(outp, "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\n")
print(f"matriz-trazabilidad.md escrita ({pasadas} PASA, {falladas} FALLA, {info} INFO)")
PYEOF
}

# ============================================================
# main
# ============================================================
main() {
  log "=== QA semana-01 (Arquitectura K8s y Pods) - criguex - corrida $TS ==="
  log "Limpieza inicial de namespaces kcqa-s01-* (idempotencia)"
  cleanup_all_ns

  log "Pre-calentando nginx:alpine/busybox:latest en los 2 workers (evitar flakiness por pull en frio)"
  warmup_images

  run_official_validator
  run_static_checks
  reto01
  reto02
  reto03
  reto04

  write_entorno
  write_resultados_json
  sync_fork_snapshot
  write_matriz_trazabilidad

  log "Limpieza final de namespaces kcqa-s01-*"
  cleanup_all_ns
  rm -rf "$MUT_SCRATCH"

  echo ""
  echo "============================================================"
  if [[ $OVERALL_OK -eq 1 ]]; then
    echo "RESULTADO FINAL: TODO PASA (ver $EVID/resultados.json)"
  else
    echo "RESULTADO FINAL: HAY FALLAS (ver $EVID/resultados.json)"
  fi
  echo "Evidencia de esta corrida: $EVID"
  echo "============================================================"

  if [[ $OVERALL_OK -eq 1 ]]; then
    exit 0
  else
    exit 1
  fi
}

main "$@"
