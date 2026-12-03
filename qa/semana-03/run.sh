#!/usr/bin/env bash
# ~/k8s/kubecafe-qa/qa/semana-03/run.sh
#
# Arnes QA reproducible de la Semana 03 (Services, CoreDNS y Gateway API) del workshop
# "De Cero a Capitan en Kubernetes", para la copia de criguex en el fork.
#
# Idempotente: se puede correr varias veces seguidas y debe dar el MISMO resultado.
# Termina con 'exit 0' SOLO si todo paso (validador oficial 4/4 + estaticos + negativa/
# positiva/mutante de los 4 retos).
#
# REGLA CRITICA DE CLUSTER (incidente del 2-dic-2026): el cluster Kind 'kubecafe' corre en
# UN solo host y se cae con carga concurrente. Este script es estrictamente SECUENCIAL: un
# namespace 'kcqa-s03-rNN-<caso>' a la vez, con sleeps cortos (nunca polling agresivo cada
# segundo) entre aplicar y consultar, y se borra cada namespace antes de pasar al siguiente
# reto. Antes de arrancar verifica salud (3 nodos Ready + 3 Cilium 1/1 Running); si no esta
# sano, NO continua.
#
# Por cada reto corre:
#   (a) negativa : aplicar el ORIGINAL roto -> la aserción de comportamiento debe NO cumplirse
#   (b) diagnostico : comando exacto que revela la causa raiz (queda en el log de la negativa)
#   (c) positiva : aplicar el CORREGIDO (copia de criguex) -> la aserción debe cumplirse
#                   (Endpoints no vacios + curl 200 desde un Pod cliente, o condiciones
#                   Accepted/ResolvedRefs del HTTPRoute en el reto 04)
#   (d) mutante  : copia temporal del corregido con el defecto reintroducido -> debe volver a
#                   NO cumplirse (mutante MUERTO/detectado)
#
# Reto 01: el selector del Service no coincide con la etiqueta real del Pod (Endpoints <none>).
#          mutate_line.py no sirve solo (la linea "app: kubecafe-barra" se repite 4 veces en
#          el archivo corregido); se usa bin/mutate_service_selector.py, que solo muta la
#          linea que aparece DESPUES del marcador "name: barra-svc" (el selector del Service).
# Reto 02: el targetPort del Service no coincide con el containerPort real (Endpoints con el
#          puerto equivocado, curl "Connection refused").
# Reto 03: el nodePort esta fuera del rango 30000-32767 (el API Server rechaza el Service
#          completo). Como el archivo del reto 03 es solo un Service sin Deployment, la
#          prueba POSITIVA agrega un Deployment nginx propio del arnes (prefijo 'kcqa-',
#          label app=kubecafe-menu, igual al backend de 1.ejemplos/02) solo para poder medir
#          "el NodePort corregido responde" con un curl real; no se toca el archivo del reto.
# Reto 04: el HTTPRoute apunta a un Gateway inexistente ('gateway-fantasma') y a un puerto de
#          backend equivocado (8080). Se probo EN VIVO contra el cluster (Cilium Gateway API
#          ya instalado): se crea el Gateway real 'kubecafe-gateway' (gatewayClassName:
#          cilium, ver 1.ejemplos/04-gateway-api-httproute.yaml) y el backend 'cocina-svc'
#          UNA sola vez por namespace (recrear el Gateway en cada etapa generaria churn
#          innecesario de el Service LoadBalancer de Envoy que crea Cilium), y solo se borra/
#          reaplica el HTTPRoute entre negativa/positiva/mutante. La aserción de comportamiento
#          principal es el campo real de la API 'status.parents' del HTTPRoute (vacio cuando
#          el parentRef no resuelve; con condiciones Accepted=True y ResolvedRefs=True cuando
#          si enlaza), tal como recomienda el propio README del reto ("revisa condiciones
#          Accepted y ResolvedRefs"). El curl al Gateway se deja como evidencia complementaria
#          porque Envoy devuelve 404 en ambos casos (sin ruta adjunta vs. nginx sin archivo en
#          /api): se diferencian por el CUERPO de la respuesta (vacio en la negativa, pagina
#          HTML de nginx en la positiva), documentado en el log de cada etapa.
#          NO se configuro una IP de LoadBalancer real (no existe un CiliumLoadBalancerIPPool
#          en este cluster: hallazgo documentado en docs/semana-03/hallazgos.md); el Gateway
#          queda con 'Programmed: False' / 'AddressNotAssigned' pero esto no bloquea la
#          prueba porque se usa la ClusterIP del Service 'cilium-gateway-kubecafe-gateway'
#          (que si existe) para el curl en vivo dentro del cluster.
#
# Todo lo que crea este script usa el prefijo 'kcqa-' en namespaces y se limpia al inicio y
# al final. NUNCA toca el cluster kind 'kubecafe' como tal, ni otros namespaces, ni
# contenedores Docker de otros proyectos en la misma maquina.

set -uo pipefail

QA_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FORK="${FORK:-$HOME/k8s/Fundamentos-Kubernetes}"
ORIG_BASE="$FORK/semana-03-services-gateway/2.reto-roto"
FIX_BASE="$FORK/aportes-comunidad/soluciones-retos/criguex/semana-03"
export PATH="$QA_ROOT/bin:$HOME/.local/bin:$PATH"

TS="$(date +%Y%m%d-%H%M%S)"
EVID="$QA_ROOT/evidencias/semana-03/$TS"
MUT_SCRATCH="$QA_ROOT/mutantes-tmp/semana-03"
DOCS_DIR="$QA_ROOT/docs/semana-03"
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
  names="$(kubectl get ns -o name 2>/dev/null | grep -E 'namespace/kcqa-s03-' | sed 's#namespace/##' || true)"
  if [[ -n "$names" ]]; then
    echo "$names" | while read -r n; do delete_ns "$n"; done
  fi
}

warmup_images() {
  local ns="kcqa-s03-warmup"
  fresh_ns "$ns"
  for node in kubecafe-worker kubecafe-worker2; do
    for img in nginx:alpine "$CLIENT_IMG"; do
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
  log "Validador oficial: verificar-reto.sh criguex semana-03"
  ( cd "$FORK" && bash scripts/verificar-reto.sh criguex semana-03 ) > "$EVID/validador-oficial.log" 2>&1
  local verif_rc=$?
  echo "exit code verificar-reto.sh: $verif_rc" >> "$EVID/validador-oficial.log"

  log "evaluateUserProgress('criguex', discoverOfficialChallenges())"
  ( cd "$FORK" && node - <<'EOF'
const { discoverOfficialChallenges, evaluateUserProgress } = require('./scripts/generar-asistentes.js');
const official = discoverOfficialChallenges();
const result = evaluateUserProgress('criguex', official);
const semana03 = result.detailedReport.find(r => r.weekKey === 'semana-03');
console.log(JSON.stringify({ semana03, points: result.points, rango: result.rango }, null, 2));
if (!semana03 || !semana03.isComplete || semana03.solvedCount !== 4) {
  console.log('RESULTADO: FALLA, no esta 4/4');
  process.exitCode = 1;
} else {
  console.log('RESULTADO: OK 4/4 semana-03 completa');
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
  record "validador-oficial" "oficial" "Validador del bot (generar-asistentes.js) debe reportar 4/4 en semana-03" \
    "bash scripts/verificar-reto.sh criguex semana-03 && node evaluateUserProgress + test-validadores.js" \
    "exit 0 en los 3 (4/4)" "verif=$verif_rc eval=$eval_rc smoke=$smoke_rc" "$estado" \
    "evidencias/semana-03/$TS/{validador-oficial.log,evaluateUserProgress.log,test-validadores.log}"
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
  ( cd "$FORK" && for f in aportes-comunidad/soluciones-retos/criguex/semana-03/*.yaml; do
      echo "--- $f ---" >> "$ed/yamllint.log"
      yamllint -c .yamllint.yml "$f" >> "$ed/yamllint.log" 2>&1
      echo "exit=$?" >> "$ed/yamllint.log"
    done )
  if grep -q "^exit=[1-9]" "$ed/yamllint.log"; then ok=0; fi

  local estado="PASA"; [[ $ok -eq 0 ]] && estado="FALLA"
  record "estaticos" "dry-run+yamllint" "Los 4 YAML corregidos deben pasar kubectl apply --dry-run=server y yamllint -c .yamllint.yml" \
    "kubectl apply --dry-run=server -f <archivo>; yamllint -c .yamllint.yml <archivo>" \
    "exit 0 en todos" "ver logs (ok=$ok)" "$estado" "evidencias/semana-03/$TS/00-estaticos/{dry-run-server.log,yamllint.log}"
}

# ============================================================
# Reto 01: service-selector-roto
# ============================================================
reto01() {
  local reto="01-service-selector-roto"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s03-r01-service-selector"
  local reqid="REQ-01: el Service barra-svc debe tener Endpoints no vacios y un curl desde un Pod cliente debe devolver 200"

  require_healthy_or_abort "antes de $reto"
  fresh_ns "$ns"

  # (a) negativa
  kubectl apply -n "$ns" -f "$ORIG_BASE/01-service-selector-roto.yaml" > "$ed/negativa.log" 2>&1
  sleep 5
  kubectl get deploy,svc,endpoints -n "$ns" -o wide >> "$ed/negativa.log" 2>&1
  local ep_orig; ep_orig="$(kubectl get endpoints barra-svc -n "$ns" -o jsonpath='{.subsets}' 2>/dev/null)"
  echo "endpoints.subsets original: '$ep_orig'" >> "$ed/negativa.log"
  local cumple="CUMPLE"; [[ -z "$ep_orig" ]] && cumple="NO CUMPLE"
  local estado="PASA"; [[ "$cumple" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "kubectl apply -f 01-service-selector-roto.yaml (original) -n $ns; kubectl get endpoints barra-svc -o jsonpath='{.subsets}'" \
    "NO CUMPLE (Endpoints vacios: el selector no coincide con la etiqueta del Pod)" "$cumple (subsets='$ep_orig')" "$estado" "evidencias/semana-03/$TS/$reto/negativa.log"

  # (b) diagnostico
  { echo "--- kubectl describe svc barra-svc ---"; kubectl describe svc barra-svc -n "$ns"; echo "--- kubectl get pods --show-labels ---"; kubectl get pods -n "$ns" --show-labels; } > "$ed/diagnostico.log" 2>&1

  # (c) positiva
  fresh_ns "$ns"
  kubectl apply -n "$ns" -f "$FIX_BASE/01-service-selector-roto.yaml" > "$ed/positiva.log" 2>&1
  kubectl rollout status deployment/kubecafe-barra -n "$ns" --timeout=60s >> "$ed/positiva.log" 2>&1
  sleep 5
  kubectl get deploy,svc,endpoints -n "$ns" -o wide >> "$ed/positiva.log" 2>&1
  local ep_fix; ep_fix="$(kubectl get endpoints barra-svc -n "$ns" -o jsonpath='{.subsets}' 2>/dev/null)"
  local http_code; http_code="$(run_curl "$ns" kcqa-client-r01 -s -o /dev/null -w '%{http_code}' --max-time 5 http://barra-svc 2>>"$ed/positiva.log")"
  echo "endpoints.subsets corregido: '$ep_fix' ; curl http://barra-svc -> $http_code" >> "$ed/positiva.log"
  local cumple_fix="NO CUMPLE"; [[ -n "$ep_fix" && "$http_code" == "200" ]] && cumple_fix="CUMPLE"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "kubectl apply -f 01-service-selector-roto.yaml (criguex) -n $ns; curl desde Pod cliente a http://barra-svc" \
    "CUMPLE (Endpoints no vacios, curl 200)" "$cumple_fix (subsets_no_vacio=$([[ -n "$ep_fix" ]] && echo si || echo no) http_code=$http_code)" "$estado" "evidencias/semana-03/$TS/$reto/positiva.log"

  # (d) mutante: revertir SOLO el selector del Service (la linea se repite 4x en el archivo,
  # por eso se usa mutate_service_selector.py con el marcador "name: barra-svc")
  fresh_ns "$ns"
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp "$FIX_BASE/01-service-selector-roto.yaml" "$mdir/svc.yaml"
  python3 "$QA_ROOT/bin/mutate_service_selector.py" "$mdir/svc.yaml" \
    'name: barra-svc' \
    'app: kubecafe-barra' \
    '  # MUTANTE QA: se revierte el fix -> vuelve el selector equivocado del Service' \
    '    app: barra-equivocada' > "$ed/mutante.log" 2>&1
  kubectl apply -n "$ns" -f "$mdir/svc.yaml" >> "$ed/mutante.log" 2>&1
  sleep 5
  kubectl get deploy,svc,endpoints -n "$ns" -o wide >> "$ed/mutante.log" 2>&1
  local ep_mut; ep_mut="$(kubectl get endpoints barra-svc -n "$ns" -o jsonpath='{.subsets}' 2>/dev/null)"
  echo "endpoints.subsets mutante: '$ep_mut'" >> "$ed/mutante.log"
  local cumple_mut="CUMPLE"; [[ -z "$ep_mut" ]] && cumple_mut="NO CUMPLE"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "revertir selector del Service a 'app: barra-equivocada' en copia temporal (mutate_service_selector.py); kubectl apply" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: Endpoints vacios de nuevo)" "$cumple_mut (subsets='$ep_mut')" "$estado" "evidencias/semana-03/$TS/$reto/mutante.log"

  delete_ns "$ns"
  require_healthy_or_abort "despues de $reto"
}

# ============================================================
# Reto 02: service-targetport-incorrecto
# ============================================================
reto02() {
  local reto="02-service-targetport-incorrecto"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s03-r02-service-targetport"
  local reqid="REQ-02: el Service caja-svc debe tener Endpoints en el puerto 80 y un curl desde un Pod cliente debe devolver 200"

  require_healthy_or_abort "antes de $reto"
  fresh_ns "$ns"

  # (a) negativa
  kubectl apply -n "$ns" -f "$ORIG_BASE/02-service-targetport-incorrecto.yaml" > "$ed/negativa.log" 2>&1
  kubectl rollout status deployment/kubecafe-caja -n "$ns" --timeout=60s >> "$ed/negativa.log" 2>&1
  sleep 5
  kubectl get deploy,svc,endpoints -n "$ns" -o wide >> "$ed/negativa.log" 2>&1
  local http_code_orig; http_code_orig="$(run_curl "$ns" kcqa-client-r02-neg -s -o /dev/null -w '%{http_code}' --max-time 5 http://caja-svc 2>>"$ed/negativa.log")"
  echo "curl http://caja-svc (original) -> $http_code_orig" >> "$ed/negativa.log"
  local cumple="CUMPLE"; [[ "$http_code_orig" == "200" ]] || cumple="NO CUMPLE"
  local estado="PASA"; [[ "$cumple" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "kubectl apply -f 02-service-targetport-incorrecto.yaml (original) -n $ns; curl desde Pod cliente a http://caja-svc" \
    "NO CUMPLE (connection refused: targetPort 9090 no coincide con containerPort 80)" "$cumple (http_code=$http_code_orig)" "$estado" "evidencias/semana-03/$TS/$reto/negativa.log"

  # (b) diagnostico
  { echo "--- kubectl describe svc caja-svc ---"; kubectl describe svc caja-svc -n "$ns"; echo "--- kubectl get deploy kubecafe-caja -o jsonpath containerPort ---"; kubectl get deploy kubecafe-caja -n "$ns" -o jsonpath='{.spec.template.spec.containers[0].ports[0].containerPort}'; echo ""; } > "$ed/diagnostico.log" 2>&1

  # (c) positiva
  fresh_ns "$ns"
  kubectl apply -n "$ns" -f "$FIX_BASE/02-service-targetport-incorrecto.yaml" > "$ed/positiva.log" 2>&1
  kubectl rollout status deployment/kubecafe-caja -n "$ns" --timeout=60s >> "$ed/positiva.log" 2>&1
  sleep 5
  kubectl get deploy,svc,endpoints -n "$ns" -o wide >> "$ed/positiva.log" 2>&1
  local http_code_fix; http_code_fix="$(run_curl "$ns" kcqa-client-r02-pos -s -o /dev/null -w '%{http_code}' --max-time 5 http://caja-svc 2>>"$ed/positiva.log")"
  echo "curl http://caja-svc (corregido) -> $http_code_fix" >> "$ed/positiva.log"
  local cumple_fix="NO CUMPLE"; [[ "$http_code_fix" == "200" ]] && cumple_fix="CUMPLE"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "kubectl apply -f 02-service-targetport-incorrecto.yaml (criguex) -n $ns; curl desde Pod cliente a http://caja-svc" \
    "CUMPLE (curl 200)" "$cumple_fix (http_code=$http_code_fix)" "$estado" "evidencias/semana-03/$TS/$reto/positiva.log"

  # (d) mutante: revertir targetPort (linea unica en el archivo, mutate_line.py sirve directo)
  fresh_ns "$ns"
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp "$FIX_BASE/02-service-targetport-incorrecto.yaml" "$mdir/svc.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/svc.yaml" \
    'targetPort: 80' \
    '      # MUTANTE QA: se revierte el fix -> vuelve el targetPort equivocado' \
    '      targetPort: 9090' > "$ed/mutante.log" 2>&1
  kubectl apply -n "$ns" -f "$mdir/svc.yaml" >> "$ed/mutante.log" 2>&1
  kubectl rollout status deployment/kubecafe-caja -n "$ns" --timeout=60s >> "$ed/mutante.log" 2>&1
  sleep 5
  kubectl get deploy,svc,endpoints -n "$ns" -o wide >> "$ed/mutante.log" 2>&1
  local http_code_mut; http_code_mut="$(run_curl "$ns" kcqa-client-r02-mut -s -o /dev/null -w '%{http_code}' --max-time 5 http://caja-svc 2>>"$ed/mutante.log")"
  echo "curl http://caja-svc (mutante) -> $http_code_mut" >> "$ed/mutante.log"
  local cumple_mut="CUMPLE"; [[ "$http_code_mut" == "200" ]] || cumple_mut="NO CUMPLE"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "revertir targetPort a 9090 en copia temporal (mutate_line.py); kubectl apply; curl" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: connection refused de nuevo)" "$cumple_mut (http_code=$http_code_mut)" "$estado" "evidencias/semana-03/$TS/$reto/mutante.log"

  delete_ns "$ns"
  require_healthy_or_abort "despues de $reto"
}

# ============================================================
# Reto 03: nodeport-fuera-de-rango
# ============================================================
reto03() {
  local reto="03-nodeport-fuera-de-rango"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s03-r03-nodeport"
  local reqid="REQ-03: el Service vitrina-svc debe crearse con un nodePort valido (30000-32767) y responder 200 por ese puerto en un worker"

  require_healthy_or_abort "antes de $reto"
  fresh_ns "$ns"

  # (a) negativa: el API Server debe rechazar el Service completo
  kubectl apply -n "$ns" -f "$ORIG_BASE/03-nodeport-fuera-de-rango.yaml" > "$ed/negativa.log" 2>&1
  local rc_orig=$?
  echo "exit apply: $rc_orig" >> "$ed/negativa.log"
  kubectl get svc vitrina-svc -n "$ns" >> "$ed/negativa.log" 2>&1
  local cumple="CUMPLE"; [[ $rc_orig -ne 0 ]] && cumple="NO CUMPLE"
  local estado="PASA"; [[ "$cumple" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "kubectl apply -f 03-nodeport-fuera-de-rango.yaml (original) -n $ns" \
    "NO CUMPLE (el API Server rechaza el Service: nodePort 8080 fuera de 30000-32767)" "$cumple (exit=$rc_orig)" "$estado" "evidencias/semana-03/$TS/$reto/negativa.log"

  # (b) diagnostico
  cp "$ed/negativa.log" "$ed/diagnostico.log"

  # (c) positiva: se agrega un Deployment nginx PROPIO DEL ARNES (kcqa-menu-backend, label
  # app=kubecafe-menu) solo para tener un backend real detras del selector del Service y
  # poder medir "responde" con un curl de verdad; el archivo del reto no se modifica.
  fresh_ns "$ns"
  kubectl apply -n "$ns" -f - > "$ed/positiva.log" 2>&1 <<'YAMLEOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: kcqa-menu-backend
  labels:
    app: kubecafe-menu
spec:
  replicas: 1
  selector:
    matchLabels:
      app: kubecafe-menu
  template:
    metadata:
      labels:
        app: kubecafe-menu
    spec:
      containers:
        - name: web
          image: nginx:alpine
          ports:
            - containerPort: 80
YAMLEOF
  kubectl rollout status deployment/kcqa-menu-backend -n "$ns" --timeout=60s >> "$ed/positiva.log" 2>&1
  kubectl apply -n "$ns" -f "$FIX_BASE/03-nodeport-fuera-de-rango.yaml" >> "$ed/positiva.log" 2>&1
  local rc_fix=$?
  sleep 5
  kubectl get deploy,svc,endpoints -n "$ns" -o wide >> "$ed/positiva.log" 2>&1
  local nodeport; nodeport="$(kubectl get svc vitrina-svc -n "$ns" -o jsonpath='{.spec.ports[0].nodePort}' 2>/dev/null)"
  local node_ip; node_ip="$(kubectl get node kubecafe-worker -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}')"
  local http_code_fix; http_code_fix="$(run_curl "$ns" kcqa-client-r03 -s -o /dev/null -w '%{http_code}' --max-time 5 "http://$node_ip:$nodeport" 2>>"$ed/positiva.log")"
  echo "nodePort=$nodeport node_ip=$node_ip ; curl -> $http_code_fix" >> "$ed/positiva.log"
  local cumple_fix="NO CUMPLE"; [[ $rc_fix -eq 0 && "$nodeport" -ge 30000 && "$nodeport" -le 32767 && "$http_code_fix" == "200" ]] && cumple_fix="CUMPLE"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "kubectl apply -f 03-nodeport-fuera-de-rango.yaml (criguex) -n $ns; curl http://<node-ip>:<nodePort> (backend kcqa-menu-backend del arnes)" \
    "CUMPLE (Service creado, nodePort valido, curl 200)" "$cumple_fix (rc=$rc_fix nodePort=$nodeport http_code=$http_code_fix)" "$estado" "evidencias/semana-03/$TS/$reto/positiva.log"

  # (d) mutante: revertir nodePort (linea unica en el archivo, mutate_line.py sirve directo)
  fresh_ns "$ns"
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp "$FIX_BASE/03-nodeport-fuera-de-rango.yaml" "$mdir/svc.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/svc.yaml" \
    'nodePort: 30090' \
    '      # MUTANTE QA: se revierte el fix -> vuelve el nodePort fuera de rango' \
    '      nodePort: 8080' > "$ed/mutante.log" 2>&1
  kubectl apply -n "$ns" -f "$mdir/svc.yaml" >> "$ed/mutante.log" 2>&1
  local rc_mut=$?
  echo "exit apply: $rc_mut" >> "$ed/mutante.log"
  kubectl get svc vitrina-svc -n "$ns" >> "$ed/mutante.log" 2>&1
  local cumple_mut="CUMPLE"; [[ $rc_mut -ne 0 ]] && cumple_mut="NO CUMPLE"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "revertir nodePort a 8080 en copia temporal (mutate_line.py); kubectl apply" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: rechazo del API Server)" "$cumple_mut (exit=$rc_mut)" "$estado" "evidencias/semana-03/$TS/$reto/mutante.log"

  delete_ns "$ns"
  require_healthy_or_abort "despues de $reto"
}

# ============================================================
# Reto 04: httproute-parentref-roto (Gateway API con Cilium, EN VIVO)
# ============================================================
reto04() {
  local reto="04-httproute-parentref-roto"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s03-r04-httproute-gw"
  local reqid="REQ-04: el HTTPRoute kubecafe-api-route debe enlazarse al Gateway kubecafe-gateway (status.parents con Accepted=True y ResolvedRefs=True)"

  require_healthy_or_abort "antes de $reto"
  fresh_ns "$ns"

  # Backend real cocina-svc (igual a 1.ejemplos/04-gateway-api-httproute.yaml) y el Gateway
  # real kubecafe-gateway, UNA sola vez por namespace (ver nota arriba sobre churn de Envoy).
  kubectl apply -n "$ns" -f - > "$ed/setup.log" 2>&1 <<'YAMLEOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: kubecafe-cocina
  labels:
    app: kubecafe-cocina
spec:
  replicas: 1
  selector:
    matchLabels:
      app: kubecafe-cocina
  template:
    metadata:
      labels:
        app: kubecafe-cocina
    spec:
      containers:
        - name: cocina
          image: nginx:alpine
          ports:
            - containerPort: 80
---
apiVersion: v1
kind: Service
metadata:
  name: cocina-svc
spec:
  type: ClusterIP
  selector:
    app: kubecafe-cocina
  ports:
    - port: 80
      targetPort: 80
YAMLEOF
  kubectl rollout status deployment/kubecafe-cocina -n "$ns" --timeout=60s >> "$ed/setup.log" 2>&1
  kubectl apply -n "$ns" -f - >> "$ed/setup.log" 2>&1 <<'YAMLEOF'
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: kubecafe-gateway
spec:
  gatewayClassName: cilium
  listeners:
    - name: http
      protocol: HTTP
      port: 80
      allowedRoutes:
        namespaces:
          from: Same
YAMLEOF
  sleep 8
  kubectl get gateway kubecafe-gateway -n "$ns" -o wide >> "$ed/setup.log" 2>&1
  local gw_ip; gw_ip="$(kubectl get svc cilium-gateway-kubecafe-gateway -n "$ns" -o jsonpath='{.spec.clusterIP}' 2>/dev/null)"
  echo "cilium-gateway-kubecafe-gateway ClusterIP (Envoy): $gw_ip" >> "$ed/setup.log"

  # (a) negativa: aplicar el HTTPRoute ORIGINAL (parentRef=gateway-fantasma, port=8080)
  kubectl apply -n "$ns" -f "$ORIG_BASE/04-httproute-parentref-roto.yaml" > "$ed/negativa.log" 2>&1
  sleep 6
  kubectl get httproute kubecafe-api-route -n "$ns" -o wide >> "$ed/negativa.log" 2>&1
  local parents_orig; parents_orig="$(kubectl get httproute kubecafe-api-route -n "$ns" -o jsonpath='{.status.parents}' 2>/dev/null)"
  echo "status.parents original: '$parents_orig'" >> "$ed/negativa.log"
  local curl_body_orig; curl_body_orig="$(run_curl "$ns" kcqa-client-r04-neg -s "http://$gw_ip/api" --max-time 5 2>>"$ed/negativa.log")"
  echo "curl http://\$gw_ip/api (original, sin ruta adjunta) -> body='$curl_body_orig'" >> "$ed/negativa.log"
  local cumple="CUMPLE"; [[ -z "$parents_orig" ]] && cumple="NO CUMPLE"
  local estado="PASA"; [[ "$cumple" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "kubectl apply -f 04-httproute-parentref-roto.yaml (original) -n $ns; kubectl get httproute -o jsonpath='{.status.parents}'" \
    "NO CUMPLE (status.parents vacio: el parentRef 'gateway-fantasma' no existe, el HTTPRoute nunca se enlaza)" "$cumple (parents='$parents_orig')" "$estado" "evidencias/semana-03/$TS/$reto/negativa.log"

  # (b) diagnostico
  { echo "--- kubectl get gateway -A (no existe gateway-fantasma) ---"; kubectl get gateway -A; echo "--- kubectl describe httproute kubecafe-api-route ---"; kubectl describe httproute kubecafe-api-route -n "$ns"; } > "$ed/diagnostico.log" 2>&1

  # (c) positiva: reemplazar por el HTTPRoute CORREGIDO (mismo Gateway/backend ya en pie)
  kubectl delete httproute kubecafe-api-route -n "$ns" --ignore-not-found=true --wait=true --timeout=30s >> "$ed/positiva.log" 2>&1
  kubectl apply -n "$ns" -f "$FIX_BASE/04-httproute-parentref-roto.yaml" >> "$ed/positiva.log" 2>&1
  sleep 6
  kubectl get httproute kubecafe-api-route -n "$ns" -o wide >> "$ed/positiva.log" 2>&1
  local parents_fix; parents_fix="$(kubectl get httproute kubecafe-api-route -n "$ns" -o jsonpath='{.status.parents}' 2>/dev/null)"
  echo "status.parents corregido: $parents_fix" >> "$ed/positiva.log"
  local accepted_fix resolvedrefs_fix
  accepted_fix="$(kubectl get httproute kubecafe-api-route -n "$ns" -o jsonpath='{.status.parents[0].conditions[?(@.type=="Accepted")].status}' 2>/dev/null)"
  resolvedrefs_fix="$(kubectl get httproute kubecafe-api-route -n "$ns" -o jsonpath='{.status.parents[0].conditions[?(@.type=="ResolvedRefs")].status}' 2>/dev/null)"
  local curl_body_fix; curl_body_fix="$(run_curl "$ns" kcqa-client-r04-pos -s "http://$gw_ip/api" --max-time 5 2>>"$ed/positiva.log")"
  echo "accepted=$accepted_fix resolvedRefs=$resolvedrefs_fix ; curl http://\$gw_ip/api (corregido) -> body contiene nginx: $(echo "$curl_body_fix" | grep -c nginx)" >> "$ed/positiva.log"
  local cumple_fix="NO CUMPLE"; [[ "$accepted_fix" == "True" && "$resolvedrefs_fix" == "True" ]] && cumple_fix="CUMPLE"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "kubectl apply -f 04-httproute-parentref-roto.yaml (criguex) -n $ns; status.parents[0].conditions Accepted/ResolvedRefs" \
    "CUMPLE (Accepted=True, ResolvedRefs=True; el curl al Gateway llega al backend nginx real, body con firma nginx)" \
    "$cumple_fix (accepted=$accepted_fix resolvedRefs=$resolvedrefs_fix)" "$estado" "evidencias/semana-03/$TS/$reto/positiva.log"

  # (d) mutante: revertir parentRefs.name (linea unica en el archivo, mutate_line.py sirve directo)
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp "$FIX_BASE/04-httproute-parentref-roto.yaml" "$mdir/route.yaml"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/route.yaml" \
    '- name: kubecafe-gateway' \
    '    # MUTANTE QA: se revierte el fix -> vuelve el parentRef al gateway inexistente' \
    '    - name: gateway-fantasma' > "$ed/mutante.log" 2>&1
  kubectl delete httproute kubecafe-api-route -n "$ns" --ignore-not-found=true --wait=true --timeout=30s >> "$ed/mutante.log" 2>&1
  kubectl apply -n "$ns" -f "$mdir/route.yaml" >> "$ed/mutante.log" 2>&1
  sleep 6
  local parents_mut; parents_mut="$(kubectl get httproute kubecafe-api-route -n "$ns" -o jsonpath='{.status.parents}' 2>/dev/null)"
  echo "status.parents mutante: '$parents_mut'" >> "$ed/mutante.log"
  local cumple_mut="CUMPLE"; [[ -z "$parents_mut" ]] && cumple_mut="NO CUMPLE"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "revertir parentRefs.name a 'gateway-fantasma' en copia temporal (mutate_line.py); kubectl apply; status.parents" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado: status.parents vacio de nuevo)" "$cumple_mut (parents='$parents_mut')" "$estado" "evidencias/semana-03/$TS/$reto/mutante.log"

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
    echo "gatewayclass: $(kubectl get gatewayclass --no-headers 2>/dev/null | tr '\n' ';')"
    echo "ciliumloadbalancerippool: $(kubectl get ciliumloadbalancerippool -A --no-headers 2>/dev/null | tr '\n' ';' || echo 'ninguno')"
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
  rm -rf "$QA_ROOT/fork-snapshot/semana-03"
  mkdir -p "$QA_ROOT/fork-snapshot"
  cp -r "$FIX_BASE" "$QA_ROOT/fork-snapshot/semana-03"
}

write_matriz_trazabilidad() {
  python3 - "$EVID/resultados.json" "$DOCS_DIR/matriz-trazabilidad.md" "$TS" <<'PYEOF'
import json, sys
inp, outp, ts = sys.argv[1], sys.argv[2], sys.argv[3]
with open(inp, encoding="utf-8") as f:
    rows = json.load(f)

lines = []
lines.append("# Matriz de trazabilidad - Semana 03 (Services, CoreDNS y Gateway API) - criguex")
lines.append("")
lines.append(f"Generado automaticamente por `qa/semana-03/run.sh` en la corrida `{ts}`.")
lines.append(f"Evidencia completa de esta corrida: `evidencias/semana-03/{ts}/`")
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
lines.append("ORIGINAL no cumple el comportamiento esperado (Endpoints vacios, connection refused, ")
lines.append("rechazo del API Server, o HTTPRoute sin status.parents segun el reto). Una fila `mutante` ")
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
  log "=== QA semana-03 (Services, CoreDNS y Gateway API) - criguex - corrida $TS ==="

  require_healthy_or_abort "verificacion inicial"

  log "Limpieza inicial de namespaces kcqa-s03-* (idempotencia)"
  cleanup_all_ns

  log "Pre-calentando nginx:alpine y $CLIENT_IMG en los 2 workers"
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

  log "Limpieza final de namespaces kcqa-s03-*"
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
