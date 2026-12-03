#!/usr/bin/env bash
# ~/k8s/kubecafe-qa/qa/semana-02/run.sh
#
# Arnes QA reproducible de la Semana 02 (Deployments, Replicas y Autorreparacion) del
# workshop "De Cero a Capitan en Kubernetes", para la copia de criguex en el fork.
#
# Idempotente: se puede correr varias veces seguidas y debe dar el MISMO resultado.
# Termina con 'exit 0' SOLO si todo paso (validador oficial + negativa/positiva/mutante).
#
# Por cada reto corre, dentro de un namespace propio 'kcqa-s02-rNN-<caso>' (se borra y se
# vuelve a crear entre etapas para no reusar objetos con el mismo nombre, y se borra al
# terminar el reto):
#   (a) negativa    : aplicar el ORIGINAL roto -> la aserción debe NO cumplirse
#   (b) diagnostico : comando exacto que revela la causa raiz
#   (c) positiva    : aplicar el CORREGIDO (copia de criguex) -> la aserción debe cumplirse
#                      (rollout completo, N/N Ready)
#   (d) mutante(s)  : copia temporal del corregido con el defecto reintroducido -> debe NO
#                      cumplirse de nuevo (mutante MUERTO/detectado)
#
# El reto 02 ademas corre el FLUJO COMPLETO de rollback pedido explicitamente: desplegar la
# version buena, actualizar en caliente a la version rota, comprobar que el rollout queda
# atascado SIN tumbar las replicas sanas (maxUnavailable), y deshacer con 'rollout undo'.
#
# Todo lo que crea este script usa el prefijo 'kcqa-' en namespaces y se limpia al inicio y
# al final. NUNCA toca el cluster kind 'kubecafe' como tal, ni otros namespaces, ni
# contenedores Docker de otros proyectos en la misma maquina.

set -uo pipefail

QA_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FORK="${FORK:-$HOME/k8s/Fundamentos-Kubernetes}"
ORIG_BASE="$FORK/semana-02-deployments/2.reto-roto"
FIX_BASE="$FORK/aportes-comunidad/soluciones-retos/criguex/semana-02"
export PATH="$QA_ROOT/bin:$HOME/.local/bin:$PATH"

TS="$(date +%Y%m%d-%H%M%S)"
EVID="$QA_ROOT/evidencias/semana-02/$TS"
MUT_SCRATCH="$QA_ROOT/mutantes-tmp/semana-02"
DOCS_DIR="$QA_ROOT/docs/semana-02"
mkdir -p "$EVID" "$MUT_SCRATCH" "$DOCS_DIR"

RESULTS_NDJSON="$EVID/_resultados.ndjson"
: > "$RESULTS_NDJSON"

OVERALL_OK=1

log() { echo "[$(date '+%H:%M:%S')] $*"; }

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
fresh_ns() { delete_ns "$1"; create_ns "$1"; }

deploy_ready() { kubectl get deploy "$2" -n "$1" -o jsonpath='{.status.readyReplicas}' 2>/dev/null; }
deploy_available() { kubectl get deploy "$2" -n "$1" -o jsonpath='{.status.availableReplicas}' 2>/dev/null; }
deploy_exists() { kubectl get deploy "$2" -n "$1" >/dev/null 2>&1 && echo "true" || echo "false"; }

cleanup_all_ns() {
  local names
  names="$(kubectl get ns -o name 2>/dev/null | grep -E 'namespace/kcqa-s02-' | sed 's#namespace/##' || true)"
  if [[ -n "$names" ]]; then
    echo "$names" | while read -r n; do delete_ns "$n"; done
  fi
}

warmup_images() {
  local ns="kcqa-s02-warmup"
  fresh_ns "$ns"
  for node in kubecafe-worker kubecafe-worker2; do
    for img in nginx:alpine nginx:1.27-alpine; do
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

# ============================================================
# Validador oficial
# ============================================================
run_official_validator() {
  log "Validador oficial: verificar-reto.sh criguex semana-02"
  ( cd "$FORK" && bash scripts/verificar-reto.sh criguex semana-02 ) > "$EVID/validador-oficial.log" 2>&1
  local verif_rc=$?
  echo "exit code verificar-reto.sh: $verif_rc" >> "$EVID/validador-oficial.log"

  log "evaluateUserProgress('criguex', discoverOfficialChallenges())"
  ( cd "$FORK" && node - <<'EOF'
const { discoverOfficialChallenges, evaluateUserProgress } = require('./scripts/generar-asistentes.js');
const official = discoverOfficialChallenges();
const result = evaluateUserProgress('criguex', official);
const semana02 = result.detailedReport.find(r => r.weekKey === 'semana-02');
console.log(JSON.stringify({ semana02, points: result.points, rango: result.rango }, null, 2));
if (!semana02 || !semana02.isComplete || semana02.solvedCount !== 4) {
  console.log('RESULTADO: FALLA, no esta 4/4');
  process.exitCode = 1;
} else {
  console.log('RESULTADO: OK 4/4 semana-02 completa');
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
  record "validador-oficial" "oficial" "Validador del bot (generar-asistentes.js) debe reportar 4/4 en semana-02" \
    "bash scripts/verificar-reto.sh criguex semana-02 && node evaluateUserProgress + test-validadores.js" \
    "exit 0 en los 3 (4/4)" "verif=$verif_rc eval=$eval_rc smoke=$smoke_rc" "$estado" \
    "evidencias/semana-02/$TS/{validador-oficial.log,evaluateUserProgress.log,test-validadores.log}"
}

# ============================================================
# Chequeos estaticos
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
  ( cd "$FORK" && for f in aportes-comunidad/soluciones-retos/criguex/semana-02/*.yaml; do
      echo "--- $f ---" >> "$ed/yamllint.log"
      yamllint -c .yamllint.yml "$f" >> "$ed/yamllint.log" 2>&1
      echo "exit=$?" >> "$ed/yamllint.log"
    done )
  if grep -q "^exit=[1-9]" "$ed/yamllint.log"; then ok=0; fi

  local estado="PASA"; [[ $ok -eq 0 ]] && estado="FALLA"
  record "estaticos" "dry-run+yamllint" "Los 4 YAML corregidos deben pasar kubectl apply --dry-run=server y yamllint -c .yamllint.yml" \
    "kubectl apply --dry-run=server -f <archivo>; yamllint -c .yamllint.yml <archivo>" \
    "exit 0 en todos" "ver logs (ok=$ok)" "$estado" "evidencias/semana-02/$TS/00-estaticos/{dry-run-server.log,yamllint.log}"
}

# ============================================================
# Reto 01: deployment-selector-roto
# ============================================================
reto01() {
  local reto="01-deployment-selector-roto"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s02-r01-deploy-selector"
  local reqid="REQ-01: el Deployment reto-01-selector debe aplicarse y llegar a 3/3 Ready con selector y template.labels coincidentes"

  fresh_ns "$ns"

  # (a) negativa
  kubectl apply -n "$ns" -f "$ORIG_BASE/01-deployment-selector-roto.yaml" > "$ed/negativa.log" 2>&1
  local rc_orig=$?
  echo "exit apply: $rc_orig" >> "$ed/negativa.log"
  kubectl get deploy,rs,pods -n "$ns" >> "$ed/negativa.log" 2>&1
  local cumple="CUMPLE"; [[ $rc_orig -ne 0 ]] && cumple="NO CUMPLE"
  local estado="PASA"; [[ "$cumple" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "kubectl apply -f 01-deployment-selector-roto.yaml (original) -n $ns" \
    "NO CUMPLE (el API server rechaza el Deployment: selector no coincide con template.labels)" "$cumple (exit=$rc_orig)" "$estado" "evidencias/semana-02/$TS/$reto/negativa.log"

  # (b) diagnostico
  cp "$ed/negativa.log" "$ed/diagnostico.log"

  # (c) positiva
  fresh_ns "$ns"
  kubectl apply -n "$ns" -f "$FIX_BASE/01-deployment-selector-roto.yaml" > "$ed/positiva.log" 2>&1
  kubectl rollout status deployment/reto-01-selector -n "$ns" --timeout=60s >> "$ed/positiva.log" 2>&1
  local rc_rollout=$?
  local ready; ready="$(deploy_ready "$ns" reto-01-selector)"
  kubectl get deploy,pods -n "$ns" -o wide >> "$ed/positiva.log" 2>&1
  echo "rollout rc=$rc_rollout ready=$ready" >> "$ed/positiva.log"
  local cumple_fix="NO CUMPLE"; [[ $rc_rollout -eq 0 && "$ready" == "3" ]] && cumple_fix="CUMPLE"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "kubectl apply -f 01-deployment-selector-roto.yaml (criguex) -n $ns; kubectl rollout status --timeout=60s" \
    "CUMPLE (rollout completo, 3/3 Ready)" "$cumple_fix (rollout_rc=$rc_rollout ready=$ready)" "$estado" "evidencias/semana-02/$TS/$reto/positiva.log"

  # (d) mutante: revertir la etiqueta del template
  fresh_ns "$ns"
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp "$FIX_BASE/01-deployment-selector-roto.yaml" "$mdir/deploy.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/deploy.yaml" \
    'app: cafeteriamovil-api' \
    '        # MUTANTE QA: se revierte el fix -> vuelve la etiqueta que no coincide con el selector' \
    '        app: etiqueta-equivocada-web' > "$ed/mutante.log" 2>&1
  kubectl apply -n "$ns" -f "$mdir/deploy.yaml" >> "$ed/mutante.log" 2>&1
  local rc_mut=$?
  echo "exit apply: $rc_mut" >> "$ed/mutante.log"
  local cumple_mut="CUMPLE"; [[ $rc_mut -ne 0 ]] && cumple_mut="NO CUMPLE"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "revertir template.metadata.labels.app a 'etiqueta-equivocada-web' en copia temporal; kubectl apply" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: rechazo del API server por selector)" "$cumple_mut (exit=$rc_mut)" "$estado" "evidencias/semana-02/$TS/$reto/mutante.log"

  delete_ns "$ns"
}

# ============================================================
# Reto 02: deployment-imagen-caida-rollback (+ flujo completo de rollback)
# ============================================================
reto02() {
  local reto="02-deployment-imagen-caida-rollback"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s02-r02-deploy-rollback"
  local reqid="REQ-02: el Deployment reto-02-imagen debe llegar a 3/3 Ready con una imagen valida, y un rollback debe poder recuperar esa version buena sin perder disponibilidad"

  fresh_ns "$ns"

  # (a) negativa: original fresco (sin revision previa buena)
  kubectl apply -n "$ns" -f "$ORIG_BASE/02-deployment-imagen-caida-rollback.yaml" > "$ed/negativa.log" 2>&1
  sleep 15
  kubectl get deploy,pods -n "$ns" -o wide >> "$ed/negativa.log" 2>&1
  local ready_orig; ready_orig="$(deploy_ready "$ns" reto-02-imagen)"
  echo "readyReplicas original tras 15s: '$ready_orig'" >> "$ed/negativa.log"
  local cumple="CUMPLE"; [[ "$ready_orig" != "3" ]] && cumple="NO CUMPLE"
  local estado="PASA"; [[ "$cumple" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "kubectl apply -f 02-deployment-imagen-caida-rollback.yaml (original) -n $ns; sleep 15; readyReplicas" \
    "NO CUMPLE (0/3 Ready, Pods en ImagePullBackOff)" "$cumple (ready=$ready_orig)" "$estado" "evidencias/semana-02/$TS/$reto/negativa.log"

  # (b) diagnostico
  { echo "--- describe de un pod roto ---"; local pod; pod="$(kubectl get pods -n "$ns" -l app=tienda-online -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)"; kubectl describe pod "$pod" -n "$ns" 2>&1 | tail -10; } > "$ed/diagnostico.log"

  # (c) positiva (fix simple, revision 1 buena - se deja viva para el flujo de rollback)
  fresh_ns "$ns"
  kubectl apply -n "$ns" -f "$FIX_BASE/02-deployment-imagen-caida-rollback.yaml" > "$ed/positiva.log" 2>&1
  kubectl rollout status deployment/reto-02-imagen -n "$ns" --timeout=60s >> "$ed/positiva.log" 2>&1
  local rc_rollout=$?
  local ready_fix; ready_fix="$(deploy_ready "$ns" reto-02-imagen)"
  kubectl get deploy,pods -n "$ns" -o wide >> "$ed/positiva.log" 2>&1
  echo "rollout rc=$rc_rollout ready=$ready_fix" >> "$ed/positiva.log"
  local cumple_fix="NO CUMPLE"; [[ $rc_rollout -eq 0 && "$ready_fix" == "3" ]] && cumple_fix="CUMPLE"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "kubectl apply -f 02-deployment-imagen-caida-rollback.yaml (criguex) -n $ns; kubectl rollout status --timeout=60s" \
    "CUMPLE (rollout completo, 3/3 Ready)" "$cumple_fix (rollout_rc=$rc_rollout ready=$ready_fix)" "$estado" "evidencias/semana-02/$TS/$reto/positiva.log"

  # (e1) flujo de rollback - paso 1: actualizar en caliente a la imagen rota (revision 2)
  kubectl set image deployment/reto-02-imagen app=nginx:version-fantasma-prod-999 -n "$ns" > "$ed/rollback-01-set-image.log" 2>&1
  sleep 6
  kubectl get deploy,pods -n "$ns" -o wide >> "$ed/rollback-01-set-image.log" 2>&1
  local running_old; running_old="$(kubectl get pods -n "$ns" -l app=tienda-online --field-selector=status.phase=Running -o name 2>/dev/null | wc -l)"
  echo "pods Running (de la revision buena) a los 6s de iniciar el update: $running_old" >> "$ed/rollback-01-set-image.log"
  local cumple_upd="NO CUMPLE"; [[ "$running_old" -ge 3 ]] && cumple_upd="CUMPLE"
  estado="PASA"; [[ "$cumple_upd" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "rollback-update-no-tumba-sanas" "$reqid" "kubectl set image deployment/reto-02-imagen app=nginx:version-fantasma-prod-999 -n $ns; sleep 6; contar Pods Running" \
    "CUMPLE (las 3 replicas sanas de la revision 1 siguen Running mientras entra la revision 2 rota)" "$cumple_upd (running=$running_old)" "$estado" "evidencias/semana-02/$TS/$reto/rollback-01-set-image.log"

  # (e2) flujo de rollback - paso 2: el rollout queda atascado (no completa)
  kubectl rollout status deployment/reto-02-imagen -n "$ns" --timeout=15s > "$ed/rollback-02-stuck.log" 2>&1
  local rc_stuck=$?
  echo "exit rollout status: $rc_stuck (se espera != 0, atascado)" >> "$ed/rollback-02-stuck.log"
  kubectl get deploy reto-02-imagen -n "$ns" -o wide >> "$ed/rollback-02-stuck.log" 2>&1
  local avail_stuck; avail_stuck="$(deploy_available "$ns" reto-02-imagen)"
  echo "availableReplicas mientras esta atascado: $avail_stuck" >> "$ed/rollback-02-stuck.log"
  local cumple_stuck="CUMPLE"; [[ $rc_stuck -eq 0 ]] && cumple_stuck="NO CUMPLE"
  estado="PASA"; [[ "$cumple_stuck" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "rollback-stuck" "$reqid" "kubectl rollout status deployment/reto-02-imagen -n $ns --timeout=15s" \
    "CUMPLE (el rollout NO completa: timeout, el Deployment queda atascado por la imagen rota)" "$cumple_stuck (exit=$rc_stuck, availableReplicas=$avail_stuck)" "$estado" "evidencias/semana-02/$TS/$reto/rollback-02-stuck.log"

  # (e3) flujo de rollback - paso 3: historial de revisiones (informativo)
  kubectl rollout history deployment/reto-02-imagen -n "$ns" > "$ed/rollback-03-history.log" 2>&1
  record "$reto" "rollback-history" "$reqid" "kubectl rollout history deployment/reto-02-imagen -n $ns" \
    "2 revisiones (1=buena, 2=rota)" "ver evidencias/semana-02/$TS/$reto/rollback-03-history.log" "INFO" "evidencias/semana-02/$TS/$reto/rollback-03-history.log"

  # (e4) flujo de rollback - paso 4: deshacer y recuperar 3/3 Ready
  kubectl rollout undo deployment/reto-02-imagen -n "$ns" > "$ed/rollback-04-undo.log" 2>&1
  kubectl rollout status deployment/reto-02-imagen -n "$ns" --timeout=60s >> "$ed/rollback-04-undo.log" 2>&1
  local rc_undo=$?
  local ready_undo; ready_undo="$(deploy_ready "$ns" reto-02-imagen)"
  kubectl get deploy,pods -n "$ns" -o wide >> "$ed/rollback-04-undo.log" 2>&1
  echo "rollout rc=$rc_undo ready=$ready_undo tras 'rollout undo'" >> "$ed/rollback-04-undo.log"
  local cumple_undo="NO CUMPLE"; [[ $rc_undo -eq 0 && "$ready_undo" == "3" ]] && cumple_undo="CUMPLE"
  estado="PASA"; [[ "$cumple_undo" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "rollback-undo" "$reqid" "kubectl rollout undo deployment/reto-02-imagen -n $ns; kubectl rollout status --timeout=60s" \
    "CUMPLE (tras el rollback vuelve a 3/3 Ready con la imagen buena)" "$cumple_undo (rollout_rc=$rc_undo ready=$ready_undo)" "$estado" "evidencias/semana-02/$TS/$reto/rollback-04-undo.log"

  # (d) mutante (estandar): copia temporal con la imagen rota, en namespace limpio
  fresh_ns "$ns"
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp "$FIX_BASE/02-deployment-imagen-caida-rollback.yaml" "$mdir/deploy.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/deploy.yaml" \
    'image: nginx:alpine' \
    '          # MUTANTE QA: se revierte el fix -> vuelve la imagen fantasma inexistente' \
    '          image: nginx:version-fantasma-prod-999' > "$ed/mutante.log" 2>&1
  kubectl apply -n "$ns" -f "$mdir/deploy.yaml" >> "$ed/mutante.log" 2>&1
  kubectl rollout status deployment/reto-02-imagen -n "$ns" --timeout=15s >> "$ed/mutante.log" 2>&1
  local rc_mut=$?
  kubectl get deploy,pods -n "$ns" -o wide >> "$ed/mutante.log" 2>&1
  local cumple_mut="NO CUMPLE"; [[ $rc_mut -eq 0 ]] && cumple_mut="CUMPLE"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "revertir image a nginx:version-fantasma-prod-999 en copia temporal; kubectl apply; kubectl rollout status --timeout=15s" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: el rollout no completa)" "$cumple_mut (rollout_rc=$rc_mut)" "$estado" "evidencias/semana-02/$TS/$reto/mutante.log"

  delete_ns "$ns"
}

# ============================================================
# Reto 03: deployment-estrategia-invalida
# ============================================================
reto03() {
  local reto="03-deployment-estrategia-invalida"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s02-r03-deploy-estrategia"
  local reqid="REQ-03: el Deployment reto-03-estrategia debe aplicarse con una estrategia RollingUpdate valida (type + rollingUpdate.maxSurge/maxUnavailable) y completar un rolling update real"

  fresh_ns "$ns"

  # (a) negativa
  kubectl apply -n "$ns" -f "$ORIG_BASE/03-deployment-estrategia-invalida.yaml" > "$ed/negativa.log" 2>&1
  local rc_orig=$?
  echo "exit apply: $rc_orig" >> "$ed/negativa.log"
  local cumple="CUMPLE"; [[ $rc_orig -ne 0 ]] && cumple="NO CUMPLE"
  local estado="PASA"; [[ "$cumple" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "kubectl apply -f 03-deployment-estrategia-invalida.yaml (original) -n $ns" \
    "NO CUMPLE (el API server rechaza el Deployment: campos de estrategia mal anidados)" "$cumple (exit=$rc_orig)" "$estado" "evidencias/semana-02/$TS/$reto/negativa.log"

  # (b) diagnostico
  cp "$ed/negativa.log" "$ed/diagnostico.log"

  # (c) positiva: aplica + rollout inicial + estrategia correcta en el objeto + un rolling update REAL
  fresh_ns "$ns"
  kubectl apply -n "$ns" -f "$FIX_BASE/03-deployment-estrategia-invalida.yaml" > "$ed/positiva.log" 2>&1
  kubectl rollout status deployment/reto-03-estrategia -n "$ns" --timeout=60s >> "$ed/positiva.log" 2>&1
  local rc_rollout=$?
  local ready1; ready1="$(deploy_ready "$ns" reto-03-estrategia)"
  local strategy_json; strategy_json="$(kubectl get deploy reto-03-estrategia -n "$ns" -o jsonpath='{.spec.strategy}' 2>/dev/null)"
  echo "rollout inicial rc=$rc_rollout ready=$ready1 strategy=$strategy_json" >> "$ed/positiva.log"
  local strategy_ok="NO"; [[ "$strategy_json" == *'"type":"RollingUpdate"'* && "$strategy_json" == *'"maxSurge":1'* && "$strategy_json" == *'"maxUnavailable":0'* ]] && strategy_ok="SI"

  # rolling update real: cambiar a un tag valido distinto para disparar una nueva revision
  kubectl set image deployment/reto-03-estrategia catalogo-svc=nginx:1.27-alpine -n "$ns" >> "$ed/positiva.log" 2>&1
  kubectl rollout status deployment/reto-03-estrategia -n "$ns" --timeout=60s >> "$ed/positiva.log" 2>&1
  local rc_update=$?
  local ready2; ready2="$(deploy_ready "$ns" reto-03-estrategia)"
  kubectl get deploy,pods -n "$ns" -o wide >> "$ed/positiva.log" 2>&1
  echo "rolling update con la estrategia corregida: rc=$rc_update ready=$ready2" >> "$ed/positiva.log"

  local cumple_fix="NO CUMPLE"
  [[ $rc_rollout -eq 0 && "$ready1" == "2" && "$strategy_ok" == "SI" && $rc_update -eq 0 && "$ready2" == "2" ]] && cumple_fix="CUMPLE"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "kubectl apply -f 03-...yaml (criguex) -n $ns; rollout status; kubectl set image (tag valido); rollout status de nuevo" \
    "CUMPLE (2/2 Ready, strategy=RollingUpdate maxSurge=1/maxUnavailable=0, y el rolling update posterior completa)" \
    "$cumple_fix (rollout1_rc=$rc_rollout ready1=$ready1 strategy_ok=$strategy_ok rollout2_rc=$rc_update ready2=$ready2)" "$estado" "evidencias/semana-02/$TS/$reto/positiva.log"

  # (d) mutante: revertir el valor/casing de 'type'
  fresh_ns "$ns"
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp "$FIX_BASE/03-deployment-estrategia-invalida.yaml" "$mdir/deploy.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/deploy.yaml" \
    'type: RollingUpdate' \
    '    # MUTANTE QA: se revierte el fix -> vuelve el valor mal escrito del tipo de estrategia' \
    '    type: Rollingupdates' > "$ed/mutante.log" 2>&1
  kubectl apply -n "$ns" -f "$mdir/deploy.yaml" >> "$ed/mutante.log" 2>&1
  local rc_mut=$?
  echo "exit apply: $rc_mut" >> "$ed/mutante.log"
  local cumple_mut="CUMPLE"; [[ $rc_mut -ne 0 ]] && cumple_mut="NO CUMPLE"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "revertir strategy.type a 'Rollingupdates' en copia temporal; kubectl apply" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: valor de enum invalido)" "$cumple_mut (exit=$rc_mut)" "$estado" "evidencias/semana-02/$TS/$reto/mutante.log"

  delete_ns "$ns"
}

# ============================================================
# Reto 04: deployment-yaml-identacion
# ============================================================
reto04() {
  local reto="04-deployment-yaml-identacion"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s02-r04-deploy-yaml"
  local reqid="REQ-04: kubectl apply debe aceptar el manifiesto y el Deployment reto-04-estructura debe llegar a 2/2 Ready"

  fresh_ns "$ns"

  # (a) negativa
  kubectl apply -n "$ns" -f "$ORIG_BASE/04-deployment-yaml-identacion.yaml" > "$ed/negativa.log" 2>&1
  local rc_orig=$?
  echo "exit apply: $rc_orig" >> "$ed/negativa.log"
  local cumple="CUMPLE"; [[ $rc_orig -ne 0 ]] && cumple="NO CUMPLE"
  local estado="PASA"; [[ "$cumple" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "kubectl apply -f 04-deployment-yaml-identacion.yaml (original) -n $ns" \
    "NO CUMPLE (el API server rechaza el manifiesto: apiVersion/indentacion invalidos)" "$cumple (exit=$rc_orig)" "$estado" "evidencias/semana-02/$TS/$reto/negativa.log"

  # (b) diagnostico
  cp "$ed/negativa.log" "$ed/diagnostico.log"

  # (c) positiva
  fresh_ns "$ns"
  kubectl apply -n "$ns" -f "$FIX_BASE/04-deployment-yaml-identacion.yaml" > "$ed/positiva.log" 2>&1
  kubectl rollout status deployment/reto-04-estructura -n "$ns" --timeout=60s >> "$ed/positiva.log" 2>&1
  local rc_rollout=$?
  local ready; ready="$(deploy_ready "$ns" reto-04-estructura)"
  kubectl get deploy,pods -n "$ns" -o wide >> "$ed/positiva.log" 2>&1
  echo "rollout rc=$rc_rollout ready=$ready" >> "$ed/positiva.log"
  local cumple_fix="NO CUMPLE"; [[ $rc_rollout -eq 0 && "$ready" == "2" ]] && cumple_fix="CUMPLE"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "kubectl apply -f 04-deployment-yaml-identacion.yaml (criguex) -n $ns; kubectl rollout status --timeout=60s" \
    "CUMPLE (rollout completo, 2/2 Ready)" "$cumple_fix (rollout_rc=$rc_rollout ready=$ready)" "$estado" "evidencias/semana-02/$TS/$reto/positiva.log"

  # (d) mutante: revertir apiVersion
  fresh_ns "$ns"
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp "$FIX_BASE/04-deployment-yaml-identacion.yaml" "$mdir/deploy.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/deploy.yaml" \
    'apiVersion: apps/v1' \
    '# MUTANTE QA: se revierte el fix -> vuelve apiVersion: v1 (invalido para kind Deployment)' \
    'apiVersion: v1' > "$ed/mutante.log" 2>&1
  kubectl apply -n "$ns" -f "$mdir/deploy.yaml" >> "$ed/mutante.log" 2>&1
  local rc_mut=$?
  echo "exit apply: $rc_mut" >> "$ed/mutante.log"
  local cumple_mut="CUMPLE"; [[ $rc_mut -ne 0 ]] && cumple_mut="NO CUMPLE"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "revertir apiVersion a v1 en copia temporal; kubectl apply" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: rechazo del API server)" "$cumple_mut (exit=$rc_mut)" "$estado" "evidencias/semana-02/$TS/$reto/mutante.log"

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
  rm -rf "$QA_ROOT/fork-snapshot/semana-02"
  mkdir -p "$QA_ROOT/fork-snapshot"
  cp -r "$FIX_BASE" "$QA_ROOT/fork-snapshot/semana-02"
}

write_matriz_trazabilidad() {
  python3 - "$EVID/resultados.json" "$DOCS_DIR/matriz-trazabilidad.md" "$TS" <<'PYEOF'
import json, sys
inp, outp, ts = sys.argv[1], sys.argv[2], sys.argv[3]
with open(inp, encoding="utf-8") as f:
    rows = json.load(f)

lines = []
lines.append("# Matriz de trazabilidad - Semana 02 (Deployments, Replicas y Autorreparacion) - criguex")
lines.append("")
lines.append(f"Generado automaticamente por `qa/semana-02/run.sh` en la corrida `{ts}`.")
lines.append(f"Evidencia completa de esta corrida: `evidencias/semana-02/{ts}/`")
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
lines.append("ORIGINAL no cumple el comportamiento esperado. Las filas `rollback-*` del reto 02 documentan ")
lines.append("el flujo completo de rollback (actualizar a una imagen rota, comprobar que el rollout queda ")
lines.append("atascado sin tumbar las replicas sanas, y deshacer con 'rollout undo'). Una fila `mutante` en ")
lines.append("PASA significa que el mutante quedo MUERTO (detectado). Una fila en FALLA es una alarma real.")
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
  log "=== QA semana-02 (Deployments) - criguex - corrida $TS ==="
  log "Limpieza inicial de namespaces kcqa-s02-* (idempotencia)"
  cleanup_all_ns

  log "Pre-calentando nginx:alpine/nginx:1.27-alpine en los 2 workers"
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

  log "Limpieza final de namespaces kcqa-s02-*"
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
