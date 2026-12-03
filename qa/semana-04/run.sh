#!/usr/bin/env bash
# ~/k8s/kubecafe-qa/qa/semana-04/run.sh
#
# Arnes QA reproducible de la Semana 04 (ConfigMaps, Secrets, Volumes y PV/PVC) del workshop
# "De Cero a Capitan en Kubernetes", para la copia de criguex en el fork.
#
# Idempotente: se puede correr varias veces seguidas y debe dar el MISMO resultado.
# Termina con 'exit 0' SOLO si todo paso (validador oficial 5/5 + estaticos + negativa/
# positiva/mutante de los 5 retos).
#
# REGLA CRITICA DE CLUSTER (incidente del 2-dic-2026): el cluster Kind 'kubecafe' corre en
# UN solo host y se cae con carga concurrente. Este script es estrictamente SECUENCIAL: un
# namespace 'kcqa-s04-rNN-<caso>' a la vez, con sleeps cortos (nunca polling agresivo cada
# segundo) entre aplicar y consultar, y se borra cada namespace antes de pasar al siguiente
# reto. Antes de arrancar verifica salud (3 nodos Ready + 3 Cilium 1/1 Running); si no esta
# sano, NO continua.
#
# Por cada reto corre:
#   (a) negativa : aplicar el ORIGINAL roto -> la aserción de comportamiento debe NO cumplirse
#   (b) diagnostico : comando exacto que revela la causa raiz (queda en el log de la negativa)
#   (c) positiva : aplicar el CORREGIDO (copia de criguex) -> la aserción debe cumplirse
#   (d) mutante  : copia temporal del corregido con el defecto reintroducido -> debe volver a
#                   NO cumplirse (mutante MUERTO/detectado)
#
# Reto 01 (configmap-clave-inexistente): el Pod referenciaba PRECIO_ESPRESSO (no existe en el
#          ConfigMap); se corrige a PRECIO_TINTO. Positiva: Pod Running + kubectl exec confirma
#          la variable de entorno inyectada con el valor real (3500).
# Reto 02 (secret-base64-roto): el Pod referenciaba un Secret y clave inexistentes
#          (secreto-inexistente / TOKEN_SECRETO); se corrige a credenciales-kubecafe / API_TOKEN.
#          El Secret del reto usa 'stringData' (no 'data'), por lo que Kubernetes codifica a
#          base64 del lado del servidor: no hubo aqui un valor base64 invalido escrito a mano
#          que corregir. Se deja evidencia adicional (kubectl get secret -o jsonpath + base64
#          -d) mostrando que el valor queda correctamente codificado, y se documenta en
#          docs/semana-04/hallazgos.md que el nombre "base64-roto" del reto es tematico, no un
#          defecto real de codificacion en el archivo entregado.
# Reto 03 (pvc-pendiente-storageclass): el PVC pedia la StorageClass inexistente
#          'ssd-ultra-inexistente' y 50Gi contra un PV estatico de 1Gi; se corrige a
#          storageClassName: manual (la misma del PV) y storage: 1Gi (cabe exacto en el PV).
#          Como el PV es un recurso de CLUSTER (no de namespace), se crea y se borra
#          explicitamente (ademas del namespace) en cada etapa para que cada prueba arranque
#          con el PV en estado 'Available' y no 'Released' por una PVC anterior (ver
#          reto03_cleanup). El archivo corregido tiene DOS lineas 'storageClassName: manual'
#          (una en el PV, otra en el PVC); por eso el mutante de este reto reutiliza
#          bin/mutate_service_selector.py (generico, no especifico de Service) con un marcador
#          de contexto ('name: bodega-reto-03-pvc') para mutar solo la segunda ocurrencia (la
#          del PVC), igual que se hizo en semana-03 reto 01 para un problema de ambiguedad
#          equivalente.
# Reto 04 (volumen-mountpath-roto): volumeMounts[0].name='datos-kubecafe' no coincide con
#          volumes[0].name='volumen-bodega'. Se confirmo EN VIVO (probe previo, cluster sano
#          antes y despues) que el API Server RECHAZA el Pod completo en el propio
#          'kubectl apply' (mensaje: "spec.containers[0].volumeMounts[0].name: Not found:
#          \"datos-kubecafe\""), igual que el reto 03 de la semana-03 (nodePort fuera de
#          rango): es un fallo de validacion de esquema, no un CrashLoop. La aserción de
#          comportamiento es el propio exit code de 'kubectl apply'. El archivo corregido
#          tambien tiene DOS lineas '- name: volumen-bodega' (una en volumeMounts, otra en
#          volumes); mutate_line.py reemplaza la PRIMERA coincidencia exacta de arriba a
#          abajo, que es precisamente la del volumeMount (aparece antes que la de volumes en
#          el archivo), asi que basta con mutate_line.py simple, sin marcador de contexto.
# Reto 05 (configmap-volumen-roto): el volumen configMap pedia la clave 'menu.html', que no
#          existe en el ConfigMap (la clave real es 'pagina.html'); se corrige el 'key' del
#          item. Positiva: Pod Running + curl 200 desde un Pod cliente a la IP del Pod (este
#          reto no define ningun Service) + contenido real de pagina.html visible por
#          'kubectl exec cat'.
#
# Todo lo que crea este script usa el prefijo 'kcqa-' en namespaces y se limpia al inicio y
# al final. Los unicos recursos de CLUSTER (no namespace) que crea son el PV estatico
# 'bodega-reto-03-pv' del reto 03 (parte del propio archivo del reto, nombre fijo que no se
# puede prefijar sin romper el reto) y clientes curl efimeros; ambos se borran explicitamente
# en cada etapa y al final (ver reto03_cleanup y cleanup_all_ns). NUNCA toca el cluster kind
# 'kubecafe' como tal, ni otros namespaces, ni contenedores Docker de otros proyectos en la
# misma maquina.

set -uo pipefail

QA_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FORK="${FORK:-$HOME/k8s/Fundamentos-Kubernetes}"
ORIG_BASE="$FORK/semana-04-configuracion-almacenamiento/2.reto-roto"
FIX_BASE="$FORK/aportes-comunidad/soluciones-retos/criguex/semana-04"
export PATH="$QA_ROOT/bin:$HOME/.local/bin:$PATH"

# HALLAZGO QA (corrida 20261202-144417, reto 05): un proceso AJENO y concurrente en war creo
# un segundo cluster Kind ('kubecafe2') mientras corria este arnes; 'kind create cluster'
# cambia el 'current-context' COMPARTIDO de kubeconfig al terminar. Como el arnes original
# invocaba 'kubectl' sin fijar contexto, las consultas de la etapa positiva del reto 05
# empezaron a leer (o a fallar contra) el cluster equivocado, y el chequeo de salud posterior
# abortó correctamente (detectó 2 nodos / 0 Cilium: el cluster 'kubecafe2' vacio), aunque el
# cluster real 'kubecafe' nunca se degrado (verificado aparte con --context explicito: 3
# nodos Ready + 3 Cilium Running, sin interrupcion). Para que este arnes sea inmune a que
# OTRO proceso cambie el current-context compartido, se fija el contexto en TODAS las
# llamadas a kubectl mediante esta funcion que sombrea el comando (ver tambien
# docs/semana-04/hallazgos.md y defectos.md).
KUBECAFE_CONTEXT="kind-kubecafe"
kubectl() { command kubectl --context "$KUBECAFE_CONTEXT" "$@"; }

TS="$(date +%Y%m%d-%H%M%S)"
EVID="$QA_ROOT/evidencias/semana-04/$TS"
MUT_SCRATCH="$QA_ROOT/mutantes-tmp/semana-04"
DOCS_DIR="$QA_ROOT/docs/semana-04"
mkdir -p "$EVID" "$MUT_SCRATCH" "$DOCS_DIR"

RESULTS_NDJSON="$EVID/_resultados.ndjson"
: > "$RESULTS_NDJSON"

OVERALL_OK=1
CLIENT_IMG="curlimages/curl:8.10.1"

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

# Reto 03: el PV 'bodega-reto-03-pv' es de CLUSTER (no vive dentro del namespace), asi que
# fresh_ns NO lo limpia. Se borra primero la PVC (namespace) y luego el PV (cluster) para no
# dejar el PV en 'Released' al arrancar la siguiente etapa.
reto03_cleanup() {
  local ns="$1"
  kubectl delete pvc bodega-reto-03-pvc -n "$ns" --ignore-not-found=true --wait=true --timeout=60s >/dev/null 2>&1 || true
  kubectl delete pv bodega-reto-03-pv --ignore-not-found=true --wait=true --timeout=60s >/dev/null 2>&1 || true
}

cluster_healthy() {
  local ready_nodes cilium_ready
  ready_nodes="$(kubectl get nodes --no-headers 2>/dev/null | grep -c ' Ready ')"
  cilium_ready="$(kubectl -n kube-system get pods -l k8s-app=cilium --no-headers 2>/dev/null | awk -F' ' '$2=="1/1" && $3=="Running"' | wc -l)"
  [[ "$ready_nodes" -ge 3 && "$cilium_ready" -ge 3 ]]
}

require_healthy_or_abort() {
  local etapa="$1"
  if ! cluster_healthy; then
    echo ""
    echo "============================================================"
    echo "ABORTANDO: el cluster kind-kubecafe NO esta sano en '$etapa'."
    kubectl get nodes 2>&1 || true
    kubectl -n kube-system get pods -l k8s-app=cilium 2>&1 || true
    echo "Se detiene la corrida sin seguir cargando el cluster (regla critica del brief)."
    echo "============================================================"
    exit 2
  fi
}

run_curl() {
  # run_curl <ns> <pod_name> <url...curl-args>
  local ns="$1" pname="$2"; shift 2
  kubectl delete pod "$pname" -n "$ns" --ignore-not-found=true --wait=true --timeout=30s >/dev/null 2>&1 || true
  kubectl run "$pname" --image="$CLIENT_IMG" -n "$ns" --restart=Never --command -- sleep 120 >/dev/null 2>&1
  kubectl wait --for=condition=Ready "pod/$pname" -n "$ns" --timeout=60s >/dev/null 2>&1
  sleep 2
  kubectl exec -n "$ns" "$pname" -- curl "$@"
  local rc=$?
  kubectl delete pod "$pname" -n "$ns" --ignore-not-found=true --wait=true --timeout=30s >/dev/null 2>&1 || true
  return $rc
}

cleanup_all_ns() {
  local names
  names="$(kubectl get ns -o name 2>/dev/null | grep -E 'namespace/kcqa-s04-' | sed 's#namespace/##' || true)"
  if [[ -n "$names" ]]; then
    echo "$names" | while read -r n; do delete_ns "$n"; done
  fi
  # Seguro adicional: el PV de cluster del reto 03 no vive en ningun namespace.
  reto03_cleanup "kcqa-s04-r03-pvc"
}

warmup_images() {
  local ns="kcqa-s04-warmup"
  fresh_ns "$ns"
  for node in kubecafe-worker kubecafe-worker2; do
    for img in busybox:1.36 nginx:alpine "$CLIENT_IMG"; do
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
  log "Validador oficial: verificar-reto.sh criguex semana-04"
  ( cd "$FORK" && bash scripts/verificar-reto.sh criguex semana-04 ) > "$EVID/validador-oficial.log" 2>&1
  local verif_rc=$?
  echo "exit code verificar-reto.sh: $verif_rc" >> "$EVID/validador-oficial.log"

  log "evaluateUserProgress('criguex', discoverOfficialChallenges())"
  ( cd "$FORK" && node - <<'EOF'
const { discoverOfficialChallenges, evaluateUserProgress } = require('./scripts/generar-asistentes.js');
const official = discoverOfficialChallenges();
const result = evaluateUserProgress('criguex', official);
const semana04 = result.detailedReport.find(r => r.weekKey === 'semana-04');
console.log(JSON.stringify({ semana04, points: result.points, rango: result.rango }, null, 2));
if (!semana04 || !semana04.isComplete || semana04.solvedCount !== 5) {
  console.log('RESULTADO: FALLA, no esta 5/5');
  process.exitCode = 1;
} else {
  console.log('RESULTADO: OK 5/5 semana-04 completa');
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
  record "validador-oficial" "oficial" "Validador del bot (generar-asistentes.js) debe reportar 5/5 en semana-04" \
    "bash scripts/verificar-reto.sh criguex semana-04 && node evaluateUserProgress + test-validadores.js" \
    "exit 0 en los 3 (5/5)" "verif=$verif_rc eval=$eval_rc smoke=$smoke_rc" "$estado" \
    "evidencias/semana-04/$TS/{validador-oficial.log,evaluateUserProgress.log,test-validadores.log}"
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
  ( cd "$FORK" && for f in aportes-comunidad/soluciones-retos/criguex/semana-04/*.yaml; do
      echo "--- $f ---" >> "$ed/yamllint.log"
      yamllint -c .yamllint.yml "$f" >> "$ed/yamllint.log" 2>&1
      echo "exit=$?" >> "$ed/yamllint.log"
    done )
  if grep -q "^exit=[1-9]" "$ed/yamllint.log"; then ok=0; fi

  local estado="PASA"; [[ $ok -eq 0 ]] && estado="FALLA"
  record "estaticos" "dry-run+yamllint" "Los 5 YAML corregidos deben pasar kubectl apply --dry-run=server y yamllint -c .yamllint.yml" \
    "kubectl apply --dry-run=server -f <archivo>; yamllint -c .yamllint.yml <archivo>" \
    "exit 0 en todos" "ver logs (ok=$ok)" "$estado" "evidencias/semana-04/$TS/00-estaticos/{dry-run-server.log,yamllint.log}"
}

# ============================================================
# Reto 01: configmap-clave-inexistente
# ============================================================
reto01() {
  local reto="01-configmap-clave-inexistente"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s04-r01-configmap"
  local reqid="REQ-01: el Pod barista-reto-01 debe llegar a Running (sin CreateContainerConfigError) con PRECIO_CAFE inyectado desde menu-precios-cfg"

  require_healthy_or_abort "antes de $reto"
  fresh_ns "$ns"

  # (a) negativa
  kubectl apply -n "$ns" -f "$ORIG_BASE/01-configmap-clave-inexistente.yaml" > "$ed/negativa.log" 2>&1
  sleep 6
  kubectl get pod barista-reto-01 -n "$ns" -o wide >> "$ed/negativa.log" 2>&1
  local phase_orig reason_orig
  phase_orig="$(kubectl get pod barista-reto-01 -n "$ns" -o jsonpath='{.status.phase}' 2>/dev/null)"
  reason_orig="$(kubectl get pod barista-reto-01 -n "$ns" -o jsonpath='{.status.containerStatuses[0].state.waiting.reason}' 2>/dev/null)"
  echo "status.phase='$phase_orig' waiting.reason='$reason_orig'" >> "$ed/negativa.log"
  local cumple="CUMPLE"; [[ "$phase_orig" == "Running" ]] || cumple="NO CUMPLE"
  local estado="PASA"; [[ "$cumple" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "kubectl apply -f 01-configmap-clave-inexistente.yaml (original) -n $ns; sleep 6; kubectl get pod -o jsonpath status.phase" \
    "NO CUMPLE (CreateContainerConfigError: la clave PRECIO_ESPRESSO no existe en el ConfigMap)" "$cumple (phase='$phase_orig' reason='$reason_orig')" "$estado" "evidencias/semana-04/$TS/$reto/negativa.log"

  # (b) diagnostico
  { echo "--- kubectl describe pod barista-reto-01 ---"; kubectl describe pod barista-reto-01 -n "$ns"; echo "--- kubectl get cm menu-precios-cfg -o yaml ---"; kubectl get cm menu-precios-cfg -n "$ns" -o yaml; } > "$ed/diagnostico.log" 2>&1

  # (c) positiva
  fresh_ns "$ns"
  kubectl apply -n "$ns" -f "$FIX_BASE/01-configmap-clave-inexistente.yaml" > "$ed/positiva.log" 2>&1
  kubectl wait --for=condition=Ready pod/barista-reto-01 -n "$ns" --timeout=60s >> "$ed/positiva.log" 2>&1
  sleep 5
  kubectl get pod barista-reto-01 -n "$ns" -o wide >> "$ed/positiva.log" 2>&1
  local restarts_fix valor_fix phase_fix
  restarts_fix="$(kubectl get pod barista-reto-01 -n "$ns" -o jsonpath='{.status.containerStatuses[0].restartCount}' 2>/dev/null)"
  phase_fix="$(kubectl get pod barista-reto-01 -n "$ns" -o jsonpath='{.status.phase}' 2>/dev/null)"
  valor_fix="$(kubectl exec -n "$ns" barista-reto-01 -- sh -c 'echo $PRECIO_CAFE' 2>>"$ed/positiva.log")"
  echo "status.phase='$phase_fix' restartCount=$restarts_fix ; kubectl exec -- echo \$PRECIO_CAFE -> '$valor_fix'" >> "$ed/positiva.log"
  local cumple_fix="NO CUMPLE"; [[ "$phase_fix" == "Running" && "$restarts_fix" == "0" && "$valor_fix" == "3500" ]] && cumple_fix="CUMPLE"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "kubectl apply -f 01-configmap-clave-inexistente.yaml (criguex) -n $ns; kubectl exec barista-reto-01 -- sh -c 'echo \$PRECIO_CAFE'" \
    "CUMPLE (Running, 0 restarts, PRECIO_CAFE=3500)" "$cumple_fix (phase='$phase_fix' restarts=$restarts_fix valor='$valor_fix')" "$estado" "evidencias/semana-04/$TS/$reto/positiva.log"

  # (d) mutante: revertir key: PRECIO_TINTO -> PRECIO_ESPRESSO (linea unica en el archivo)
  fresh_ns "$ns"
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp "$FIX_BASE/01-configmap-clave-inexistente.yaml" "$mdir/pod.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/pod.yaml" \
    'key: PRECIO_TINTO' \
    '              # MUTANTE QA: se revierte el fix -> vuelve la clave inexistente PRECIO_ESPRESSO' \
    '              key: PRECIO_ESPRESSO' > "$ed/mutante.log" 2>&1
  kubectl apply -n "$ns" -f "$mdir/pod.yaml" >> "$ed/mutante.log" 2>&1
  sleep 6
  kubectl get pod barista-reto-01 -n "$ns" -o wide >> "$ed/mutante.log" 2>&1
  local phase_mut; phase_mut="$(kubectl get pod barista-reto-01 -n "$ns" -o jsonpath='{.status.phase}' 2>/dev/null)"
  echo "status.phase mutante='$phase_mut'" >> "$ed/mutante.log"
  local cumple_mut="CUMPLE"; [[ "$phase_mut" == "Running" ]] || cumple_mut="NO CUMPLE"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "revertir key a PRECIO_ESPRESSO en copia temporal (mutate_line.py); kubectl apply; kubectl get pod -o jsonpath status.phase" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: CreateContainerConfigError de nuevo)" "$cumple_mut (phase='$phase_mut')" "$estado" "evidencias/semana-04/$TS/$reto/mutante.log"

  delete_ns "$ns"
  require_healthy_or_abort "despues de $reto"
}

# ============================================================
# Reto 02: secret-base64-roto
# ============================================================
reto02() {
  local reto="02-secret-base64-roto"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s04-r02-secret"
  local reqid="REQ-02: el Pod caja-reto-02 debe llegar a Running (sin CreateContainerConfigError) con TOKEN inyectado desde el Secret credenciales-kubecafe (clave API_TOKEN)"

  require_healthy_or_abort "antes de $reto"
  fresh_ns "$ns"

  # (a) negativa
  kubectl apply -n "$ns" -f "$ORIG_BASE/02-secret-base64-roto.yaml" > "$ed/negativa.log" 2>&1
  sleep 6
  kubectl get pod caja-reto-02 -n "$ns" -o wide >> "$ed/negativa.log" 2>&1
  kubectl get secrets -n "$ns" >> "$ed/negativa.log" 2>&1
  local phase_orig reason_orig
  phase_orig="$(kubectl get pod caja-reto-02 -n "$ns" -o jsonpath='{.status.phase}' 2>/dev/null)"
  reason_orig="$(kubectl get pod caja-reto-02 -n "$ns" -o jsonpath='{.status.containerStatuses[0].state.waiting.reason}' 2>/dev/null)"
  echo "status.phase='$phase_orig' waiting.reason='$reason_orig'" >> "$ed/negativa.log"
  local cumple="CUMPLE"; [[ "$phase_orig" == "Running" ]] || cumple="NO CUMPLE"
  local estado="PASA"; [[ "$cumple" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "kubectl apply -f 02-secret-base64-roto.yaml (original) -n $ns; sleep 6; kubectl get pod -o jsonpath status.phase" \
    "NO CUMPLE (CreateContainerConfigError: Secret secreto-inexistente no existe)" "$cumple (phase='$phase_orig' reason='$reason_orig')" "$estado" "evidencias/semana-04/$TS/$reto/negativa.log"

  # (b) diagnostico
  { echo "--- kubectl describe pod caja-reto-02 ---"; kubectl describe pod caja-reto-02 -n "$ns"; echo "--- kubectl get secrets -n $ns (confirma que credenciales-kubecafe SI existe) ---"; kubectl get secrets -n "$ns"; } > "$ed/diagnostico.log" 2>&1

  # (c) positiva
  fresh_ns "$ns"
  kubectl apply -n "$ns" -f "$FIX_BASE/02-secret-base64-roto.yaml" > "$ed/positiva.log" 2>&1
  kubectl wait --for=condition=Ready pod/caja-reto-02 -n "$ns" --timeout=60s >> "$ed/positiva.log" 2>&1
  sleep 5
  kubectl get pod caja-reto-02 -n "$ns" -o wide >> "$ed/positiva.log" 2>&1
  local restarts_fix valor_fix phase_fix b64_fix b64_decoded
  restarts_fix="$(kubectl get pod caja-reto-02 -n "$ns" -o jsonpath='{.status.containerStatuses[0].restartCount}' 2>/dev/null)"
  phase_fix="$(kubectl get pod caja-reto-02 -n "$ns" -o jsonpath='{.status.phase}' 2>/dev/null)"
  valor_fix="$(kubectl exec -n "$ns" caja-reto-02 -- sh -c 'echo $TOKEN' 2>>"$ed/positiva.log")"
  b64_fix="$(kubectl get secret credenciales-kubecafe -n "$ns" -o jsonpath='{.data.API_TOKEN}' 2>/dev/null)"
  b64_decoded="$(echo "$b64_fix" | base64 -d 2>/dev/null)"
  echo "status.phase='$phase_fix' restartCount=$restarts_fix ; kubectl exec -- echo \$TOKEN -> '$valor_fix'" >> "$ed/positiva.log"
  echo "secret.data.API_TOKEN (base64)='$b64_fix' ; decodificado='$b64_decoded' (evidencia de que stringData SI produjo base64 valido, ver hallazgos.md)" >> "$ed/positiva.log"
  local cumple_fix="NO CUMPLE"; [[ "$phase_fix" == "Running" && "$restarts_fix" == "0" && "$valor_fix" == "kubecafe-super-token-2026" ]] && cumple_fix="CUMPLE"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "kubectl apply -f 02-secret-base64-roto.yaml (criguex) -n $ns; kubectl exec caja-reto-02 -- sh -c 'echo \$TOKEN'" \
    "CUMPLE (Running, 0 restarts, TOKEN=kubecafe-super-token-2026)" "$cumple_fix (phase='$phase_fix' restarts=$restarts_fix valor='$valor_fix')" "$estado" "evidencias/semana-04/$TS/$reto/positiva.log"

  # (d) mutante: revertir key: API_TOKEN -> TOKEN_SECRETO (linea unica en el archivo; se deja
  # el 'name' correcto para aislar el mutante a un solo campo, igual que el espiritu de
  # mutate_line.py de mutar una sola linea exacta)
  fresh_ns "$ns"
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp "$FIX_BASE/02-secret-base64-roto.yaml" "$mdir/pod.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/pod.yaml" \
    'key: API_TOKEN' \
    '              # MUTANTE QA: se revierte el fix -> vuelve la clave inexistente TOKEN_SECRETO' \
    '              key: TOKEN_SECRETO' > "$ed/mutante.log" 2>&1
  kubectl apply -n "$ns" -f "$mdir/pod.yaml" >> "$ed/mutante.log" 2>&1
  sleep 6
  kubectl get pod caja-reto-02 -n "$ns" -o wide >> "$ed/mutante.log" 2>&1
  local phase_mut; phase_mut="$(kubectl get pod caja-reto-02 -n "$ns" -o jsonpath='{.status.phase}' 2>/dev/null)"
  echo "status.phase mutante='$phase_mut'" >> "$ed/mutante.log"
  local cumple_mut="CUMPLE"; [[ "$phase_mut" == "Running" ]] || cumple_mut="NO CUMPLE"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "revertir key a TOKEN_SECRETO en copia temporal (mutate_line.py); kubectl apply; kubectl get pod -o jsonpath status.phase" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: CreateContainerConfigError de nuevo)" "$cumple_mut (phase='$phase_mut')" "$estado" "evidencias/semana-04/$TS/$reto/mutante.log"

  delete_ns "$ns"
  require_healthy_or_abort "despues de $reto"
}

# ============================================================
# Reto 03: pvc-pendiente-storageclass
# ============================================================
reto03() {
  local reto="03-pvc-pendiente-storageclass"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s04-r03-pvc"
  local reqid="REQ-03: el PersistentVolumeClaim bodega-reto-03-pvc debe llegar a status.phase=Bound contra el PV estatico bodega-reto-03-pv"

  require_healthy_or_abort "antes de $reto"
  reto03_cleanup "$ns"
  fresh_ns "$ns"

  # (a) negativa
  kubectl apply -n "$ns" -f "$ORIG_BASE/03-pvc-pendiente-storageclass.yaml" > "$ed/negativa.log" 2>&1
  sleep 8
  kubectl get pv,pvc -n "$ns" -o wide >> "$ed/negativa.log" 2>&1
  local phase_orig; phase_orig="$(kubectl get pvc bodega-reto-03-pvc -n "$ns" -o jsonpath='{.status.phase}' 2>/dev/null)"
  echo "pvc.status.phase original='$phase_orig'" >> "$ed/negativa.log"
  local cumple="CUMPLE"; [[ "$phase_orig" == "Bound" ]] || cumple="NO CUMPLE"
  local estado="PASA"; [[ "$cumple" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "kubectl apply -f 03-pvc-pendiente-storageclass.yaml (original) -n $ns; sleep 8; kubectl get pvc -o jsonpath status.phase" \
    "NO CUMPLE (Pending: StorageClass ssd-ultra-inexistente no existe y/o 50Gi no cabe en el PV de 1Gi)" "$cumple (phase='$phase_orig')" "$estado" "evidencias/semana-04/$TS/$reto/negativa.log"

  # (b) diagnostico
  { echo "--- kubectl describe pvc bodega-reto-03-pvc ---"; kubectl describe pvc bodega-reto-03-pvc -n "$ns"; echo "--- kubectl get storageclass ---"; kubectl get storageclass; } > "$ed/diagnostico.log" 2>&1

  reto03_cleanup "$ns"
  fresh_ns "$ns"

  # (c) positiva
  kubectl apply -n "$ns" -f "$FIX_BASE/03-pvc-pendiente-storageclass.yaml" > "$ed/positiva.log" 2>&1
  sleep 8
  kubectl get pv,pvc -n "$ns" -o wide >> "$ed/positiva.log" 2>&1
  local phase_fix; phase_fix="$(kubectl get pvc bodega-reto-03-pvc -n "$ns" -o jsonpath='{.status.phase}' 2>/dev/null)"
  echo "pvc.status.phase corregido='$phase_fix'" >> "$ed/positiva.log"
  local cumple_fix="NO CUMPLE"; [[ "$phase_fix" == "Bound" ]] && cumple_fix="CUMPLE"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "kubectl apply -f 03-pvc-pendiente-storageclass.yaml (criguex) -n $ns; sleep 8; kubectl get pvc -o jsonpath status.phase" \
    "CUMPLE (Bound)" "$cumple_fix (phase='$phase_fix')" "$estado" "evidencias/semana-04/$TS/$reto/positiva.log"

  reto03_cleanup "$ns"
  fresh_ns "$ns"

  # (d) mutante: revertir storageClassName del PVC (hay 2 lineas 'storageClassName: manual'
  # en el archivo -una en el PV, otra en el PVC-, por eso se usa mutate_service_selector.py
  # con el marcador 'name: bodega-reto-03-pvc' para mutar solo la del PVC)
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp "$FIX_BASE/03-pvc-pendiente-storageclass.yaml" "$mdir/pv-pvc.yaml"
  python3 "$QA_ROOT/bin/mutate_service_selector.py" "$mdir/pv-pvc.yaml" \
    'name: bodega-reto-03-pvc' \
    'storageClassName: manual' \
    '  # MUTANTE QA: se revierte el fix -> vuelve la StorageClass inexistente en el PVC' \
    '  storageClassName: ssd-ultra-inexistente' > "$ed/mutante.log" 2>&1
  kubectl apply -n "$ns" -f "$mdir/pv-pvc.yaml" >> "$ed/mutante.log" 2>&1
  sleep 8
  kubectl get pv,pvc -n "$ns" -o wide >> "$ed/mutante.log" 2>&1
  local phase_mut; phase_mut="$(kubectl get pvc bodega-reto-03-pvc -n "$ns" -o jsonpath='{.status.phase}' 2>/dev/null)"
  echo "pvc.status.phase mutante='$phase_mut'" >> "$ed/mutante.log"
  local cumple_mut="CUMPLE"; [[ "$phase_mut" == "Bound" ]] || cumple_mut="NO CUMPLE"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "revertir storageClassName del PVC a ssd-ultra-inexistente en copia temporal (mutate_service_selector.py con marcador); kubectl apply; kubectl get pvc -o jsonpath status.phase" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: Pending de nuevo)" "$cumple_mut (phase='$phase_mut')" "$estado" "evidencias/semana-04/$TS/$reto/mutante.log"

  reto03_cleanup "$ns"
  delete_ns "$ns"
  require_healthy_or_abort "despues de $reto"
}

# ============================================================
# Reto 04: volumen-mountpath-roto
# ============================================================
reto04() {
  local reto="04-volumen-mountpath-roto"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s04-r04-volumen"
  local reqid="REQ-04: el Pod pod-volumen-reto-04 debe ser aceptado por el API Server y llegar a Running con el volumen volumen-bodega montado en /datos"

  require_healthy_or_abort "antes de $reto"
  fresh_ns "$ns"

  # (a) negativa: el API Server debe rechazar el Pod completo (igual que semana-03/reto-03)
  kubectl apply -n "$ns" -f "$ORIG_BASE/04-volumen-mountpath-roto.yaml" > "$ed/negativa.log" 2>&1
  local rc_orig=$?
  echo "exit apply: $rc_orig" >> "$ed/negativa.log"
  kubectl get pod pod-volumen-reto-04 -n "$ns" >> "$ed/negativa.log" 2>&1
  local cumple="CUMPLE"; [[ $rc_orig -ne 0 ]] && cumple="NO CUMPLE"
  local estado="PASA"; [[ "$cumple" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "kubectl apply -f 04-volumen-mountpath-roto.yaml (original) -n $ns" \
    "NO CUMPLE (el API Server rechaza el Pod: volumeMounts[0].name 'datos-kubecafe' no existe en volumes)" "$cumple (exit=$rc_orig)" "$estado" "evidencias/semana-04/$TS/$reto/negativa.log"

  # (b) diagnostico: el propio mensaje de kubectl apply ya da la causa raiz
  cp "$ed/negativa.log" "$ed/diagnostico.log"

  # (c) positiva
  fresh_ns "$ns"
  kubectl apply -n "$ns" -f "$FIX_BASE/04-volumen-mountpath-roto.yaml" > "$ed/positiva.log" 2>&1
  local rc_fix=$?
  kubectl wait --for=condition=Ready pod/pod-volumen-reto-04 -n "$ns" --timeout=60s >> "$ed/positiva.log" 2>&1
  sleep 5
  kubectl get pod pod-volumen-reto-04 -n "$ns" -o wide >> "$ed/positiva.log" 2>&1
  local phase_fix restarts_fix ls_out
  phase_fix="$(kubectl get pod pod-volumen-reto-04 -n "$ns" -o jsonpath='{.status.phase}' 2>/dev/null)"
  restarts_fix="$(kubectl get pod pod-volumen-reto-04 -n "$ns" -o jsonpath='{.status.containerStatuses[0].restartCount}' 2>/dev/null)"
  ls_out="$(kubectl exec -n "$ns" pod-volumen-reto-04 -- ls -la /datos 2>>"$ed/positiva.log")"
  echo "exit apply=$rc_fix status.phase='$phase_fix' restartCount=$restarts_fix" >> "$ed/positiva.log"
  echo "kubectl exec -- ls -la /datos ->" >> "$ed/positiva.log"
  echo "$ls_out" >> "$ed/positiva.log"
  local cumple_fix="NO CUMPLE"; [[ $rc_fix -eq 0 && "$phase_fix" == "Running" && "$restarts_fix" == "0" ]] && cumple_fix="CUMPLE"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "kubectl apply -f 04-volumen-mountpath-roto.yaml (criguex) -n $ns; kubectl exec pod-volumen-reto-04 -- ls -la /datos" \
    "CUMPLE (apply aceptado, Running, 0 restarts, /datos montado)" "$cumple_fix (exit=$rc_fix phase='$phase_fix' restarts=$restarts_fix)" "$estado" "evidencias/semana-04/$TS/$reto/positiva.log"

  # (d) mutante: revertir el nombre del volumeMount a datos-kubecafe. El archivo corregido
  # repite '- name: volumen-bodega' en volumeMounts Y en volumes; mutate_line.py reemplaza la
  # PRIMERA coincidencia de arriba a abajo, que es la del volumeMount (aparece primero).
  fresh_ns "$ns"
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp "$FIX_BASE/04-volumen-mountpath-roto.yaml" "$mdir/pod.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/pod.yaml" \
    '- name: volumen-bodega' \
    '        # MUTANTE QA: se revierte el fix -> vuelve el nombre del volumeMount a datos-kubecafe' \
    '        - name: datos-kubecafe' > "$ed/mutante.log" 2>&1
  kubectl apply -n "$ns" -f "$mdir/pod.yaml" >> "$ed/mutante.log" 2>&1
  local rc_mut=$?
  echo "exit apply: $rc_mut" >> "$ed/mutante.log"
  kubectl get pod pod-volumen-reto-04 -n "$ns" >> "$ed/mutante.log" 2>&1
  local cumple_mut="CUMPLE"; [[ $rc_mut -ne 0 ]] && cumple_mut="NO CUMPLE"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "revertir volumeMounts[0].name a datos-kubecafe en copia temporal (mutate_line.py, primera coincidencia); kubectl apply" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: rechazo del API Server de nuevo)" "$cumple_mut (exit=$rc_mut)" "$estado" "evidencias/semana-04/$TS/$reto/mutante.log"

  delete_ns "$ns"
  require_healthy_or_abort "despues de $reto"
}

# ============================================================
# Reto 05: configmap-volumen-roto
# ============================================================
reto05() {
  local reto="05-configmap-volumen-roto"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s04-r05-configmap-vol"
  local reqid="REQ-05: el Pod web-reto-05 debe llegar a Running y servir por HTTP el archivo montado desde el ConfigMap (curl 200 con el contenido de pagina.html)"

  require_healthy_or_abort "antes de $reto"
  fresh_ns "$ns"

  # (a) negativa
  kubectl apply -n "$ns" -f "$ORIG_BASE/05-configmap-volumen-roto.yaml" > "$ed/negativa.log" 2>&1
  sleep 10
  kubectl get pod web-reto-05 -n "$ns" -o wide >> "$ed/negativa.log" 2>&1
  local phase_orig reason_orig
  phase_orig="$(kubectl get pod web-reto-05 -n "$ns" -o jsonpath='{.status.phase}' 2>/dev/null)"
  reason_orig="$(kubectl get pod web-reto-05 -n "$ns" -o jsonpath='{.status.containerStatuses[0].state.waiting.reason}' 2>/dev/null)"
  echo "status.phase='$phase_orig' waiting.reason='$reason_orig'" >> "$ed/negativa.log"
  local cumple="CUMPLE"; [[ "$phase_orig" == "Running" ]] || cumple="NO CUMPLE"
  local estado="PASA"; [[ "$cumple" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "kubectl apply -f 05-configmap-volumen-roto.yaml (original) -n $ns; sleep 10; kubectl get pod -o jsonpath status.phase" \
    "NO CUMPLE (ContainerCreating indefinido: items[].key 'menu.html' no existe en el ConfigMap)" "$cumple (phase='$phase_orig' reason='$reason_orig')" "$estado" "evidencias/semana-04/$TS/$reto/negativa.log"

  # (b) diagnostico
  { echo "--- kubectl describe pod web-reto-05 ---"; kubectl describe pod web-reto-05 -n "$ns"; } > "$ed/diagnostico.log" 2>&1

  # (c) positiva
  fresh_ns "$ns"
  kubectl apply -n "$ns" -f "$FIX_BASE/05-configmap-volumen-roto.yaml" > "$ed/positiva.log" 2>&1
  kubectl wait --for=condition=Ready pod/web-reto-05 -n "$ns" --timeout=60s >> "$ed/positiva.log" 2>&1
  sleep 5
  kubectl get pod web-reto-05 -n "$ns" -o wide >> "$ed/positiva.log" 2>&1
  local podip_fix content_fix http_code_fix phase_fix restarts_fix
  podip_fix="$(kubectl get pod web-reto-05 -n "$ns" -o jsonpath='{.status.podIP}' 2>/dev/null)"
  phase_fix="$(kubectl get pod web-reto-05 -n "$ns" -o jsonpath='{.status.phase}' 2>/dev/null)"
  restarts_fix="$(kubectl get pod web-reto-05 -n "$ns" -o jsonpath='{.status.containerStatuses[0].restartCount}' 2>/dev/null)"
  content_fix="$(kubectl exec -n "$ns" web-reto-05 -- cat /usr/share/nginx/html/index.html 2>>"$ed/positiva.log")"
  http_code_fix="$(run_curl "$ns" kcqa-client-r05-pos -s -o /dev/null -w '%{http_code}' --max-time 5 "http://$podip_fix/" 2>>"$ed/positiva.log")"
  echo "status.phase='$phase_fix' restartCount=$restarts_fix podIP='$podip_fix' http_code=$http_code_fix" >> "$ed/positiva.log"
  echo "kubectl exec -- cat /usr/share/nginx/html/index.html ->" >> "$ed/positiva.log"
  echo "$content_fix" >> "$ed/positiva.log"
  local cumple_fix="NO CUMPLE"
  if [[ "$phase_fix" == "Running" && "$restarts_fix" == "0" && "$http_code_fix" == "200" ]] && echo "$content_fix" | grep -q "KubeCafé"; then
    cumple_fix="CUMPLE"
  fi
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "kubectl apply -f 05-configmap-volumen-roto.yaml (criguex) -n $ns; curl desde Pod cliente a http://<podIP>/; kubectl exec cat index.html" \
    "CUMPLE (Running, 0 restarts, curl 200, contenido de pagina.html visible)" "$cumple_fix (phase='$phase_fix' restarts=$restarts_fix http_code=$http_code_fix)" "$estado" "evidencias/semana-04/$TS/$reto/positiva.log"

  # (d) mutante: revertir items[0].key a menu.html (linea unica en el archivo)
  fresh_ns "$ns"
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp "$FIX_BASE/05-configmap-volumen-roto.yaml" "$mdir/pod.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/pod.yaml" \
    '- key: pagina.html' \
    '          # MUTANTE QA: se revierte el fix -> vuelve la clave inexistente menu.html' \
    '          - key: menu.html' > "$ed/mutante.log" 2>&1
  kubectl apply -n "$ns" -f "$mdir/pod.yaml" >> "$ed/mutante.log" 2>&1
  sleep 10
  kubectl get pod web-reto-05 -n "$ns" -o wide >> "$ed/mutante.log" 2>&1
  local phase_mut; phase_mut="$(kubectl get pod web-reto-05 -n "$ns" -o jsonpath='{.status.phase}' 2>/dev/null)"
  echo "status.phase mutante='$phase_mut'" >> "$ed/mutante.log"
  local cumple_mut="CUMPLE"; [[ "$phase_mut" == "Running" ]] || cumple_mut="NO CUMPLE"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "revertir items[0].key a menu.html en copia temporal (mutate_line.py); kubectl apply; kubectl get pod -o jsonpath status.phase" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: ContainerCreating indefinido de nuevo)" "$cumple_mut (phase='$phase_mut')" "$estado" "evidencias/semana-04/$TS/$reto/mutante.log"

  delete_ns "$ns"
  require_healthy_or_abort "despues de $reto"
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
    echo "storageclasses: $(kubectl get storageclass --no-headers 2>/dev/null | tr '\n' ';')"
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
  rm -rf "$QA_ROOT/fork-snapshot/semana-04"
  mkdir -p "$QA_ROOT/fork-snapshot"
  cp -r "$FIX_BASE" "$QA_ROOT/fork-snapshot/semana-04"
}

write_matriz_trazabilidad() {
  python3 - "$EVID/resultados.json" "$DOCS_DIR/matriz-trazabilidad.md" "$TS" <<'PYEOF'
import json, sys
inp, outp, ts = sys.argv[1], sys.argv[2], sys.argv[3]
with open(inp, encoding="utf-8") as f:
    rows = json.load(f)

lines = []
lines.append("# Matriz de trazabilidad - Semana 04 (ConfigMaps, Secrets, Volumes y PV/PVC) - criguex")
lines.append("")
lines.append(f"Generado automaticamente por `qa/semana-04/run.sh` en la corrida `{ts}`.")
lines.append(f"Evidencia completa de esta corrida: `evidencias/semana-04/{ts}/`")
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
lines.append("ORIGINAL no cumple el comportamiento esperado (CreateContainerConfigError, PVC Pending, ")
lines.append("rechazo del API Server, o ContainerCreating indefinido segun el reto). Una fila `mutante` ")
lines.append("en PASA significa que el mutante quedo MUERTO (detectado). Una fila en FALLA es una alarma real.")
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
  log "=== QA semana-04 (ConfigMaps, Secrets, Volumes y PV/PVC) - criguex - corrida $TS ==="

  require_healthy_or_abort "verificacion inicial"

  log "Limpieza inicial de namespaces kcqa-s04-* y del PV de cluster del reto 03 (idempotencia)"
  cleanup_all_ns

  log "Pre-calentando busybox:1.36, nginx:alpine y $CLIENT_IMG en los 2 workers"
  warmup_images

  run_official_validator
  run_static_checks
  reto01
  reto02
  reto03
  reto04
  reto05

  write_entorno
  write_resultados_json
  sync_fork_snapshot
  write_matriz_trazabilidad

  log "Limpieza final de namespaces kcqa-s04-* y del PV de cluster del reto 03"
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
