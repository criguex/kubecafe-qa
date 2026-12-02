#!/usr/bin/env bash
# ~/k8s/kubecafe-qa/qa/semana-06/run.sh
#
# Arnes QA reproducible de la Semana 06 (Helm: Charts, Values, Templates, Releases) del
# workshop "De Cero a Capitan en Kubernetes", para la copia de criguex en el fork.
#
# Idempotente: se puede correr varias veces seguidas y debe dar el MISMO resultado.
# Termina con 'exit 0' SOLO si todo paso (validador oficial 6/6 + las pruebas de cada reto).
#
# Por cada reto corre, segun aplique:
#   (a) negativa : helm lint/template/install del ORIGINAL roto -> la aserción debe FALLAR
#   (b) positiva : helm lint/template/install del CORREGIDO (copia de criguex) -> debe PASAR
#   (c) mutante  : copia temporal del corregido con el defecto reintroducido -> debe volver
#                  a FALLAR (el mutante debe quedar "muerto", es decir detectado)
#
# Namespaces con prefijo 'kcqa-s06-rNN', UNO A LA VEZ: se crea, se usa en las 3 fases, se
# borran los objetos entre fases (helm uninstall) y se borra el namespace completo (y se
# espera a que desaparezca) antes de pasar al siguiente reto. Todas las llamadas a
# kubectl/helm fijan --context/--kube-context kind-kubecafe explicitamente porque el
# kubeconfig del host se comparte con otro cluster (kind-kubecafe2) usado por otro agente.
#
# Este script NUNCA borra ni recrea el cluster 'kubecafe', nunca toca namespaces sin el
# prefijo kcqa-, y nunca corre pruebas en paralelo.

set -uo pipefail

QA_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FORK="${FORK:-$HOME/k8s/Fundamentos-Kubernetes}"
ORIG_BASE="$FORK/semana-06-helm/2.reto-roto"
FIX_BASE="$FORK/aportes-comunidad/soluciones-retos/criguex/semana-06"
export PATH="$QA_ROOT/bin:$HOME/.local/bin:$PATH"
CTX="kind-kubecafe"

TS="$(date +%Y%m%d-%H%M%S)"
EVID="$QA_ROOT/evidencias/semana-06/$TS"
MUT_SCRATCH="$QA_ROOT/mutantes-tmp"
DOCS_DIR="$QA_ROOT/docs/semana-06"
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

kx() { kubectl --context "$CTX" "$@"; }
hx() { helm --kube-context "$CTX" "$@"; }

# ============================================================
# Salud del cluster (regla critica del incidente del 2-dic)
# ============================================================
check_cluster_health() {
  log "Chequeo de salud del cluster kind-kubecafe"
  local nodes_out ready_count cilium_out cilium_not_running
  nodes_out="$(kx get nodes --no-headers 2>&1)"
  ready_count="$(echo "$nodes_out" | awk '$2=="Ready"' | wc -l | tr -d ' ')"
  cilium_out="$(kx -n kube-system get pods -l k8s-app=cilium --no-headers 2>&1)"
  cilium_not_running="$(echo "$cilium_out" | awk '$3!="Running"' | wc -l | tr -d ' ')"
  echo "$nodes_out" > "$EVID/_salud-nodes.log"
  echo "$cilium_out" > "$EVID/_salud-cilium.log"
  log "nodos Ready: $ready_count/3"
  log "cilium pods no-Running: $cilium_not_running"
  if [[ "$ready_count" -lt 3 ]]; then
    log "CLUSTER NO SANO (nodos Ready=$ready_count/3). ABORTANDO sin tocar nada mas."
    exit 2
  fi
  if [[ "$cilium_not_running" -gt 0 ]]; then
    log "CLUSTER NO SANO (algun pod de cilium no esta Running). ABORTANDO."
    exit 2
  fi
  log "Cluster sano: 3/3 nodos Ready, pods de cilium Running."
}

digest_of_chart() { ( cd "$1" && git rev-parse --is-inside-work-tree >/dev/null 2>&1 && git log -1 --format=%H -- . 2>/dev/null ) || echo "sin-git"; }

ns_wait_gone() {
  local ns="$1" i=0
  while kx get ns "$ns" >/dev/null 2>&1; do
    sleep 3
    i=$((i+1))
    if [[ $i -gt 40 ]]; then
      log "ADVERTENCIA: namespace $ns tarda en desaparecer (sigue 'Terminating' tras 120s)"
      break
    fi
  done
}

ns_cleanup() {
  local ns="$1"
  # Desinstala cualquier release de Helm que quede en el namespace (si existe)
  local rels
  rels="$(hx -n "$ns" list -q 2>/dev/null || true)"
  if [[ -n "$rels" ]]; then
    while IFS= read -r r; do
      [[ -z "$r" ]] && continue
      hx -n "$ns" uninstall "$r" >/dev/null 2>&1 || true
    done <<< "$rels"
  fi
  kx delete ns "$ns" --ignore-not-found --wait=false >/dev/null 2>&1 || true
  ns_wait_gone "$ns"
}

ns_create() {
  local ns="$1"
  ns_cleanup "$ns"
  kx create ns "$ns" > /dev/null
  sleep 2
}

# Espera N intentos de 3s a que el pod con ese selector este Ready; devuelve el ultimo
# 'kubectl get pod' human-readable en stdout y deja phase/restarts en variables globales.
LAST_PHASE=""; LAST_RESTARTS=""; LAST_READY="false"
wait_pod_state() {
  local ns="$1" sel="$2" max_tries="${3:-10}"
  local i=0
  while [[ $i -lt $max_tries ]]; do
    sleep 3
    local line
    line="$(kx -n "$ns" get pods -l "$sel" --no-headers 2>/dev/null | head -1)"
    if [[ -n "$line" ]]; then
      LAST_PHASE="$(kx -n "$ns" get pods -l "$sel" -o jsonpath='{.items[0].status.phase}' 2>/dev/null)"
      LAST_RESTARTS="$(kx -n "$ns" get pods -l "$sel" -o jsonpath='{.items[0].status.containerStatuses[0].restartCount}' 2>/dev/null)"
      LAST_READY="$(kx -n "$ns" get pods -l "$sel" -o jsonpath='{.items[0].status.containerStatuses[0].ready}' 2>/dev/null)"
      if [[ "$LAST_READY" == "true" ]]; then
        return 0
      fi
    fi
    i=$((i+1))
  done
  return 1
}

# Igual que mutate_line.py pero SIN insertar una linea de comentario antes del
# reemplazo. Se usa cuando la linea objetivo esta inmediatamente antes de una accion
# de Go template con recorte de espacio a la izquierda ('{{-'): ese recorte se come
# el salto de linea anterior, así que una linea de comentario insertada ahí quedaria
# pegada (sin salto de linea) al YAML generado y cambiaria el defecto que se quiere
# reproducir. Mantiene la regla de "nunca mutar texto dentro de comentarios": compara
# por coincidencia EXACTA de la linea completa (tras strip()), igual que mutate_line.py.
mutate_raw() {
  local file="$1" old="$2" new="$3"
  python3 - "$file" "$old" "$new" <<'EOF'
import sys
path, old, new = sys.argv[1:4]
with open(path, encoding="utf-8") as f:
    lines = f.read().split("\n")
out = []
replaced = False
for line in lines:
    if (not replaced) and line.strip() == old:
        out.append(new)
        replaced = True
    else:
        out.append(line)
if not replaced:
    print(f"ERROR: no se encontro la linea objetivo exacta {old!r} en {path}", file=sys.stderr)
    sys.exit(1)
with open(path, "w", encoding="utf-8") as f:
    f.write("\n".join(out))
print(f"mutacion (sin comentario, por el recorte '{{{{-') aplicada en {path}: {old!r} -> {new!r}")
EOF
}

# Busca, entre TODOS los pods que calcen con el selector (no solo items[0]), algun
# contenedor en waiting.reason de ErrImagePull o ImagePullBackOff. Necesario porque
# durante un 'helm upgrade' que ademas sube replicaCount, puede quedar un Pod viejo
# sano conviviendo con los Pods nuevos rotos, y items[0] no garantiza traer el roto.
any_bad_image_reason() {
  local ns="$1" sel="$2"
  kx -n "$ns" get pods -l "$sel" -o jsonpath='{range .items[*]}{range .status.containerStatuses[*]}{.state.waiting.reason}{"\n"}{end}{end}' 2>/dev/null \
    | grep -E 'ErrImagePull|ImagePullBackOff' | head -1
}

# ============================================================
# Validador oficial del repositorio (regex de generar-asistentes.js)
# ============================================================
run_official_validator() {
  log "Validador oficial: verificar-reto.sh criguex semana-06"
  ( cd "$FORK" && bash scripts/verificar-reto.sh criguex semana-06 ) > "$EVID/validador-oficial.log" 2>&1
  local verif_rc=$?
  echo "exit code verificar-reto.sh: $verif_rc" >> "$EVID/validador-oficial.log"

  log "evaluateUserProgress('criguex', discoverOfficialChallenges())"
  ( cd "$FORK" && node - <<'EOF'
const { discoverOfficialChallenges, evaluateUserProgress } = require('./scripts/generar-asistentes.js');
const official = discoverOfficialChallenges();
const result = evaluateUserProgress('criguex', official);
const semana06 = result.detailedReport.find(r => r.weekKey === 'semana-06');
console.log(JSON.stringify({ semana06, points: result.points, rango: result.rango }, null, 2));
if (!semana06 || !semana06.isComplete || semana06.solvedCount !== 6) {
  console.log('RESULTADO: FALLA, no esta 6/6');
  process.exitCode = 1;
} else {
  console.log('RESULTADO: OK 6/6 semana-06 completa');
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
  record "validador-oficial" "oficial" "Validador del bot (generar-asistentes.js) debe reportar 6/6 en semana-06" \
    "bash scripts/verificar-reto.sh criguex semana-06 && node evaluateUserProgress + test-validadores.js" \
    "exit 0 en los 3 (6/6)" "verif=$verif_rc eval=$eval_rc smoke=$smoke_rc" "$estado" \
    "evidencias/semana-06/$TS/{validador-oficial.log,evaluateUserProgress.log,test-validadores.log}"
}

# ============================================================
# Chequeos estaticos sobre las 6 soluciones (helm lint/template + yamllint + dry-run)
# ============================================================
run_estaticos() {
  local ed="$EVID/00-estaticos"; mkdir -p "$ed"
  source "$QA_ROOT/.venv/bin/activate"
  local fails=0
  for reto in 01-chart-metadata-roto 02-template-values-roto 03-template-indentacion-nindent \
              04-service-port-mismatch 05-helm-hook-test-roto 06-helm-cli-upgrade-rollback; do
    {
      echo "### $reto: helm lint (corregido) ###"
      hx lint "$FIX_BASE/$reto"
    } >> "$ed/log.txt" 2>&1
    local lint_rc=$?
    {
      echo "### $reto: helm template (corregido) ###"
    } >> "$ed/log.txt"
    hx template kcqa-s06 "$FIX_BASE/$reto" > "$ed/rendered-$reto.yaml" 2>>"$ed/log.txt"
    local template_rc=$?
    echo "lint_rc=$lint_rc template_rc=$template_rc" >> "$ed/log.txt"
    yamllint -d "{extends: relaxed, rules: {line-length: disable}}" "$ed/rendered-$reto.yaml" >> "$ed/yamllint-$reto.log" 2>&1
    local yl_rc=$?
    kx apply --dry-run=server -n default -f "$ed/rendered-$reto.yaml" >> "$ed/dry-run-$reto.log" 2>&1
    local dr_rc=$?
    local estado="PASA"
    if [[ $lint_rc -ne 0 || $template_rc -ne 0 || $yl_rc -ne 0 || $dr_rc -ne 0 ]]; then
      estado="FALLA"
      fails=$((fails+1))
    fi
    record "$reto" "estaticos" "El chart corregido debe pasar helm lint, helm template, yamllint y kubectl apply --dry-run=server" \
      "helm lint/template + yamllint -c + kubectl apply --dry-run=server sobre el render" \
      "exit 0 en los 4" "lint_rc=$lint_rc template_rc=$template_rc yamllint_rc=$yl_rc dryrun_rc=$dr_rc" "$estado" \
      "evidencias/semana-06/$TS/00-estaticos/{log.txt,rendered-$reto.yaml,yamllint-$reto.log,dry-run-$reto.log}"
  done
  deactivate 2>/dev/null || true
}

echo "entorno.txt" > /dev/null
cat > "$EVID/entorno.txt" <<EOF
Corrida: $TS
kubectl: $(kx version 2>&1 | tr '\n' ' ')
helm: $(helm version 2>&1)
cluster: $(kx get nodes -o wide 2>&1)
EOF

check_cluster_health

# ============================================================
# Reto 01: chart-metadata-roto (apiVersion v1 + type invalido; version no-semver laxa)
# ============================================================
reto01() {
  local reto="01-chart-metadata-roto"; local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s06-r01"
  local reqid="REQ-01: Chart.yaml debe usar apiVersion v2 (requisito para 'type: application') y version en SemVer; helm lint debe aprobar el chart"

  # (a) negativa: helm lint del original debe FALLAR
  hx lint "$ORIG_BASE/$reto" > "$ed/negativa-lint.log" 2>&1
  local neg_rc=$?
  echo "exit=$neg_rc" >> "$ed/negativa-lint.log"
  local cumple_neg="CUMPLE"; [[ $neg_rc -ne 0 ]] && cumple_neg="NO CUMPLE (lint falla, como se espera del original roto)"
  local estado="PASA"; [[ $neg_rc -eq 0 ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "helm lint $ORIG_BASE/$reto" \
    "NO CUMPLE (helm lint debe rechazar apiVersion v1 + type: application)" "$cumple_neg" "$estado" \
    "evidencias/semana-06/$TS/$reto/negativa-lint.log"
  log "[$reto] NOTA: no se instala el ORIGINAL en vivo porque el defecto es de EMPAQUETADO" \
      "(metadata del Chart), no de runtime: helm template SI renderiza un Deployment valido" \
      "con el Chart.yaml roto (confirmado en docs/semana-06/hallazgos.md). La aserción real" \
      "de este reto es helm lint, no el comportamiento del Pod."

  # (b) positiva: helm lint del corregido debe PASAR, y en vivo el Pod debe llegar a Ready
  hx lint "$FIX_BASE/$reto" > "$ed/positiva-lint.log" 2>&1
  local pos_rc=$?
  echo "exit=$pos_rc" >> "$ed/positiva-lint.log"
  local estado2="PASA"; [[ $pos_rc -ne 0 ]] && estado2="FALLA"
  record "$reto" "positiva-lint" "$reqid" "helm lint $FIX_BASE/$reto" \
    "CUMPLE (helm lint sin errores)" "$([[ $pos_rc -eq 0 ]] && echo CUMPLE || echo 'NO CUMPLE')" "$estado2" \
    "evidencias/semana-06/$TS/$reto/positiva-lint.log"

  ns_create "$ns"
  hx -n "$ns" install "$ns" "$FIX_BASE/$reto" > "$ed/positiva-install.log" 2>&1
  wait_pod_state "$ns" "app=reto-01" 10
  { kx -n "$ns" get pods -l app=reto-01 -o wide; echo "phase=$LAST_PHASE restarts=$LAST_RESTARTS ready=$LAST_READY"; } >> "$ed/positiva-install.log"
  local cumple_live="NO CUMPLE"; [[ "$LAST_READY" == "true" && "$LAST_RESTARTS" == "0" ]] && cumple_live="CUMPLE (Running, Ready, 0 restarts)"
  local estado3="PASA"; [[ "$cumple_live" != CUMPLE* ]] && estado3="FALLA"
  record "$reto" "positiva-live" "$reqid (en vivo)" "helm install $ns $FIX_BASE/$reto -n $ns; kubectl get pods -l app=reto-01" \
    "CUMPLE (Pod Running/Ready, 0 restarts)" "$cumple_live" "$estado3" \
    "evidencias/semana-06/$TS/$reto/positiva-install.log"
  ns_cleanup "$ns"

  # (c) mutante: reintroducir apiVersion v1 en copia temporal del corregido -> lint debe volver a fallar
  local mdir="$MUT_SCRATCH/s06-$reto-mutante"
  rm -rf "$mdir"; cp -r "$FIX_BASE/$reto" "$mdir"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/Chart.yaml" "apiVersion: v2" \
    "# MUTANTE: se reintroduce apiVersion v1 para comprobar que helm lint lo vuelve a detectar" \
    "apiVersion: v1" > "$ed/mutante-aplicar.log" 2>&1
  hx lint "$mdir" > "$ed/mutante-lint.log" 2>&1
  local mut_rc=$?
  echo "exit=$mut_rc" >> "$ed/mutante-lint.log"
  local cumple_mut="CUMPLE (mutante detectado: lint vuelve a fallar)"; [[ $mut_rc -eq 0 ]] && cumple_mut="NO CUMPLE (mutante SOBREVIVIO: lint no lo detecto)"
  local estado4="PASA"; [[ $mut_rc -eq 0 ]] && estado4="FALLA"
  record "$reto" "mutante" "$reqid (mutante)" "mutate_line.py Chart.yaml 'apiVersion: v2'->'apiVersion: v1'; helm lint" \
    "NO CUMPLE (mutante MUERTO/detectado)" "$cumple_mut" "$estado4" \
    "evidencias/semana-06/$TS/$reto/{mutante-aplicar.log,mutante-lint.log}"
  rm -rf "$mdir"
}

# ============================================================
# Reto 02: template-values-roto (.Values.imagen.tag no existe)
# ============================================================
reto02() {
  local reto="02-template-values-roto"; local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s06-r02"
  local reqid="REQ-02: el Deployment debe leer la imagen desde .Values.image.tag (clave real de values.yaml); helm template/install deben completarse sin error de template"

  hx lint "$ORIG_BASE/$reto" > "$ed/negativa-lint.log" 2>&1; local neg_rc=$?
  echo "exit=$neg_rc" >> "$ed/negativa-lint.log"
  local cumple_neg="CUMPLE"; [[ $neg_rc -ne 0 ]] && cumple_neg="NO CUMPLE (lint/template fallan por nil pointer en .Values.imagen.tag)"
  local estado="PASA"; [[ $neg_rc -eq 0 ]] && estado="FALLA"
  record "$reto" "negativa-lint" "$reqid" "helm lint $ORIG_BASE/$reto" \
    "NO CUMPLE (nil pointer evaluating interface {}.tag)" "$cumple_neg" "$estado" \
    "evidencias/semana-06/$TS/$reto/negativa-lint.log"

  ns_create "$ns"
  hx -n "$ns" install "$ns" "$ORIG_BASE/$reto" > "$ed/negativa-install.log" 2>&1
  local neg_install_rc=$?
  echo "exit=$neg_install_rc" >> "$ed/negativa-install.log"
  local cumple_neg2="CUMPLE"; [[ $neg_install_rc -ne 0 ]] && cumple_neg2="NO CUMPLE (helm install falla en vivo, template invalido)"
  local estado_i="PASA"; [[ $neg_install_rc -eq 0 ]] && estado_i="FALLA"
  record "$reto" "negativa-live" "$reqid (en vivo)" "helm install $ns $ORIG_BASE/$reto -n $ns" \
    "NO CUMPLE (INSTALLATION FAILED: error de template)" "$cumple_neg2" "$estado_i" \
    "evidencias/semana-06/$TS/$reto/negativa-install.log"
  ns_cleanup "$ns"

  hx lint "$FIX_BASE/$reto" > "$ed/positiva-lint.log" 2>&1; local pos_rc=$?
  echo "exit=$pos_rc" >> "$ed/positiva-lint.log"
  local estado2="PASA"; [[ $pos_rc -ne 0 ]] && estado2="FALLA"
  record "$reto" "positiva-lint" "$reqid" "helm lint $FIX_BASE/$reto" \
    "CUMPLE (sin error de template)" "$([[ $pos_rc -eq 0 ]] && echo CUMPLE || echo 'NO CUMPLE')" "$estado2" \
    "evidencias/semana-06/$TS/$reto/positiva-lint.log"

  ns_create "$ns"
  hx -n "$ns" install "$ns" "$FIX_BASE/$reto" > "$ed/positiva-install.log" 2>&1
  wait_pod_state "$ns" "app=reto-02" 10
  { kx -n "$ns" get pods -l app=reto-02 -o wide; kx -n "$ns" get pods -l app=reto-02 -o jsonpath='{.items[0].spec.containers[0].image}'; echo; echo "phase=$LAST_PHASE restarts=$LAST_RESTARTS ready=$LAST_READY"; } >> "$ed/positiva-install.log"
  local img; img="$(kx -n "$ns" get pods -l app=reto-02 -o jsonpath='{.items[0].spec.containers[0].image}' 2>/dev/null)"
  local cumple_live="NO CUMPLE"; [[ "$LAST_READY" == "true" && "$img" == "nginx:alpine" ]] && cumple_live="CUMPLE (Running/Ready, imagen=$img)"
  local estado3="PASA"; [[ "$cumple_live" != CUMPLE* ]] && estado3="FALLA"
  record "$reto" "positiva-live" "$reqid (en vivo)" "helm install; kubectl get pods -o jsonpath image" \
    "CUMPLE (Ready, imagen nginx:alpine)" "$cumple_live" "$estado3" \
    "evidencias/semana-06/$TS/$reto/positiva-install.log"
  ns_cleanup "$ns"

  local mdir="$MUT_SCRATCH/s06-$reto-mutante"
  rm -rf "$mdir"; cp -r "$FIX_BASE/$reto" "$mdir"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/templates/deployment.yaml" \
    'image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"' \
    "# MUTANTE: se reintroduce la clave rota .Values.imagen.tag" \
    '          image: "{{ .Values.image.repository }}:{{ .Values.imagen.tag }}"' > "$ed/mutante-aplicar.log" 2>&1
  hx lint "$mdir" > "$ed/mutante-lint.log" 2>&1; local mut_rc=$?
  echo "exit=$mut_rc" >> "$ed/mutante-lint.log"
  local cumple_mut="CUMPLE (mutante detectado)"; [[ $mut_rc -eq 0 ]] && cumple_mut="NO CUMPLE (mutante SOBREVIVIO)"
  local estado4="PASA"; [[ $mut_rc -eq 0 ]] && estado4="FALLA"
  record "$reto" "mutante" "$reqid (mutante)" "mutate_line.py deployment.yaml -> reintroduce .Values.imagen.tag; helm lint" \
    "NO CUMPLE (mutante MUERTO)" "$cumple_mut" "$estado4" \
    "evidencias/semana-06/$TS/$reto/{mutante-aplicar.log,mutante-lint.log}"
  rm -rf "$mdir"
}

# ============================================================
# Reto 03: template-indentacion-nindent (falta nindent en resources)
# ============================================================
reto03() {
  local reto="03-template-indentacion-nindent"; local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s06-r03"
  local reqid="REQ-03: el bloque resources debe inyectarse con 'toYaml ... | nindent 12' para producir YAML valido"
  source "$QA_ROOT/.venv/bin/activate"

  hx template x "$ORIG_BASE/$reto" > "$ed/negativa-rendered.yaml" 2>&1; local neg_tpl_rc=$?
  yamllint -d "{extends: relaxed, rules: {line-length: disable}}" "$ed/negativa-rendered.yaml" > "$ed/negativa-yamllint.log" 2>&1
  local neg_yl_rc=$?
  local cumple_neg="CUMPLE"; [[ $neg_tpl_rc -eq 0 && $neg_yl_rc -eq 0 ]] && cumple_neg="NO CUMPLE"
  [[ $neg_tpl_rc -ne 0 || $neg_yl_rc -ne 0 ]] && cumple_neg="CUMPLE (helm template o yamllint detectan el YAML invalido)"
  local estado="PASA"; [[ $neg_tpl_rc -eq 0 && $neg_yl_rc -eq 0 ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "helm template + yamllint sobre el original" \
    "NO CUMPLE (helm template falla con parse error, o el YAML resultante es invalido)" "$cumple_neg" "$estado" \
    "evidencias/semana-06/$TS/$reto/{negativa-rendered.yaml,negativa-yamllint.log}"

  ns_create "$ns"
  hx -n "$ns" install "$ns" "$ORIG_BASE/$reto" > "$ed/negativa-install.log" 2>&1
  local neg_install_rc=$?
  echo "exit=$neg_install_rc" >> "$ed/negativa-install.log"
  local cumple_neg2="CUMPLE"; [[ $neg_install_rc -ne 0 ]] && cumple_neg2="NO CUMPLE (helm install falla en vivo, parse error)"
  local estado_i="PASA"; [[ $neg_install_rc -eq 0 ]] && estado_i="FALLA"
  record "$reto" "negativa-live" "$reqid (en vivo)" "helm install $ns $ORIG_BASE/$reto -n $ns" \
    "NO CUMPLE (INSTALLATION FAILED: parse error en deployment.yaml)" "$cumple_neg2" "$estado_i" \
    "evidencias/semana-06/$TS/$reto/negativa-install.log"
  ns_cleanup "$ns"

  hx template x "$FIX_BASE/$reto" > "$ed/positiva-rendered.yaml" 2>&1; local pos_tpl_rc=$?
  yamllint -d "{extends: relaxed, rules: {line-length: disable}}" "$ed/positiva-rendered.yaml" > "$ed/positiva-yamllint.log" 2>&1
  local pos_yl_rc=$?
  local estado2="PASA"; [[ $pos_tpl_rc -ne 0 || $pos_yl_rc -ne 0 ]] && estado2="FALLA"
  record "$reto" "positiva" "$reqid" "helm template + yamllint sobre el corregido" \
    "CUMPLE (YAML valido)" "$([[ $pos_tpl_rc -eq 0 && $pos_yl_rc -eq 0 ]] && echo CUMPLE || echo 'NO CUMPLE')" "$estado2" \
    "evidencias/semana-06/$TS/$reto/{positiva-rendered.yaml,positiva-yamllint.log}"

  ns_create "$ns"
  hx -n "$ns" install "$ns" "$FIX_BASE/$reto" > "$ed/positiva-install.log" 2>&1
  wait_pod_state "$ns" "app=reto-03" 10
  local res_cpu; res_cpu="$(kx -n "$ns" get pods -l app=reto-03 -o jsonpath='{.items[0].spec.containers[0].resources.requests.cpu}' 2>/dev/null)"
  { kx -n "$ns" get pods -l app=reto-03 -o wide; echo "phase=$LAST_PHASE restarts=$LAST_RESTARTS ready=$LAST_READY resources.requests.cpu=$res_cpu"; } >> "$ed/positiva-install.log"
  local cumple_live="NO CUMPLE"; [[ "$LAST_READY" == "true" && "$res_cpu" == "25m" ]] && cumple_live="CUMPLE (Ready, resources.requests.cpu=$res_cpu aplicado)"
  local estado3="PASA"; [[ "$cumple_live" != CUMPLE* ]] && estado3="FALLA"
  record "$reto" "positiva-live" "$reqid (en vivo)" "helm install; kubectl get pods -o jsonpath resources.requests.cpu" \
    "CUMPLE (Ready, requests.cpu=25m)" "$cumple_live" "$estado3" \
    "evidencias/semana-06/$TS/$reto/positiva-install.log"
  ns_cleanup "$ns"

  local mdir="$MUT_SCRATCH/s06-$reto-mutante"
  rm -rf "$mdir"; cp -r "$FIX_BASE/$reto" "$mdir"
  # NOTA: se usa mutate_raw (sin linea de comentario) y NO mutate_line.py aqui, a
  # propósito: la linea objetivo empieza con '{{-' (recorte de espacio a la
  # izquierda), que se come el salto de linea anterior. Insertar una linea de
  # comentario justo antes (como hace mutate_line.py) la deja pegada al YAML
  # generado por toYaml SIN salto de linea entre ambas, lo que cambia el defecto
  # reproducido (deja de ser el mismo "sin nindent" del reto original) y el
  # mutante sobrevive por una razon distinta a la que se queria probar. Se
  # comprobo en vivo: con el comentario insertado, yamllint ya NO detecta error
  # (ver docs/semana-06/hallazgos.md).
  mutate_raw "$mdir/templates/deployment.yaml" \
    '{{- toYaml .Values.resources | nindent 12 }}' \
    '            {{- toYaml .Values.resources }}' > "$ed/mutante-aplicar.log" 2>&1
  hx template x "$mdir" > "$ed/mutante-rendered.yaml" 2>&1; local mut_tpl_rc=$?
  yamllint -d "{extends: relaxed, rules: {line-length: disable}}" "$ed/mutante-rendered.yaml" > "$ed/mutante-yamllint.log" 2>&1
  local mut_yl_rc=$?
  local cumple_mut="NO CUMPLE (mutante SOBREVIVIO)"; [[ $mut_tpl_rc -ne 0 || $mut_yl_rc -ne 0 ]] && cumple_mut="CUMPLE (mutante detectado)"
  local estado4="PASA"; [[ $mut_tpl_rc -eq 0 && $mut_yl_rc -eq 0 ]] && estado4="FALLA"
  record "$reto" "mutante" "$reqid (mutante)" "mutate_raw deployment.yaml -> quita nindent (sin comentario, ver nota); helm template + yamllint" \
    "NO CUMPLE (mutante MUERTO: YAML invalido de nuevo)" "$cumple_mut" "$estado4" \
    "evidencias/semana-06/$TS/$reto/{mutante-aplicar.log,mutante-rendered.yaml,mutante-yamllint.log}"
  rm -rf "$mdir"
  deactivate 2>/dev/null || true
}

# ============================================================
# Reto 04: service-port-mismatch (selector y targetPort desalineados)
# ============================================================
curl_client_check() {
  # kubectl run efimero para probar conectividad HTTP real al Service desde dentro del cluster
  local ns="$1" svc="$2" port="$3" out="$4"
  kx -n "$ns" run kcqa-curl --image=busybox:1.36 --restart=Never -- sleep 30 >> "$out" 2>&1
  sleep 4
  kx -n "$ns" exec kcqa-curl -- wget -qO- -T 3 "http://$svc:$port" >> "$out" 2>&1
  local rc=$?
  kx -n "$ns" delete pod kcqa-curl --ignore-not-found --wait=false >> "$out" 2>&1
  echo "$rc"
}

reto04() {
  local reto="04-service-port-mismatch"; local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s06-r04"
  local reqid="REQ-04: el Service debe tener Endpoints no vacios y responder 200 via curl interno (selector y targetPort alineados con el Deployment/Nginx)"

  ns_create "$ns"
  hx -n "$ns" install "$ns" "$ORIG_BASE/$reto" > "$ed/negativa-install.log" 2>&1
  wait_pod_state "$ns" "app=reto-04-web" 6 || true
  local ep; ep="$(kx -n "$ns" get endpoints "$ns-reto-04-svc" -o jsonpath='{.subsets}' 2>/dev/null)"
  { kx -n "$ns" get endpoints "$ns-reto-04-svc" -o wide; echo "subsets=[$ep]"; } >> "$ed/negativa-install.log"
  local curl_rc; curl_rc="$(curl_client_check "$ns" "$ns-reto-04-svc" 80 "$ed/negativa-install.log")"
  local cumple_neg="CUMPLE"; [[ -z "$ep" ]] && cumple_neg="NO CUMPLE (Endpoints vacios, selector no coincide con ningun Pod)"
  local estado="PASA"; [[ -n "$ep" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "kubectl get endpoints; wget interno al Service" \
    "NO CUMPLE (Endpoints vacios / curl falla)" "$cumple_neg (curl_rc=$curl_rc)" "$estado" \
    "evidencias/semana-06/$TS/$reto/negativa-install.log"
  ns_cleanup "$ns"

  ns_create "$ns"
  hx -n "$ns" install "$ns" "$FIX_BASE/$reto" > "$ed/positiva-install.log" 2>&1
  wait_pod_state "$ns" "app=reto-04-web" 10
  sleep 3
  local ep2; ep2="$(kx -n "$ns" get endpoints "$ns-reto-04-svc" -o jsonpath='{.subsets}' 2>/dev/null)"
  { kx -n "$ns" get endpoints "$ns-reto-04-svc" -o wide; echo "subsets=[$ep2]"; } >> "$ed/positiva-install.log"
  local curl_rc2; curl_rc2="$(curl_client_check "$ns" "$ns-reto-04-svc" 80 "$ed/positiva-install.log")"
  local cumple_pos="NO CUMPLE"; [[ -n "$ep2" && "$curl_rc2" == "0" ]] && cumple_pos="CUMPLE (Endpoints no vacios, curl exitoso)"
  local estado2="PASA"; [[ "$cumple_pos" != CUMPLE* ]] && estado2="FALLA"
  record "$reto" "positiva" "$reqid" "kubectl get endpoints; wget interno al Service" \
    "CUMPLE (Endpoints no vacios, curl 200/contenido)" "$cumple_pos (curl_rc=$curl_rc2)" "$estado2" \
    "evidencias/semana-06/$TS/$reto/positiva-install.log"
  ns_cleanup "$ns"

  local mdir="$MUT_SCRATCH/s06-$reto-mutante"
  rm -rf "$mdir"; cp -r "$FIX_BASE/$reto" "$mdir"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/templates/service.yaml" \
    "app: reto-04-web" \
    "# MUTANTE: se reintroduce el selector equivocado" \
    "    app: reto-04-equivocado" > "$ed/mutante-aplicar.log" 2>&1
  ns_create "$ns"
  hx -n "$ns" install "$ns" "$mdir" > "$ed/mutante-install.log" 2>&1
  wait_pod_state "$ns" "app=reto-04-web" 6 || true
  local ep3; ep3="$(kx -n "$ns" get endpoints "$ns-reto-04-svc" -o jsonpath='{.subsets}' 2>/dev/null)"
  { kx -n "$ns" get endpoints "$ns-reto-04-svc" -o wide; echo "subsets=[$ep3]"; } >> "$ed/mutante-install.log"
  local cumple_mut="NO CUMPLE (mutante SOBREVIVIO)"; [[ -z "$ep3" ]] && cumple_mut="CUMPLE (mutante detectado: Endpoints vuelven a quedar vacios)"
  local estado3="PASA"; [[ -n "$ep3" ]] && estado3="FALLA"
  record "$reto" "mutante" "$reqid (mutante)" "mutate_line.py service.yaml -> reintroduce selector equivocado; kubectl get endpoints" \
    "NO CUMPLE (mutante MUERTO: Endpoints vacios de nuevo)" "$cumple_mut" "$estado3" \
    "evidencias/semana-06/$TS/$reto/{mutante-aplicar.log,mutante-install.log}"
  ns_cleanup "$ns"
  rm -rf "$mdir"
}

# ============================================================
# Reto 05: helm-hook-test-roto (helm test apunta al puerto 9999)
# ============================================================
reto05() {
  local reto="05-helm-hook-test-roto"; local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s06-r05"
  local reqid="REQ-05: 'helm test' debe terminar en Phase: Succeeded contra el Service real del Release"

  ns_create "$ns"
  hx -n "$ns" install "$ns" "$ORIG_BASE/$reto" > "$ed/negativa-install.log" 2>&1
  wait_pod_state "$ns" "app=reto-05-web" 6 || true
  hx -n "$ns" test "$ns" --logs > "$ed/negativa-helmtest.log" 2>&1
  local neg_test_rc=$?
  echo "exit=$neg_test_rc" >> "$ed/negativa-helmtest.log"
  local phase_neg; phase_neg="$(kx -n "$ns" get pod "$ns-test-connection" -o jsonpath='{.status.phase}' 2>/dev/null)"
  echo "pod test phase=$phase_neg" >> "$ed/negativa-helmtest.log"
  local cumple_neg="CUMPLE"; [[ "$neg_test_rc" -ne 0 ]] && cumple_neg="NO CUMPLE (helm test falla, Phase=$phase_neg, puerto 9999 sin backend)"
  local estado="PASA"; [[ "$neg_test_rc" -eq 0 ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "helm install $ns .; helm test $ns --logs" \
    "NO CUMPLE (helm test falla, Phase: Failed)" "$cumple_neg" "$estado" \
    "evidencias/semana-06/$TS/$reto/negativa-helmtest.log"
  ns_cleanup "$ns"

  ns_create "$ns"
  hx -n "$ns" install "$ns" "$FIX_BASE/$reto" > "$ed/positiva-install.log" 2>&1
  wait_pod_state "$ns" "app=reto-05-web" 10
  hx -n "$ns" test "$ns" --logs > "$ed/positiva-helmtest.log" 2>&1
  local pos_test_rc=$?
  echo "exit=$pos_test_rc" >> "$ed/positiva-helmtest.log"
  local phase_pos; phase_pos="$(kx -n "$ns" get pod "$ns-test-connection" -o jsonpath='{.status.phase}' 2>/dev/null)"
  echo "pod test phase=$phase_pos" >> "$ed/positiva-helmtest.log"
  local cumple_pos="NO CUMPLE"; [[ "$pos_test_rc" -eq 0 && "$phase_pos" == "Succeeded" ]] && cumple_pos="CUMPLE (helm test OK, Phase: Succeeded)"
  local estado2="PASA"; [[ "$cumple_pos" != CUMPLE* ]] && estado2="FALLA"
  record "$reto" "positiva" "$reqid" "helm install $ns .; helm test $ns --logs" \
    "CUMPLE (Phase: Succeeded)" "$cumple_pos" "$estado2" \
    "evidencias/semana-06/$TS/$reto/positiva-helmtest.log"
  ns_cleanup "$ns"

  local mdir="$MUT_SCRATCH/s06-$reto-mutante"
  rm -rf "$mdir"; cp -r "$FIX_BASE/$reto" "$mdir"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/templates/tests/test-connection.yaml" \
    'args: ["-qO-", "http://{{ .Release.Name }}-reto-05-svc:{{ .Values.service.port }}"]' \
    "# MUTANTE: se reintroduce el puerto fijo 9999" \
    '      args: ["-qO-", "http://{{ .Release.Name }}-reto-05-svc:9999"]' > "$ed/mutante-aplicar.log" 2>&1
  ns_create "$ns"
  hx -n "$ns" install "$ns" "$mdir" > "$ed/mutante-install.log" 2>&1
  wait_pod_state "$ns" "app=reto-05-web" 6 || true
  hx -n "$ns" test "$ns" --logs > "$ed/mutante-helmtest.log" 2>&1
  local mut_test_rc=$?
  echo "exit=$mut_test_rc" >> "$ed/mutante-helmtest.log"
  local phase_mut; phase_mut="$(kx -n "$ns" get pod "$ns-test-connection" -o jsonpath='{.status.phase}' 2>/dev/null)"
  echo "pod test phase=$phase_mut" >> "$ed/mutante-helmtest.log"
  local cumple_mut="NO CUMPLE (mutante SOBREVIVIO)"; [[ "$mut_test_rc" -ne 0 ]] && cumple_mut="CUMPLE (mutante detectado: helm test vuelve a fallar)"
  local estado3="PASA"; [[ "$mut_test_rc" -eq 0 ]] && estado3="FALLA"
  record "$reto" "mutante" "$reqid (mutante)" "mutate_line.py test-connection.yaml -> reintroduce puerto 9999; helm test" \
    "NO CUMPLE (mutante MUERTO: Phase: Failed de nuevo)" "$cumple_mut" "$estado3" \
    "evidencias/semana-06/$TS/$reto/{mutante-aplicar.log,mutante-install.log,mutante-helmtest.log}"
  ns_cleanup "$ns"
  rm -rf "$mdir"
}

# ============================================================
# Reto 06: helm-cli-upgrade-rollback (values-prod.yaml con tag inexistente)
# ============================================================
reto06() {
  local reto="06-helm-cli-upgrade-rollback"; local ed="$EVID/$reto"; mkdir -p "$ed"
  local ns="kcqa-s06-r06"
  local reqid="REQ-06: flujo CLI install/upgrade/history/rollback; un 'upgrade' con tag inexistente debe fallar (ErrImagePull/ImagePullBackOff) y 'rollback' debe recuperar el Release"

  ns_create "$ns"

  # 1. install v1 (base, tag alpine)
  hx -n "$ns" install "$ns" "$FIX_BASE/$reto" > "$ed/01-install.log" 2>&1
  wait_pod_state "$ns" "app=reto-06-web" 10
  echo "tras install: phase=$LAST_PHASE ready=$LAST_READY" >> "$ed/01-install.log"
  local cumple_install="NO CUMPLE"; [[ "$LAST_READY" == "true" ]] && cumple_install="CUMPLE (v1 Running/Ready)"
  record "$reto" "01-install-v1" "$reqid" "helm install $ns $FIX_BASE/$reto" \
    "CUMPLE (Release instalado, Pod Ready)" "$cumple_install" "$([[ "$cumple_install" == CUMPLE* ]] && echo PASA || echo FALLA)" \
    "evidencias/semana-06/$TS/$reto/01-install.log"

  # 2. negativa: upgrade con el values-prod.yaml ORIGINAL roto (tag version-fantasma-999)
  hx -n "$ns" upgrade "$ns" "$FIX_BASE/$reto" -f "$ORIG_BASE/$reto/values-prod.yaml" > "$ed/02-upgrade-roto.log" 2>&1
  sleep 8
  { kx -n "$ns" get pods -l app=reto-06-web -o wide; } >> "$ed/02-upgrade-roto.log"
  # NOTA: se revisan TODOS los pods (no solo items[0]): con replicaCount pasando de
  # 1 a 2 en el mismo upgrade, el rolling update puede dejar un Pod VIEJO sano
  # conviviendo con los Pods NUEVOS rotos, y items[0] no garantiza traer el roto.
  local bad_reason; bad_reason="$(any_bad_image_reason "$ns" "app=reto-06-web")"
  echo "waiting.reason (cualquier pod/contenedor)=$bad_reason" >> "$ed/02-upgrade-roto.log"
  local cumple_neg="CUMPLE (tag inexistente: $bad_reason)"; [[ -z "$bad_reason" ]] && cumple_neg="NO CUMPLE (no se detecto ErrImagePull/ImagePullBackOff en ningun pod)"
  local estado_neg="PASA"; [[ "$cumple_neg" != CUMPLE* ]] && estado_neg="FALLA"
  record "$reto" "02-negativa-upgrade" "$reqid (negativa)" "helm upgrade $ns . -f $ORIG_BASE/$reto/values-prod.yaml; kubectl get pods" \
    "NO CUMPLE en runtime (ErrImagePull/ImagePullBackOff por tag version-fantasma-999)" "$cumple_neg" "$estado_neg" \
    "evidencias/semana-06/$TS/$reto/02-upgrade-roto.log"

  # 3. historial
  hx -n "$ns" history "$ns" > "$ed/03-history.log" 2>&1
  local rev_count; rev_count="$(grep -c '^[0-9]' "$ed/03-history.log" || true)"
  record "$reto" "03-history" "$reqid (auditoria)" "helm history $ns" \
    ">=2 revisiones" "revisiones=$rev_count" "$([[ $rev_count -ge 2 ]] && echo PASA || echo FALLA)" \
    "evidencias/semana-06/$TS/$reto/03-history.log"

  # 4. rollback a la revision 1 (buena)
  hx -n "$ns" rollback "$ns" 1 > "$ed/04-rollback.log" 2>&1
  wait_pod_state "$ns" "app=reto-06-web" 10
  local img_rb; img_rb="$(kx -n "$ns" get pods -l app=reto-06-web -o jsonpath='{.items[0].spec.containers[0].image}' 2>/dev/null)"
  echo "tras rollback: phase=$LAST_PHASE ready=$LAST_READY imagen=$img_rb" >> "$ed/04-rollback.log"
  local cumple_rb="NO CUMPLE"; [[ "$LAST_READY" == "true" && "$img_rb" == "nginx:alpine" ]] && cumple_rb="CUMPLE (rollback recupero imagen nginx:alpine, Pod Ready)"
  record "$reto" "04-rollback" "$reqid (recuperacion)" "helm rollback $ns 1; kubectl get pods" \
    "CUMPLE (Pod Ready, imagen nginx:alpine)" "$cumple_rb" "$([[ "$cumple_rb" == CUMPLE* ]] && echo PASA || echo FALLA)" \
    "evidencias/semana-06/$TS/$reto/04-rollback.log"

  # 5. positiva: upgrade con el values-prod.yaml CORREGIDO (tag alpine) - cierre del reto
  hx -n "$ns" upgrade "$ns" "$FIX_BASE/$reto" -f "$FIX_BASE/$reto/values-prod.yaml" > "$ed/05-upgrade-corregido.log" 2>&1
  wait_pod_state "$ns" "app=reto-06-web" 10
  local replicas_ready; replicas_ready="$(kx -n "$ns" get deploy "$ns-reto-06" -o jsonpath='{.status.readyReplicas}' 2>/dev/null)"
  echo "tras upgrade corregido: phase=$LAST_PHASE ready=$LAST_READY readyReplicas=$replicas_ready" >> "$ed/05-upgrade-corregido.log"
  local cumple_pos="NO CUMPLE"; [[ "$replicas_ready" == "2" ]] && cumple_pos="CUMPLE (2/2 replicas Ready con values-prod.yaml corregido)"
  record "$reto" "05-positiva-upgrade" "$reqid (positiva)" "helm upgrade $ns . -f $FIX_BASE/$reto/values-prod.yaml; kubectl get deploy" \
    "CUMPLE (readyReplicas=2)" "$cumple_pos" "$([[ "$cumple_pos" == CUMPLE* ]] && echo PASA || echo FALLA)" \
    "evidencias/semana-06/$TS/$reto/05-upgrade-corregido.log"

  # 6. mutante: reintroducir tag roto en copia temporal de values-prod.yaml corregido
  local mfile="$MUT_SCRATCH/s06-$reto-values-prod-mutante.yaml"
  cp "$FIX_BASE/$reto/values-prod.yaml" "$mfile"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mfile" "tag: alpine" \
    "# MUTANTE: se reintroduce el tag inexistente" \
    "  tag: version-fantasma-999" > "$ed/06-mutante-aplicar.log" 2>&1
  hx -n "$ns" upgrade "$ns" "$FIX_BASE/$reto" -f "$mfile" > "$ed/06-mutante-upgrade.log" 2>&1
  sleep 8
  { kx -n "$ns" get pods -l app=reto-06-web -o wide; } >> "$ed/06-mutante-upgrade.log"
  # Igual que en el paso 2: se revisan TODOS los pods, no solo items[0].
  local bad_reason2; bad_reason2="$(any_bad_image_reason "$ns" "app=reto-06-web")"
  echo "waiting.reason (cualquier pod/contenedor)=$bad_reason2" >> "$ed/06-mutante-upgrade.log"
  local cumple_mut="NO CUMPLE (mutante SOBREVIVIO)"; [[ -n "$bad_reason2" ]] && cumple_mut="CUMPLE (mutante detectado: $bad_reason2 de nuevo)"
  record "$reto" "06-mutante" "$reqid (mutante)" "mutate_line.py values-prod.yaml -> reintroduce tag roto; helm upgrade; kubectl get pods" \
    "NO CUMPLE en runtime (mutante MUERTO: ImagePull error de nuevo)" "$cumple_mut" "$([[ "$cumple_mut" == CUMPLE* ]] && echo PASA || echo FALLA)" \
    "evidencias/semana-06/$TS/$reto/{06-mutante-aplicar.log,06-mutante-upgrade.log}"
  # deja el release en buen estado antes de desinstalar
  hx -n "$ns" rollback "$ns" 1 > /dev/null 2>&1 || true
  rm -f "$mfile"

  ns_cleanup "$ns"
}

log "=== Reto 01 ==="; reto01
log "=== Reto 02 ==="; reto02
log "=== Reto 03 ==="; reto03
log "=== Reto 04 ==="; reto04
log "=== Reto 05 ==="; reto05
log "=== Reto 06 ==="; reto06
log "=== Estaticos (00) ==="; run_estaticos
log "=== Validador oficial ==="; run_official_validator

# ============================================================
# Resumen final
# ============================================================
python3 - "$RESULTS_NDJSON" "$EVID/resultados.json" <<'EOF'
import json, sys
src, dst = sys.argv[1], sys.argv[2]
rows = [json.loads(l) for l in open(src, encoding='utf-8') if l.strip()]
json.dump(rows, open(dst, 'w', encoding='utf-8'), ensure_ascii=False, indent=2)
pasa = sum(1 for r in rows if r['estado'] == 'PASA')
falla = sum(1 for r in rows if r['estado'] == 'FALLA')
print(f"Total: {len(rows)}  PASA: {pasa}  FALLA: {falla}")
EOF

log "Evidencia completa en: $EVID"
if [[ "$OVERALL_OK" -eq 1 ]]; then
  log "RESULTADO GLOBAL: TODO PASA"
  exit 0
else
  log "RESULTADO GLOBAL: HAY FALLAS (ver $RESULTS_NDJSON)"
  exit 1
fi
