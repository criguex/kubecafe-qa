#!/usr/bin/env bash
# ~/k8s/kcqa2-s05/qa/semana-05/run.sh
#
# Arnes QA reproducible de la Semana 05 (Operacion, Limites y Seguridad) del workshop
# "De Cero a Capitan en Kubernetes", para la copia de criguex en el fork aislado fk-s05.
#
# Clúster: kind-kubecafe2 (contexto kind-kubecafe2), creado en exclusiva para este frente.
# NO toca el clúster kind-kubecafe ni el clon ~/k8s/Fundamentos-Kubernetes de otro agente.
#
# Idempotente: se puede correr varias veces seguidas y debe dar el MISMO resultado.
# Termina con 'exit 0' SOLO si todo paso (validador oficial 4/4 + yamllint + las pruebas
# negativa/positiva/mutante de cada uno de los 4 retos).
#
# Por cada reto corre, en un solo namespace aislado 'kcqa2-s05-rXX' (secuencial, uno a la
# vez, borrando antes de seguir):
#   (a) negativa : apply del ORIGINAL roto -> la aserción de comportamiento debe NO cumplirse
#   (b) positiva : apply del CORREGIDO (copia de criguex) -> la aserción debe cumplirse
#   (c) mutante  : copia temporal del corregido con el defecto reintroducido (mutate_line_at.py,
#                  linea exacta verificada) -> debe volver a NO cumplirse (mutante detectado)
#   (d) estaticos: kubectl apply --dry-run=server + yamllint -c .yamllint.yml
#
# El reto 04 (RBAC) usa el namespace 'default' porque el YAML original fija
# 'namespace: default' en los 3 recursos; no se borra el namespace (es del clúster), solo
# los objetos creados (ServiceAccount/Role/RoleBinding).
#
# Nada de polling agresivo: 'kubectl ... delete ns --wait=true' bloquea hasta que
# desaparece (watch del API server), y las esperas entre apply y verificacion son fijas
# (sleep de 10-35s segun el caso), nunca un loop de 1s.

set -uo pipefail

CTX="kind-kubecafe2"
QA_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FORK="${FORK:-$HOME/k8s/fk-s05}"
ORIG_BASE="$FORK/semana-05-operacion-seguridad/2.reto-roto"
FIX_BASE="$FORK/aportes-comunidad/soluciones-retos/criguex/semana-05"
export PATH="$QA_ROOT/bin:$HOME/.local/bin:$PATH"

TS="$(date +%Y%m%d-%H%M%S)"
EVID="$QA_ROOT/evidencias/semana-05/$TS"
MUT_SCRATCH="$QA_ROOT/mutantes-tmp"
DOCS_DIR="$QA_ROOT/docs/semana-05"
mkdir -p "$EVID" "$MUT_SCRATCH" "$DOCS_DIR"
rm -f "$MUT_SCRATCH"/*.yaml 2>/dev/null || true

RESULTS_NDJSON="$EVID/_resultados.ndjson"
: > "$RESULTS_NDJSON"

OVERALL_OK=1

log() { echo "[$(date '+%H:%M:%S')] $*"; }

kc() { kubectl --context "$CTX" "$@"; }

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

delete_ns_blocking() {
  local ns="$1"
  if kc get ns "$ns" >/dev/null 2>&1; then
    log "borrando namespace $ns (bloqueante, sin recrear nada mas mientras tanto)"
    kc delete ns "$ns" --wait=true --timeout=90s >/dev/null 2>&1 || true
  fi
}

pod_status_json() {
  local ns="$1" pod="$2"
  kc -n "$ns" get pod "$pod" -o json 2>/dev/null
}

entorno_snapshot() {
  {
    echo "=== fecha ==="; date -Is
    echo "=== kubectl version ==="; kubectl --context "$CTX" version 2>&1
    echo "=== nodos ==="; kc get nodes -o wide 2>&1
    echo "=== contexto ==="; echo "$CTX"
    echo "=== FORK ==="; echo "$FORK ($(cd "$FORK" && git rev-parse --short HEAD 2>/dev/null) branch=$(cd "$FORK" && git branch --show-current 2>/dev/null))"
    echo "=== python3 ==="; python3 --version 2>&1
    echo "=== node (shim) ==="; node --version 2>&1
    echo "=== yamllint ==="; source "$QA_ROOT/.venv/bin/activate" 2>/dev/null; yamllint --version 2>&1
  } > "$EVID/entorno.txt"
}

# ============================================================
# Validador oficial del repositorio (regex de generar-asistentes.js)
# ============================================================
run_official_validator() {
  log "Validador oficial: verificar-reto.sh criguex semana-05"
  ( cd "$FORK" && bash scripts/verificar-reto.sh criguex semana-05 ) > "$EVID/validador-oficial.log" 2>&1
  local verif_rc=$?
  echo "exit code verificar-reto.sh: $verif_rc" >> "$EVID/validador-oficial.log"

  log "evaluateUserProgress('criguex', discoverOfficialChallenges())"
  ( cd "$FORK" && node - <<'EOF'
const { discoverOfficialChallenges, evaluateUserProgress } = require('./scripts/generar-asistentes.js');
const official = discoverOfficialChallenges();
const result = evaluateUserProgress('criguex', official);
const semana05 = result.detailedReport.find(r => r.weekKey === 'semana-05');
console.log(JSON.stringify({ semana05, points: result.points, rango: result.rango }, null, 2));
if (!semana05 || !semana05.isComplete || semana05.solvedCount !== 4) {
  console.log('RESULTADO: FALLA, no esta 4/4');
  process.exitCode = 1;
} else {
  console.log('RESULTADO: OK 4/4 semana-05 completa');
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
  record "validador-oficial" "oficial" "El validador del bot (generar-asistentes.js) debe reportar 4/4 en semana-05" \
    "bash scripts/verificar-reto.sh criguex semana-05 && node evaluateUserProgress + test-validadores.js" \
    "exit 0 en los 3 (4/4)" "verif=$verif_rc eval=$eval_rc smoke=$smoke_rc" "$estado" \
    "evidencias/semana-05/$TS/{validador-oficial.log,evaluateUserProgress.log,test-validadores.log}"
}

run_yamllint() {
  log "yamllint -c .yamllint.yml sobre criguex/semana-05"
  source "$QA_ROOT/.venv/bin/activate" 2>/dev/null
  ( cd "$FORK" && yamllint -c .yamllint.yml aportes-comunidad/soluciones-retos/criguex/semana-05/ ) > "$EVID/yamllint.log" 2>&1
  local rc=$?
  echo "exit code yamllint: $rc" >> "$EVID/yamllint.log"
  local estado="PASA"; [[ $rc -ne 0 ]] && estado="FALLA"
  record "estaticos" "yamllint" "yamllint -c .yamllint.yml no debe reportar errores en los 4 archivos de criguex/semana-05" \
    "yamllint -c .yamllint.yml aportes-comunidad/soluciones-retos/criguex/semana-05/" \
    "exit 0" "exit $rc" "$estado" "evidencias/semana-05/$TS/yamllint.log"
}

# ============================================================
# Reto 01: liveness-probe-ruta-rota
# ============================================================
reto01() {
  local reto="01-liveness-probe-ruta-rota"
  local ns="kcqa2-s05-r01"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local reqid="REQ-01: el Pod debe quedar Ready y SIN reinicios sostenidos; livenessProbe debe apuntar a una ruta que nginx responda con 200"

  delete_ns_blocking "$ns"
  kc create ns "$ns" > "$ed/ns-create.log" 2>&1

  # (a) negativa: original (path: /ruta-inexistente-999)
  log "[$reto] negativa: aplicando original"
  kc -n "$ns" apply -f "$ORIG_BASE/${reto}.yaml" > "$ed/apply-original.log" 2>&1
  sleep 20
  kc -n "$ns" describe pod reto-01-probe > "$ed/describe-original.log" 2>&1
  pod_status_json "$ns" reto-01-probe > "$ed/status-original.json" 2>&1
  local ready_o restarts_o
  ready_o=$(python3 -c "import json;d=json.load(open('$ed/status-original.json'));print(d.get('status',{}).get('containerStatuses',[{}])[0].get('ready',False))" 2>/dev/null || echo "False")
  restarts_o=$(python3 -c "import json;d=json.load(open('$ed/status-original.json'));print(d.get('status',{}).get('containerStatuses',[{}])[0].get('restartCount',0))" 2>/dev/null || echo "0")
  echo "ready=$ready_o restarts=$restarts_o" > "$ed/asserts-negativa.txt"
  local cumple_o="NO CUMPLE"; [[ "$ready_o" == "True" && "$restarts_o" == "0" ]] && cumple_o="CUMPLE"
  local estado_neg="PASA"; [[ "$cumple_o" != "NO CUMPLE" ]] && estado_neg="FALLA"
  record "$reto" "negativa" "$reqid" \
    "kubectl -n $ns apply -f 2.reto-roto/${reto}.yaml; sleep 20; kubectl -n $ns get pod reto-01-probe (ready/restartCount)" \
    "NO CUMPLE (se espera Unhealthy/404 y reinicios)" "ready=$ready_o restarts=$restarts_o ($cumple_o)" "$estado_neg" \
    "evidencias/semana-05/$TS/$reto/{apply-original.log,describe-original.log,status-original.json}"
  kc -n "$ns" delete pod reto-01-probe --grace-period=0 --force --wait=true --timeout=60s > "$ed/delete-original.log" 2>&1 || true

  # (b) positiva: corregido (path: /)
  log "[$reto] positiva: aplicando corregido"
  kc -n "$ns" apply -f "$FIX_BASE/${reto}.yaml" > "$ed/apply-fix.log" 2>&1
  sleep 20
  kc -n "$ns" describe pod reto-01-probe > "$ed/describe-fix.log" 2>&1
  pod_status_json "$ns" reto-01-probe > "$ed/status-fix.json" 2>&1
  local ready_f restarts_f
  ready_f=$(python3 -c "import json;d=json.load(open('$ed/status-fix.json'));print(d.get('status',{}).get('containerStatuses',[{}])[0].get('ready',False))" 2>/dev/null || echo "False")
  restarts_f=$(python3 -c "import json;d=json.load(open('$ed/status-fix.json'));print(d.get('status',{}).get('containerStatuses',[{}])[0].get('restartCount',0))" 2>/dev/null || echo "0")
  echo "ready=$ready_f restarts=$restarts_f" > "$ed/asserts-positiva.txt"
  local cumple_f="NO CUMPLE"; [[ "$ready_f" == "True" && "$restarts_f" == "0" ]] && cumple_f="CUMPLE"
  local estado_pos="PASA"; [[ "$cumple_f" != "CUMPLE" ]] && estado_pos="FALLA"
  record "$reto" "positiva" "$reqid" \
    "kubectl -n $ns apply -f criguex/semana-05/${reto}.yaml; sleep 20; kubectl -n $ns get pod reto-01-probe (ready/restartCount)" \
    "CUMPLE (Ready=true, restartCount=0)" "ready=$ready_f restarts=$restarts_f ($cumple_f)" "$estado_pos" \
    "evidencias/semana-05/$TS/$reto/{apply-fix.log,describe-fix.log,status-fix.json}"

  # dry-run server sobre el archivo corregido (namespace sigue vivo)
  kc -n "$ns" apply --dry-run=server -f "$FIX_BASE/${reto}.yaml" > "$ed/dry-run-server.log" 2>&1
  local dr_rc=$?
  local estado_dr="PASA"; [[ $dr_rc -ne 0 ]] && estado_dr="FALLA"
  record "$reto" "estaticos-dry-run" "El manifiesto corregido debe pasar validacion server-side" \
    "kubectl -n $ns apply --dry-run=server -f criguex/semana-05/${reto}.yaml" "exit 0" "exit $dr_rc" "$estado_dr" \
    "evidencias/semana-05/$TS/$reto/dry-run-server.log"

  kc -n "$ns" delete pod reto-01-probe --grace-period=0 --force --wait=true --timeout=60s > "$ed/delete-fix.log" 2>&1 || true

  # (c) mutante: reintroduce el path roto en una copia temporal del corregido
  log "[$reto] mutante: reintroduciendo path roto en copia temporal"
  local mut="$MUT_SCRATCH/${reto}-mutante.yaml"
  cp "$FIX_BASE/${reto}.yaml" "$mut"
  python3 "$QA_ROOT/bin/mutate_line_at.py" "$mut" 24 "path: /" "path: /ruta-inexistente-999" > "$ed/mutate.log" 2>&1
  local mut_rc=$?
  diff -u "$FIX_BASE/${reto}.yaml" "$mut" > "$ed/diff-mutante.txt" || true
  if [[ $mut_rc -ne 0 ]]; then
    record "$reto" "mutante" "$reqid" "mutate_line_at.py linea 24" "mutacion aplicada" "ERROR: $(cat "$ed/mutate.log")" "FALLA" "evidencias/semana-05/$TS/$reto/mutate.log"
  else
    kc -n "$ns" apply -f "$mut" > "$ed/apply-mutante.log" 2>&1
    sleep 20
    kc -n "$ns" describe pod reto-01-probe > "$ed/describe-mutante.log" 2>&1
    pod_status_json "$ns" reto-01-probe > "$ed/status-mutante.json" 2>&1
    local ready_m restarts_m
    ready_m=$(python3 -c "import json;d=json.load(open('$ed/status-mutante.json'));print(d.get('status',{}).get('containerStatuses',[{}])[0].get('ready',False))" 2>/dev/null || echo "False")
    restarts_m=$(python3 -c "import json;d=json.load(open('$ed/status-mutante.json'));print(d.get('status',{}).get('containerStatuses',[{}])[0].get('restartCount',0))" 2>/dev/null || echo "0")
    local cumple_m="NO CUMPLE"; [[ "$ready_m" == "True" && "$restarts_m" == "0" ]] && cumple_m="CUMPLE"
    # el mutante debe quedar "muerto" (detectado): la asercion positiva debe volver a NO cumplirse
    local estado_mut="PASA"; [[ "$cumple_m" != "NO CUMPLE" ]] && estado_mut="FALLA"
    record "$reto" "mutante" "$reqid" \
      "mutate_line_at.py linea24 '/' -> '/ruta-inexistente-999'; apply; sleep 20; kubectl get pod (ready/restartCount)" \
      "NO CUMPLE (mutante detectado = vuelve el Unhealthy/404)" "ready=$ready_m restarts=$restarts_m ($cumple_m)" "$estado_mut" \
      "evidencias/semana-05/$TS/$reto/{mutate.log,diff-mutante.txt,apply-mutante.log,describe-mutante.log,status-mutante.json}"
    kc -n "$ns" delete pod reto-01-probe --grace-period=0 --force --wait=true --timeout=60s > "$ed/delete-mutante.log" 2>&1 || true
  fi

  delete_ns_blocking "$ns"
}

# ============================================================
# Reto 02: pod-oomkilled-limite-bajo
# ============================================================
reto02() {
  local reto="02-pod-oomkilled-limite-bajo"
  local ns="kcqa2-s05-r02"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local reqid="REQ-02: el Pod debe quedar Running y SIN OOMKilled; limits.memory debe ser suficiente (>=32Mi) para el proceso (~24Mi)"

  delete_ns_blocking "$ns"
  kc create ns "$ns" > "$ed/ns-create.log" 2>&1

  # (a) negativa: original (limits.memory: 8Mi)
  log "[$reto] negativa: aplicando original"
  kc -n "$ns" apply -f "$ORIG_BASE/${reto}.yaml" > "$ed/apply-original.log" 2>&1
  sleep 20
  kc -n "$ns" describe pod reto-02-oom > "$ed/describe-original.log" 2>&1
  pod_status_json "$ns" reto-02-oom > "$ed/status-original.json" 2>&1
  local restarts_o reason_o
  restarts_o=$(python3 -c "import json;d=json.load(open('$ed/status-original.json'));print(d.get('status',{}).get('containerStatuses',[{}])[0].get('restartCount',0))" 2>/dev/null || echo "0")
  reason_o=$(python3 -c "
import json
d=json.load(open('$ed/status-original.json'))
cs=d.get('status',{}).get('containerStatuses',[{}])[0]
ls=cs.get('lastState',{}).get('terminated',{})
st=cs.get('state',{}).get('terminated',{})
print(ls.get('reason') or st.get('reason') or 'ninguno')
" 2>/dev/null || echo "ninguno")
  echo "restarts=$restarts_o reason=$reason_o" > "$ed/asserts-negativa.txt"
  local cumple_o="NO CUMPLE"; [[ "$restarts_o" == "0" && "$reason_o" != "OOMKilled" ]] && cumple_o="CUMPLE"
  local estado_neg="PASA"; [[ "$cumple_o" != "NO CUMPLE" ]] && estado_neg="FALLA"
  record "$reto" "negativa" "$reqid" \
    "kubectl -n $ns apply -f 2.reto-roto/${reto}.yaml; sleep 20; kubectl -n $ns get pod reto-02-oom -o json (lastState.terminated.reason)" \
    "NO CUMPLE (se espera reason=OOMKilled, exit 137)" "restarts=$restarts_o reason=$reason_o ($cumple_o)" "$estado_neg" \
    "evidencias/semana-05/$TS/$reto/{apply-original.log,describe-original.log,status-original.json}"
  kc -n "$ns" delete pod reto-02-oom --grace-period=0 --force --wait=true --timeout=60s > "$ed/delete-original.log" 2>&1 || true

  # (b) positiva: corregido (limits.memory: 32Mi, verificado como estable)
  log "[$reto] positiva: aplicando corregido (32Mi)"
  kc -n "$ns" apply -f "$FIX_BASE/${reto}.yaml" > "$ed/apply-fix.log" 2>&1
  sleep 35
  kc -n "$ns" describe pod reto-02-oom > "$ed/describe-fix.log" 2>&1
  pod_status_json "$ns" reto-02-oom > "$ed/status-fix.json" 2>&1
  local restarts_f reason_f
  restarts_f=$(python3 -c "import json;d=json.load(open('$ed/status-fix.json'));print(d.get('status',{}).get('containerStatuses',[{}])[0].get('restartCount',0))" 2>/dev/null || echo "0")
  reason_f=$(python3 -c "
import json
d=json.load(open('$ed/status-fix.json'))
cs=d.get('status',{}).get('containerStatuses',[{}])[0]
ls=cs.get('lastState',{}).get('terminated',{})
st=cs.get('state',{}).get('terminated',{})
print(ls.get('reason') or st.get('reason') or 'ninguno')
" 2>/dev/null || echo "ninguno")
  echo "restarts=$restarts_f reason=$reason_f" > "$ed/asserts-positiva.txt"
  local cumple_f="NO CUMPLE"; [[ "$restarts_f" == "0" && "$reason_f" != "OOMKilled" ]] && cumple_f="CUMPLE"
  local estado_pos="PASA"; [[ "$cumple_f" != "CUMPLE" ]] && estado_pos="FALLA"
  record "$reto" "positiva" "$reqid" \
    "kubectl -n $ns apply -f criguex/semana-05/${reto}.yaml; sleep 35; kubectl -n $ns get pod reto-02-oom -o json" \
    "CUMPLE (restartCount=0, sin OOMKilled)" "restarts=$restarts_f reason=$reason_f ($cumple_f)" "$estado_pos" \
    "evidencias/semana-05/$TS/$reto/{apply-fix.log,describe-fix.log,status-fix.json}"

  kc -n "$ns" apply --dry-run=server -f "$FIX_BASE/${reto}.yaml" > "$ed/dry-run-server.log" 2>&1
  local dr_rc=$?
  local estado_dr="PASA"; [[ $dr_rc -ne 0 ]] && estado_dr="FALLA"
  record "$reto" "estaticos-dry-run" "El manifiesto corregido debe pasar validacion server-side" \
    "kubectl -n $ns apply --dry-run=server -f criguex/semana-05/${reto}.yaml" "exit 0" "exit $dr_rc" "$estado_dr" \
    "evidencias/semana-05/$TS/$reto/dry-run-server.log"

  kc -n "$ns" delete pod reto-02-oom --grace-period=0 --force --wait=true --timeout=60s > "$ed/delete-fix.log" 2>&1 || true

  # (c) mutante: vuelve a bajar limits.memory (linea 32) Y requests.memory (linea 22) a
  # 8Mi; requests debe mutarse tambien porque k8s rechaza requests > limits (no seria un
  # Pod valido, y no reproduciria el OOM real sino un error de admision distinto).
  log "[$reto] mutante: reintroduciendo limite bajo en copia temporal"
  local mut="$MUT_SCRATCH/${reto}-mutante.yaml"
  cp "$FIX_BASE/${reto}.yaml" "$mut"
  python3 "$QA_ROOT/bin/mutate_line_at.py" "$mut" 22 'memory: "32Mi"' 'memory: "8Mi"' > "$ed/mutate.log" 2>&1
  local mut_rc1=$?
  python3 "$QA_ROOT/bin/mutate_line_at.py" "$mut" 32 'memory: "32Mi"' 'memory: "8Mi"' >> "$ed/mutate.log" 2>&1
  local mut_rc2=$?
  local mut_rc=0
  [[ $mut_rc1 -ne 0 || $mut_rc2 -ne 0 ]] && mut_rc=1
  diff -u "$FIX_BASE/${reto}.yaml" "$mut" > "$ed/diff-mutante.txt" || true
  if [[ $mut_rc -ne 0 ]]; then
    record "$reto" "mutante" "$reqid" "mutate_line_at.py lineas 22 y 32" "mutacion aplicada" "ERROR: $(cat "$ed/mutate.log")" "FALLA" "evidencias/semana-05/$TS/$reto/mutate.log"
  else
    kc -n "$ns" apply -f "$mut" > "$ed/apply-mutante.log" 2>&1
    sleep 20
    kc -n "$ns" describe pod reto-02-oom > "$ed/describe-mutante.log" 2>&1
    pod_status_json "$ns" reto-02-oom > "$ed/status-mutante.json" 2>&1
    local restarts_m reason_m
    restarts_m=$(python3 -c "import json;d=json.load(open('$ed/status-mutante.json'));print(d.get('status',{}).get('containerStatuses',[{}])[0].get('restartCount',0))" 2>/dev/null || echo "0")
    reason_m=$(python3 -c "
import json
d=json.load(open('$ed/status-mutante.json'))
cs=d.get('status',{}).get('containerStatuses',[{}])[0]
ls=cs.get('lastState',{}).get('terminated',{})
st=cs.get('state',{}).get('terminated',{})
print(ls.get('reason') or st.get('reason') or 'ninguno')
" 2>/dev/null || echo "ninguno")
    local cumple_m="NO CUMPLE"; [[ "$restarts_m" == "0" && "$reason_m" != "OOMKilled" ]] && cumple_m="CUMPLE"
    local estado_mut="PASA"; [[ "$cumple_m" != "NO CUMPLE" ]] && estado_mut="FALLA"
    record "$reto" "mutante" "$reqid" \
      "mutate_line_at.py lineas22,32 '32Mi' -> '8Mi'; apply; sleep 20; kubectl get pod -o json (reason)" \
      "NO CUMPLE (mutante detectado = vuelve OOMKilled)" "restarts=$restarts_m reason=$reason_m ($cumple_m)" "$estado_mut" \
      "evidencias/semana-05/$TS/$reto/{mutate.log,diff-mutante.txt,apply-mutante.log,describe-mutante.log,status-mutante.json}"
    kc -n "$ns" delete pod reto-02-oom --grace-period=0 --force --wait=true --timeout=60s > "$ed/delete-mutante.log" 2>&1 || true
  fi

  delete_ns_blocking "$ns"
}

# ============================================================
# Reto 03: security-context-root-bloqueado
# ============================================================
reto03() {
  local reto="03-security-context-root-bloqueado"
  local ns="kcqa2-s05-r03"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local reqid="REQ-03: el Pod debe quedar Running/Ready con runAsNonRoot:true y responder HTTP 200 en su containerPort"

  delete_ns_blocking "$ns"
  kc create ns "$ns" > "$ed/ns-create.log" 2>&1

  # (a) negativa: original (nginx:alpine + runAsNonRoot:true)
  log "[$reto] negativa: aplicando original"
  kc -n "$ns" apply -f "$ORIG_BASE/${reto}.yaml" > "$ed/apply-original.log" 2>&1
  sleep 15
  kc -n "$ns" describe pod reto-03-nonroot > "$ed/describe-original.log" 2>&1
  pod_status_json "$ns" reto-03-nonroot > "$ed/status-original.json" 2>&1
  local waiting_o
  waiting_o=$(python3 -c "
import json
d=json.load(open('$ed/status-original.json'))
cs=d.get('status',{}).get('containerStatuses',[{}])
if not cs: print('sin-containerStatuses')
else: print(cs[0].get('state',{}).get('waiting',{}).get('reason','ninguno'))
" 2>/dev/null || echo "error")
  echo "waiting_reason=$waiting_o" > "$ed/asserts-negativa.txt"
  local cumple_o="CUMPLE"; [[ "$waiting_o" == "CreateContainerConfigError" ]] && cumple_o="NO CUMPLE (pod bloqueado, como se espera)"
  # la aserción medida es "Pod Ready"; con el original debe ser falsa
  local ready_o
  ready_o=$(kc -n "$ns" get pod reto-03-nonroot -o jsonpath='{.status.containerStatuses[0].ready}' 2>/dev/null || echo "")
  [[ -z "$ready_o" ]] && ready_o="false"
  local estado_neg="PASA"; [[ "$ready_o" == "true" ]] && estado_neg="FALLA"
  record "$reto" "negativa" "$reqid" \
    "kubectl -n $ns apply -f 2.reto-roto/${reto}.yaml; sleep 15; kubectl -n $ns describe pod reto-03-nonroot" \
    "NO CUMPLE (Ready=false, waiting.reason=CreateContainerConfigError)" "ready=$ready_o waiting=$waiting_o" "$estado_neg" \
    "evidencias/semana-05/$TS/$reto/{apply-original.log,describe-original.log,status-original.json}"
  kc -n "$ns" delete pod reto-03-nonroot --grace-period=0 --force --wait=true --timeout=60s > "$ed/delete-original.log" 2>&1 || true

  # (b) positiva: corregido (nginxinc/nginx-unprivileged:alpine, puerto 8080)
  log "[$reto] positiva: aplicando corregido"
  kc -n "$ns" apply -f "$FIX_BASE/${reto}.yaml" > "$ed/apply-fix.log" 2>&1
  sleep 15
  kc -n "$ns" describe pod reto-03-nonroot > "$ed/describe-fix.log" 2>&1
  local ready_f
  ready_f=$(kc -n "$ns" get pod reto-03-nonroot -o jsonpath='{.status.containerStatuses[0].ready}' 2>/dev/null || echo "")
  [[ -z "$ready_f" ]] && ready_f="false"
  # prueba de comportamiento real: curl 200 desde un Pod cliente en el mismo namespace
  local pod_ip
  pod_ip=$(kc -n "$ns" get pod reto-03-nonroot -o jsonpath='{.status.podIP}' 2>/dev/null || echo "")
  local http_ok="NO"
  if [[ -n "$pod_ip" ]]; then
    kc -n "$ns" run kcqa2-s05-r03-client --image=busybox:1.36 --restart=Never --command \
      -- sh -c "wget -S -T 5 -O- http://$pod_ip:8080/ 2>&1" > "$ed/client-run.log" 2>&1
    sleep 8
    kc -n "$ns" logs kcqa2-s05-r03-client > "$ed/client-logs.log" 2>&1
    grep -q "HTTP/1.1 200" "$ed/client-logs.log" && http_ok="SI"
    kc -n "$ns" delete pod kcqa2-s05-r03-client --grace-period=0 --force --wait=true --timeout=60s > "$ed/delete-client.log" 2>&1 || true
  fi
  echo "ready=$ready_f pod_ip=$pod_ip http_200=$http_ok" > "$ed/asserts-positiva.txt"
  local cumple_f="NO CUMPLE"; [[ "$ready_f" == "true" && "$http_ok" == "SI" ]] && cumple_f="CUMPLE"
  local estado_pos="PASA"; [[ "$cumple_f" != "CUMPLE" ]] && estado_pos="FALLA"
  record "$reto" "positiva" "$reqid" \
    "kubectl -n $ns apply -f criguex/semana-05/${reto}.yaml; sleep 15; kubectl run cliente busybox -- wget -S http://<podIP>:8080/" \
    "CUMPLE (Ready=true y HTTP/1.1 200 desde el cliente)" "ready=$ready_f http_200=$http_ok ($cumple_f)" "$estado_pos" \
    "evidencias/semana-05/$TS/$reto/{apply-fix.log,describe-fix.log,client-run.log,client-logs.log}"

  kc -n "$ns" apply --dry-run=server -f "$FIX_BASE/${reto}.yaml" > "$ed/dry-run-server.log" 2>&1
  local dr_rc=$?
  local estado_dr="PASA"; [[ $dr_rc -ne 0 ]] && estado_dr="FALLA"
  record "$reto" "estaticos-dry-run" "El manifiesto corregido debe pasar validacion server-side" \
    "kubectl -n $ns apply --dry-run=server -f criguex/semana-05/${reto}.yaml" "exit 0" "exit $dr_rc" "$estado_dr" \
    "evidencias/semana-05/$TS/$reto/dry-run-server.log"

  kc -n "$ns" delete pod reto-03-nonroot --grace-period=0 --force --wait=true --timeout=60s > "$ed/delete-fix.log" 2>&1 || true

  # (c) mutante: revierte la imagen a nginx:alpine (vuelve a arrancar como root)
  log "[$reto] mutante: reintroduciendo imagen root en copia temporal"
  local mut="$MUT_SCRATCH/${reto}-mutante.yaml"
  cp "$FIX_BASE/${reto}.yaml" "$mut"
  python3 "$QA_ROOT/bin/mutate_line_at.py" "$mut" 21 "image: nginxinc/nginx-unprivileged:alpine" "image: nginx:alpine" > "$ed/mutate.log" 2>&1
  local mut_rc=$?
  diff -u "$FIX_BASE/${reto}.yaml" "$mut" > "$ed/diff-mutante.txt" || true
  if [[ $mut_rc -ne 0 ]]; then
    record "$reto" "mutante" "$reqid" "mutate_line_at.py linea 21" "mutacion aplicada" "ERROR: $(cat "$ed/mutate.log")" "FALLA" "evidencias/semana-05/$TS/$reto/mutate.log"
  else
    kc -n "$ns" apply -f "$mut" > "$ed/apply-mutante.log" 2>&1
    sleep 15
    kc -n "$ns" describe pod reto-03-nonroot > "$ed/describe-mutante.log" 2>&1
    local ready_m
    ready_m=$(kc -n "$ns" get pod reto-03-nonroot -o jsonpath='{.status.containerStatuses[0].ready}' 2>/dev/null || echo "")
    [[ -z "$ready_m" ]] && ready_m="false"
    local cumple_m="NO CUMPLE"; [[ "$ready_m" == "true" ]] && cumple_m="CUMPLE"
    local estado_mut="PASA"; [[ "$cumple_m" != "NO CUMPLE" ]] && estado_mut="FALLA"
    record "$reto" "mutante" "$reqid" \
      "mutate_line_at.py linea21 nginxinc/nginx-unprivileged:alpine -> nginx:alpine; apply; sleep 15; kubectl get pod" \
      "NO CUMPLE (mutante detectado = vuelve Ready=false/CreateContainerConfigError)" "ready=$ready_m ($cumple_m)" "$estado_mut" \
      "evidencias/semana-05/$TS/$reto/{mutate.log,diff-mutante.txt,apply-mutante.log,describe-mutante.log}"
    kc -n "$ns" delete pod reto-03-nonroot --grace-period=0 --force --wait=true --timeout=60s > "$ed/delete-mutante.log" 2>&1 || true
  fi

  delete_ns_blocking "$ns"
}

# ============================================================
# Reto 04: rbac-permisos-insuficientes (namespace 'default', no se borra)
# ============================================================
reto04() {
  local reto="04-rbac-permisos-insuficientes"
  local ns="default"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local reqid="REQ-04: el ServiceAccount auditor-reto-04 debe poder 'get' y 'list' pods en el namespace default"
  local as="system:serviceaccount:default:auditor-reto-04"

  kc -n "$ns" delete role auditor-pods-role --ignore-not-found --wait=true --timeout=30s > "$ed/cleanup-previo.log" 2>&1
  kc -n "$ns" delete rolebinding auditor-pods-binding --ignore-not-found --wait=true --timeout=30s >> "$ed/cleanup-previo.log" 2>&1
  kc -n "$ns" delete serviceaccount auditor-reto-04 --ignore-not-found --wait=true --timeout=30s >> "$ed/cleanup-previo.log" 2>&1

  # (a) negativa: original (Role sobre configmaps/create)
  log "[$reto] negativa: aplicando original"
  kc apply -f "$ORIG_BASE/${reto}.yaml" > "$ed/apply-original.log" 2>&1
  sleep 3
  kc auth can-i list pods --as="$as" -n "$ns" > "$ed/can-i-list-original.log" 2>&1
  local caniO
  caniO=$(cat "$ed/can-i-list-original.log")
  local estado_neg="PASA"; [[ "$caniO" == "yes" ]] && estado_neg="FALLA"
  record "$reto" "negativa" "$reqid" \
    "kubectl apply -f 2.reto-roto/${reto}.yaml; kubectl auth can-i list pods --as=$as -n $ns" \
    "no" "$caniO" "$estado_neg" "evidencias/semana-05/$TS/$reto/{apply-original.log,can-i-list-original.log}"

  # (b) positiva: corregido (Role sobre pods/get,list)
  log "[$reto] positiva: aplicando corregido"
  kc apply -f "$FIX_BASE/${reto}.yaml" > "$ed/apply-fix.log" 2>&1
  sleep 3
  kc auth can-i list pods --as="$as" -n "$ns" > "$ed/can-i-list-fix.log" 2>&1
  kc auth can-i get pods --as="$as" -n "$ns" > "$ed/can-i-get-fix.log" 2>&1
  local caniListF caniGetF
  caniListF=$(cat "$ed/can-i-list-fix.log")
  caniGetF=$(cat "$ed/can-i-get-fix.log")
  local estado_pos="PASA"; [[ "$caniListF" != "yes" || "$caniGetF" != "yes" ]] && estado_pos="FALLA"
  record "$reto" "positiva" "$reqid" \
    "kubectl apply -f criguex/semana-05/${reto}.yaml; kubectl auth can-i list|get pods --as=$as -n $ns" \
    "yes / yes" "list=$caniListF get=$caniGetF" "$estado_pos" \
    "evidencias/semana-05/$TS/$reto/{apply-fix.log,can-i-list-fix.log,can-i-get-fix.log}"

  kc apply --dry-run=server -f "$FIX_BASE/${reto}.yaml" > "$ed/dry-run-server.log" 2>&1
  local dr_rc=$?
  local estado_dr="PASA"; [[ $dr_rc -ne 0 ]] && estado_dr="FALLA"
  record "$reto" "estaticos-dry-run" "El manifiesto corregido debe pasar validacion server-side" \
    "kubectl apply --dry-run=server -f criguex/semana-05/${reto}.yaml" "exit 0" "exit $dr_rc" "$estado_dr" \
    "evidencias/semana-05/$TS/$reto/dry-run-server.log"

  # (c) mutante: revierte resources/verbs del Role en una copia temporal
  log "[$reto] mutante: reintroduciendo Role roto en copia temporal"
  local mut="$MUT_SCRATCH/${reto}-mutante.yaml"
  cp "$FIX_BASE/${reto}.yaml" "$mut"
  python3 "$QA_ROOT/bin/mutate_line_at.py" "$mut" 24 'resources: ["pods"]' 'resources: ["configmaps"]' > "$ed/mutate.log" 2>&1
  local mut_rc1=$?
  python3 "$QA_ROOT/bin/mutate_line_at.py" "$mut" 25 'verbs: ["get", "list"]' 'verbs: ["create"]' >> "$ed/mutate.log" 2>&1
  local mut_rc2=$?
  diff -u "$FIX_BASE/${reto}.yaml" "$mut" > "$ed/diff-mutante.txt" || true
  if [[ $mut_rc1 -ne 0 || $mut_rc2 -ne 0 ]]; then
    record "$reto" "mutante" "$reqid" "mutate_line_at.py lineas 24 y 25" "mutacion aplicada" "ERROR: $(cat "$ed/mutate.log")" "FALLA" "evidencias/semana-05/$TS/$reto/mutate.log"
  else
    kc apply -f "$mut" > "$ed/apply-mutante.log" 2>&1
    sleep 3
    kc auth can-i list pods --as="$as" -n "$ns" > "$ed/can-i-list-mutante.log" 2>&1
    local caniM
    caniM=$(cat "$ed/can-i-list-mutante.log")
    local estado_mut="PASA"; [[ "$caniM" == "yes" ]] && estado_mut="FALLA"
    record "$reto" "mutante" "$reqid" \
      "mutate_line_at.py lineas24-25 revierte a configmaps/create; apply; kubectl auth can-i list pods" \
      "no (mutante detectado)" "$caniM" "$estado_mut" \
      "evidencias/semana-05/$TS/$reto/{mutate.log,diff-mutante.txt,apply-mutante.log,can-i-list-mutante.log}"
  fi

  # limpieza final: solo los objetos creados, el namespace 'default' no se borra
  kc -n "$ns" delete role auditor-pods-role --ignore-not-found --wait=true --timeout=30s > "$ed/cleanup-final.log" 2>&1
  kc -n "$ns" delete rolebinding auditor-pods-binding --ignore-not-found --wait=true --timeout=30s >> "$ed/cleanup-final.log" 2>&1
  kc -n "$ns" delete serviceaccount auditor-reto-04 --ignore-not-found --wait=true --timeout=30s >> "$ed/cleanup-final.log" 2>&1
}

# ============================================================
# MAIN
# ============================================================
log "=== Semana 05 QA — contexto $CTX — evidencia en $EVID ==="
entorno_snapshot

log "--- salud previa del clúster ---"
kc get nodes > "$EVID/salud-previa-nodos.log" 2>&1
cat "$EVID/salud-previa-nodos.log"
READY_COUNT=$(grep -c " Ready " "$EVID/salud-previa-nodos.log" || true)
if [[ "$READY_COUNT" -lt 2 ]]; then
  log "CLUSTER NO SANO (menos de 2 nodos Ready). ABORTANDO sin tocar nada mas."
  record "pre-chequeo" "salud-cluster" "kind-kubecafe2 debe tener 2 nodos Ready" "kubectl --context $CTX get nodes" "2 Ready" "$READY_COUNT Ready" "FALLA" "evidencias/semana-05/$TS/salud-previa-nodos.log"
  exit 2
fi
record "pre-chequeo" "salud-cluster" "kind-kubecafe2 debe tener 2 nodos Ready" "kubectl --context $CTX get nodes" "2 Ready" "$READY_COUNT Ready" "PASA" "evidencias/semana-05/$TS/salud-previa-nodos.log"

run_official_validator
run_yamllint

reto01
reto02
reto03
reto04

log "--- salud posterior del clúster ---"
kc get nodes > "$EVID/salud-posterior-nodos.log" 2>&1
cat "$EVID/salud-posterior-nodos.log"

cp "$RESULTS_NDJSON" "$EVID/resultados.ndjson"
python3 - "$RESULTS_NDJSON" "$EVID/resultados.json" <<'PYEOF'
import json, sys
src, dst = sys.argv[1:3]
rows = [json.loads(l) for l in open(src) if l.strip()]
with open(dst, "w", encoding="utf-8") as f:
    json.dump(rows, f, ensure_ascii=False, indent=2)
PYEOF

TOTAL=$(python3 -c "import json;print(len(json.load(open('$EVID/resultados.json'))))")
FALLAS=$(python3 -c "import json;rows=json.load(open('$EVID/resultados.json'));print(sum(1 for r in rows if r['estado']=='FALLA'))")
log "=== RESUMEN: $TOTAL casos, $FALLAS en FALLA ==="

if [[ "$OVERALL_OK" -eq 1 ]]; then
  log "RESULTADO GLOBAL: OK (todo paso)"
  exit 0
else
  log "RESULTADO GLOBAL: FALLA (revisar $EVID/resultados.json)"
  exit 1
fi
