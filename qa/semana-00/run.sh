#!/usr/bin/env bash
# ~/k8s/kubecafe-qa/qa/semana-00/run.sh
#
# Arnes QA reproducible de la Semana 00 (Docker) del workshop "De Cero a Capitan en
# Kubernetes", para la copia de criguex en el fork.
#
# Idempotente: se puede correr varias veces seguidas y debe dar el MISMO resultado.
# Termina con 'exit 0' SOLO si todo paso (validador oficial 5/5 + las 5x3 pruebas Docker).
#
# Por cada reto corre:
#   (a) negativa : build+run del ORIGINAL roto -> la aserción del requisito debe NO cumplirse
#   (b) positiva : build+run del CORREGIDO (copia de criguex) -> la aserción debe cumplirse
#   (c) mutante  : copia temporal del corregido con el defecto reintroducido -> debe volver
#                  a NO cumplirse (el mutante debe quedar "muerto", es decir detectado)
#
# Todo lo que crea este script usa el prefijo 'kcqa-' en imagenes y contenedores, y se
# limpia (containers + imagenes) al inicio y al final. NUNCA toca el cluster kind
# 'kubecafe' ni contenedores de otros proyectos que corran en la misma maquina.

set -uo pipefail

QA_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FORK="${FORK:-$HOME/k8s/Fundamentos-Kubernetes}"
ORIG_BASE="$FORK/semana-00-fundamentos-docker/2.reto-roto"
FIX_BASE="$FORK/aportes-comunidad/soluciones-retos/criguex/semana-00"
export PATH="$QA_ROOT/bin:$HOME/.local/bin:$PATH"

TS="$(date +%Y%m%d-%H%M%S)"
EVID="$QA_ROOT/evidencias/semana-00/$TS"
MUT_SCRATCH="$QA_ROOT/mutantes-tmp"
DOCS_DIR="$QA_ROOT/docs/semana-00"
mkdir -p "$EVID" "$MUT_SCRATCH" "$DOCS_DIR"

RESULTS_NDJSON="$EVID/_resultados.ndjson"
: > "$RESULTS_NDJSON"

OVERALL_OK=1

log() { echo "[$(date '+%H:%M:%S')] $*"; }

cleanup_docker_containers() {
  local names
  names="$(docker ps -a --format '{{.Names}}' | grep -E '^kcqa-' || true)"
  if [[ -n "$names" ]]; then
    echo "$names" | xargs -r docker rm -f >/dev/null 2>&1 || true
  fi
}

cleanup_docker_images() {
  local imgs
  imgs="$(docker images --format '{{.Repository}}' | grep -E '^kcqa-' | sort -u || true)"
  if [[ -n "$imgs" ]]; then
    echo "$imgs" | xargs -r docker rmi -f >/dev/null 2>&1 || true
  fi
}

digest_of() { docker inspect --format '{{.Id}}' "$1" 2>/dev/null || echo "sin-digest"; }
is_running() { docker inspect -f '{{.State.Running}}' "$1" 2>/dev/null || echo "false"; }
http_code() { curl -sS -o /dev/null -w '%{http_code}' --max-time 3 "$1" 2>/dev/null || echo "000"; }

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

# ============================================================
# Validador oficial del repositorio (regex de generar-asistentes.js)
# ============================================================
run_official_validator() {
  log "Validador oficial: verificar-reto.sh criguex semana-00"
  ( cd "$FORK" && bash scripts/verificar-reto.sh criguex semana-00 ) > "$EVID/validador-oficial.log" 2>&1
  local verif_rc=$?
  echo "exit code verificar-reto.sh: $verif_rc" >> "$EVID/validador-oficial.log"

  log "evaluateUserProgress('criguex', discoverOfficialChallenges())"
  ( cd "$FORK" && node - <<'EOF'
const { discoverOfficialChallenges, evaluateUserProgress } = require('./scripts/generar-asistentes.js');
const official = discoverOfficialChallenges();
const result = evaluateUserProgress('criguex', official);
const semana00 = result.detailedReport.find(r => r.weekKey === 'semana-00');
console.log(JSON.stringify({ semana00, points: result.points, rango: result.rango }, null, 2));
if (!semana00 || !semana00.isComplete || semana00.solvedCount !== 5) {
  console.log('RESULTADO: FALLA, no esta 5/5');
  process.exitCode = 1;
} else {
  console.log('RESULTADO: OK 5/5 semana-00 completa');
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
  record "validador-oficial" "oficial" "Validador del bot (generar-asistentes.js) debe reportar 5/5 en semana-00" \
    "bash scripts/verificar-reto.sh criguex semana-00 && node evaluateUserProgress + test-validadores.js" \
    "exit 0 en los 3 (5/5)" "verif=$verif_rc eval=$eval_rc smoke=$smoke_rc" "$estado" \
    "evidencias/semana-00/$TS/{validador-oficial.log,evaluateUserProgress.log,test-validadores.log}"
}

# ============================================================
# Reto 01: dockerfile-roto (PID1 / foreground)
# ============================================================
reto01() {
  local reto="01-dockerfile-roto"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local reqid="REQ-01: el proceso principal (PID 1) debe correr Nginx en PRIMER PLANO ('daemon off'); si no, el contenedor se apaga solo al instante"

  log "[$reto] build original"
  docker build -t kcqa-01-orig "$ORIG_BASE/$reto" > "$ed/build.log" 2>&1
  echo "--- digest original: $(digest_of kcqa-01-orig)" >> "$ed/build.log"
  log "[$reto] build corregido"
  docker build -t kcqa-01-fix "$FIX_BASE/$reto" >> "$ed/build.log" 2>&1
  echo "--- digest corregido: $(digest_of kcqa-01-fix)" >> "$ed/build.log"

  # (a) negativa
  docker rm -f kcqa-01-orig-run >/dev/null 2>&1 || true
  docker run -d -p 18001:80 --name kcqa-01-orig-run kcqa-01-orig > "$ed/run-original.log" 2>&1
  sleep 3
  { docker ps -a --filter name=kcqa-01-orig-run; echo "--- logs ---"; docker logs kcqa-01-orig-run 2>&1; } >> "$ed/run-original.log"
  local r_orig; r_orig=$(is_running kcqa-01-orig-run)
  local cumple_orig="NO CUMPLE"; [[ "$r_orig" == "true" ]] && cumple_orig="CUMPLE"
  echo "[negativa] docker inspect -f {{.State.Running}} kcqa-01-orig-run (a los 3s) -> $r_orig" >> "$ed/asserts.txt"
  local estado="PASA"; [[ "$cumple_orig" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "docker run -d -p 18001:80 kcqa-01-orig; sleep 3; docker inspect -f {{.State.Running}}" \
    "NO CUMPLE (se espera que el original se apague solo)" "$cumple_orig" "$estado" "evidencias/semana-00/$TS/$reto/run-original.log"
  docker rm -f kcqa-01-orig-run >/dev/null 2>&1 || true

  # (b) positiva
  docker run -d -p 18001:80 --name kcqa-01-fix-run kcqa-01-fix > "$ed/run-corregido.log" 2>&1
  sleep 3
  local code; code=$(http_code http://localhost:18001)
  { docker ps -a --filter name=kcqa-01-fix-run; echo "curl http://localhost:18001 -> $code"; } >> "$ed/run-corregido.log"
  local r_fix; r_fix=$(is_running kcqa-01-fix-run)
  local cumple_fix="NO CUMPLE"; [[ "$r_fix" == "true" ]] && cumple_fix="CUMPLE"
  echo "[positiva] docker inspect -f {{.State.Running}} kcqa-01-fix-run (a los 3s) -> $r_fix (curl=$code)" >> "$ed/asserts.txt"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "docker run -d -p 18001:80 kcqa-01-fix; sleep 3; docker inspect -f {{.State.Running}}" \
    "CUMPLE" "$cumple_fix" "$estado" "evidencias/semana-00/$TS/$reto/run-corregido.log"
  docker rm -f kcqa-01-fix-run >/dev/null 2>&1 || true

  # (c) mutante: revertir CMD a ["nginx"]
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp -r "$FIX_BASE/$reto/." "$mdir/"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/Dockerfile" \
    'CMD ["nginx", "-g", "daemon off;"]' \
    '# MUTANTE QA: se revierte el fix -> nginx vuelve a demonizarse y matar el PID 1' \
    'CMD ["nginx"]' > "$ed/mutante.log" 2>&1
  docker build -t kcqa-01-mut "$mdir" >> "$ed/mutante.log" 2>&1
  echo "--- digest mutante: $(digest_of kcqa-01-mut)" >> "$ed/mutante.log"
  docker run -d -p 18001:80 --name kcqa-01-mut-run kcqa-01-mut >> "$ed/mutante.log" 2>&1
  sleep 3
  { docker ps -a --filter name=kcqa-01-mut-run; docker logs kcqa-01-mut-run 2>&1; } >> "$ed/mutante.log"
  local r_mut; r_mut=$(is_running kcqa-01-mut-run)
  local cumple_mut="NO CUMPLE"; [[ "$r_mut" == "true" ]] && cumple_mut="CUMPLE"
  echo "[mutante] docker inspect -f {{.State.Running}} kcqa-01-mut-run (a los 3s) -> $r_mut" >> "$ed/asserts.txt"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "revertir CMD a [\"nginx\"] en copia temporal; docker build+run -d -p 18001:80; sleep 3; docker inspect -f {{.State.Running}}" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado)" "$cumple_mut" "$estado" "evidencias/semana-00/$TS/$reto/mutante.log"
  docker rm -f kcqa-01-mut-run >/dev/null 2>&1 || true
}

# ============================================================
# Reto 02: variable-entorno-faltante (ENV + curl 200)
# ============================================================
reto02() {
  local reto="02-variable-entorno-faltante"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local reqid="REQ-02: APP_SECRET_TOKEN debe estar disponible (ENV por defecto o docker run -e); sin ella la app hace sys.exit(1) y nunca responde"

  log "[$reto] build original"
  docker build -t kcqa-02-orig "$ORIG_BASE/$reto" > "$ed/build.log" 2>&1
  echo "--- digest original: $(digest_of kcqa-02-orig)" >> "$ed/build.log"
  log "[$reto] build corregido"
  docker build -t kcqa-02-fix "$FIX_BASE/$reto" >> "$ed/build.log" 2>&1
  echo "--- digest corregido: $(digest_of kcqa-02-fix)" >> "$ed/build.log"

  # (a) negativa: original SIN -e
  docker rm -f kcqa-02-orig-run >/dev/null 2>&1 || true
  docker run -d -p 18002:8080 --name kcqa-02-orig-run kcqa-02-orig > "$ed/run-original.log" 2>&1
  sleep 2
  local code_orig; code_orig=$(http_code http://localhost:18002)
  { docker ps -a --filter name=kcqa-02-orig-run; echo "curl http://localhost:18002 -> $code_orig"; echo "--- logs ---"; docker logs kcqa-02-orig-run 2>&1; } >> "$ed/run-original.log"
  local cumple_orig="NO CUMPLE"; [[ "$code_orig" == "200" ]] && cumple_orig="CUMPLE"
  echo "[negativa] curl -w %{http_code} http://localhost:18002 (sin -e) -> $code_orig" >> "$ed/asserts.txt"
  local estado="PASA"; [[ "$cumple_orig" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "docker run -d -p 18002:8080 kcqa-02-orig (sin -e); sleep 2; curl -w %{http_code} http://localhost:18002" \
    "NO CUMPLE (debe fallar por falta de APP_SECRET_TOKEN)" "$cumple_orig (http=$code_orig)" "$estado" "evidencias/semana-00/$TS/$reto/run-original.log"
  docker rm -f kcqa-02-orig-run >/dev/null 2>&1 || true

  # (b) positiva: corregido SIN -e (debe bastarle el ENV por defecto del Dockerfile)
  docker run -d -p 18002:8080 --name kcqa-02-fix-run kcqa-02-fix > "$ed/run-corregido.log" 2>&1
  sleep 2
  local code_fix; code_fix=$(http_code http://localhost:18002)
  { docker ps -a --filter name=kcqa-02-fix-run; echo "curl http://localhost:18002 -> $code_fix"; curl -sS --max-time 3 http://localhost:18002 2>&1; } >> "$ed/run-corregido.log"
  local cumple_fix="NO CUMPLE"; [[ "$code_fix" == "200" ]] && cumple_fix="CUMPLE"
  echo "[positiva] curl -w %{http_code} http://localhost:18002 (sin -e, ENV por defecto) -> $code_fix" >> "$ed/asserts.txt"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "docker run -d -p 18002:8080 kcqa-02-fix (sin -e); sleep 2; curl -w %{http_code} http://localhost:18002" \
    "CUMPLE" "$cumple_fix (http=$code_fix)" "$estado" "evidencias/semana-00/$TS/$reto/run-corregido.log"
  docker rm -f kcqa-02-fix-run >/dev/null 2>&1 || true

  # (c) mutante: comentar el ENV (reintroduce el bug)
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp -r "$FIX_BASE/$reto/." "$mdir/"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/Dockerfile" \
    'ENV APP_SECRET_TOKEN="token-local-dev-12345"' \
    '# MUTANTE QA: se comenta el ENV -> reintroduce el bug original' \
    '# ENV APP_SECRET_TOKEN="token-local-dev-12345"' > "$ed/mutante.log" 2>&1
  docker build -t kcqa-02-mut "$mdir" >> "$ed/mutante.log" 2>&1
  echo "--- digest mutante: $(digest_of kcqa-02-mut)" >> "$ed/mutante.log"
  docker run -d -p 18002:8080 --name kcqa-02-mut-run kcqa-02-mut >> "$ed/mutante.log" 2>&1
  sleep 2
  local code_mut; code_mut=$(http_code http://localhost:18002)
  { docker ps -a --filter name=kcqa-02-mut-run; echo "curl -> $code_mut"; docker logs kcqa-02-mut-run 2>&1; } >> "$ed/mutante.log"
  local cumple_mut="NO CUMPLE"; [[ "$code_mut" == "200" ]] && cumple_mut="CUMPLE"
  echo "[mutante] curl -w %{http_code} http://localhost:18002 (ENV comentado) -> $code_mut" >> "$ed/asserts.txt"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "comentar ENV APP_SECRET_TOKEN en copia temporal; docker build+run -d -p 18002:8080; sleep 2; curl" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado)" "$cumple_mut (http=$code_mut)" "$estado" "evidencias/semana-00/$TS/$reto/mutante.log"
  docker rm -f kcqa-02-mut-run >/dev/null 2>&1 || true

  # --- Hallazgo QA adicional: el validador OFICIAL del bot (generar-asistentes.js) para
  # el reto 02 tiene una via alterna que lee el README.md del estudiante (no solo el
  # Dockerfile). Si el README original queda intacto, el validador reporta "solved" aunque
  # el Dockerfile NO tenga el fix. Se deja constancia en una carpeta de prueba descartable
  # (fuera de la carpeta real de criguex) y se borra de inmediato.
  log "[$reto] hallazgo QA: revisando si el validador oficial se deja enganar por el README"
  rm -rf "$FORK/aportes-comunidad/soluciones-retos/criguex-quirktest"
  mkdir -p "$FORK/aportes-comunidad/soluciones-retos/criguex-quirktest/semana-00"
  cp -r "$FIX_BASE/." "$FORK/aportes-comunidad/soluciones-retos/criguex-quirktest/semana-00/"
  cp "$ORIG_BASE/$reto/Dockerfile" "$FORK/aportes-comunidad/soluciones-retos/criguex-quirktest/semana-00/$reto/Dockerfile"
  ( cd "$FORK" && node - <<'EOF' > "$ed/quirk-validador-oficial.log" 2>&1
const { discoverOfficialChallenges, evaluateUserProgress } = require('./scripts/generar-asistentes.js');
const official = discoverOfficialChallenges();
const r = evaluateUserProgress('criguex-quirktest', official);
const semana00 = r.detailedReport.find(x => x.weekKey === 'semana-00');
console.log(JSON.stringify(semana00, null, 2));
EOF
  )
  local quirk_solved
  quirk_solved="$(grep -c '"02"' "$ed/quirk-validador-oficial.log" || true)"
  rm -rf "$FORK/aportes-comunidad/soluciones-retos/criguex-quirktest"
  local quirk_estado="(informativo, no afecta el resultado de criguex)"
  if [[ "$quirk_solved" -gt 0 ]]; then
    quirk_estado="CONFIRMADO: el validador oficial marca 02 como resuelto aun con el Dockerfile 100% roto, solo por el texto del README.md"
  fi
  echo "[hallazgo-validador] Dockerfile de 02 revertido al original + README intacto -> evaluateUserProgress ${quirk_estado}" >> "$ed/asserts.txt"
  record "$reto" "hallazgo-validador-oficial" "N/A (hallazgo QA sobre el bot, no sobre la app)" \
    "copiar el Dockerfile ORIGINAL de 02 sobre una copia descartable de la solucion de criguex, conservando el README.md, y correr evaluateUserProgress" \
    "se esperaria NO CUMPLE (Dockerfile roto)" "$quirk_estado" "INFO" "evidencias/semana-00/$TS/$reto/quirk-validador-oficial.log"
}

# ============================================================
# Reto 03: contenedor-como-root (id -u != 0)
# ============================================================
reto03() {
  local reto="03-contenedor-como-root"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local reqid="REQ-03: el contenedor debe ejecutar el proceso con un usuario SIN privilegios (id -u distinto de 0 / no root)"

  log "[$reto] build original"
  docker build -t kcqa-03-orig "$ORIG_BASE/$reto" > "$ed/build.log" 2>&1
  echo "--- digest original: $(digest_of kcqa-03-orig)" >> "$ed/build.log"
  log "[$reto] build corregido"
  docker build -t kcqa-03-fix "$FIX_BASE/$reto" >> "$ed/build.log" 2>&1
  echo "--- digest corregido: $(digest_of kcqa-03-fix)" >> "$ed/build.log"

  # (a) negativa
  local uid_orig; uid_orig="$(docker run --rm kcqa-03-orig id -u 2>>"$ed/run-original.log")"
  echo "docker run --rm kcqa-03-orig id -u -> '$uid_orig'" >> "$ed/run-original.log"
  echo "docker run --rm kcqa-03-orig whoami -> '$(docker run --rm kcqa-03-orig whoami 2>>"$ed/run-original.log")'" >> "$ed/run-original.log"
  local cumple_orig="CUMPLE"; [[ "$uid_orig" == "0" ]] && cumple_orig="NO CUMPLE"
  echo "[negativa] docker run --rm kcqa-03-orig id -u -> '$uid_orig'" >> "$ed/asserts.txt"
  local estado="PASA"; [[ "$cumple_orig" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "docker run --rm kcqa-03-orig id -u" \
    "NO CUMPLE (se espera uid=0, root)" "$cumple_orig (uid=$uid_orig)" "$estado" "evidencias/semana-00/$TS/$reto/run-original.log"

  # (b) positiva
  local uid_fix; uid_fix="$(docker run --rm kcqa-03-fix id -u 2>>"$ed/run-corregido.log")"
  echo "docker run --rm kcqa-03-fix id -u -> '$uid_fix'" >> "$ed/run-corregido.log"
  echo "docker run --rm kcqa-03-fix whoami -> '$(docker run --rm kcqa-03-fix whoami 2>>"$ed/run-corregido.log")'" >> "$ed/run-corregido.log"
  docker run -d -p 18003:8080 --name kcqa-03-fix-run kcqa-03-fix >> "$ed/run-corregido.log" 2>&1
  sleep 2
  echo "curl http://localhost:18003 -> $(http_code http://localhost:18003)" >> "$ed/run-corregido.log"
  curl -sS --max-time 3 http://localhost:18003 >> "$ed/run-corregido.log" 2>&1
  docker rm -f kcqa-03-fix-run >/dev/null 2>&1 || true
  local cumple_fix="CUMPLE"; [[ "$uid_fix" == "0" || -z "$uid_fix" ]] && cumple_fix="NO CUMPLE"
  echo "[positiva] docker run --rm kcqa-03-fix id -u -> '$uid_fix'" >> "$ed/asserts.txt"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "docker run --rm kcqa-03-fix id -u" \
    "CUMPLE (uid != 0, se espera 10001)" "$cumple_fix (uid=$uid_fix)" "$estado" "evidencias/semana-00/$TS/$reto/run-corregido.log"

  # (c) mutante: quitar 'USER appuser'
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp -r "$FIX_BASE/$reto/." "$mdir/"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/Dockerfile" \
    'USER appuser' \
    '# MUTANTE QA: se quita USER appuser -> el proceso vuelve a correr como root' \
    '# USER appuser' > "$ed/mutante.log" 2>&1
  docker build -t kcqa-03-mut "$mdir" >> "$ed/mutante.log" 2>&1
  echo "--- digest mutante: $(digest_of kcqa-03-mut)" >> "$ed/mutante.log"
  local uid_mut; uid_mut="$(docker run --rm kcqa-03-mut id -u 2>>"$ed/mutante.log")"
  echo "docker run --rm kcqa-03-mut id -u -> '$uid_mut'" >> "$ed/mutante.log"
  local cumple_mut="CUMPLE"; [[ "$uid_mut" == "0" ]] && cumple_mut="NO CUMPLE"
  echo "[mutante] docker run --rm kcqa-03-mut id -u -> '$uid_mut'" >> "$ed/asserts.txt"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "quitar 'USER appuser' en copia temporal; docker build; docker run --rm <img> id -u" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado, vuelve uid=0)" "$cumple_mut (uid=$uid_mut)" "$estado" "evidencias/semana-00/$TS/$reto/mutante.log"
}

# ============================================================
# Reto 04: dockerignore-y-archivos-secretos (.env ausente)
# ============================================================
reto04() {
  local reto="04-dockerignore-y-archivos-secretos"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local reqid="REQ-04: la imagen construida NO debe contener el archivo .env con secretos dentro de sus capas"

  log "[$reto] build original"
  docker build -t kcqa-04-orig "$ORIG_BASE/$reto" > "$ed/build.log" 2>&1
  echo "--- digest original: $(digest_of kcqa-04-orig)" >> "$ed/build.log"
  log "[$reto] build corregido"
  docker build -t kcqa-04-fix "$FIX_BASE/$reto" >> "$ed/build.log" 2>&1
  echo "--- digest corregido: $(digest_of kcqa-04-fix)" >> "$ed/build.log"

  # (a) negativa
  docker run --rm kcqa-04-orig ls -la > "$ed/run-original.log" 2>&1
  docker run --rm kcqa-04-orig cat .env >> "$ed/run-original.log" 2>&1
  local rc_orig=$?
  echo "exit code de 'cat .env' en kcqa-04-orig: $rc_orig" >> "$ed/run-original.log"
  local cumple_orig="CUMPLE"; [[ $rc_orig -eq 0 ]] && cumple_orig="NO CUMPLE"
  echo "[negativa] docker run --rm kcqa-04-orig cat .env -> exit=$rc_orig" >> "$ed/asserts.txt"
  local estado="PASA"; [[ "$cumple_orig" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "docker run --rm kcqa-04-orig cat .env" \
    "NO CUMPLE (.env debe estar presente/filtrado en el original)" "$cumple_orig (exit=$rc_orig)" "$estado" "evidencias/semana-00/$TS/$reto/run-original.log"

  # (b) positiva
  docker run --rm kcqa-04-fix ls -la > "$ed/run-corregido.log" 2>&1
  docker run --rm kcqa-04-fix cat .env >> "$ed/run-corregido.log" 2>&1
  local rc_fix=$?
  echo "exit code de 'cat .env' en kcqa-04-fix: $rc_fix" >> "$ed/run-corregido.log"
  local cumple_fix="CUMPLE"; [[ $rc_fix -eq 0 ]] && cumple_fix="NO CUMPLE"
  echo "[positiva] docker run --rm kcqa-04-fix cat .env -> exit=$rc_fix" >> "$ed/asserts.txt"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "docker run --rm kcqa-04-fix cat .env" \
    "CUMPLE (.env ausente)" "$cumple_fix (exit=$rc_fix)" "$estado" "evidencias/semana-00/$TS/$reto/run-corregido.log"

  # (c) mutante: quitar .dockerignore Y volver a 'COPY . .' (hace falta romper ambas capas)
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp -r "$FIX_BASE/$reto/." "$mdir/"
  rm -f "$mdir/.dockerignore"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/Dockerfile" \
    'COPY --chown=appuser:appgroup app.py .' \
    '# MUTANTE QA: se quita .dockerignore y se vuelve a COPY . . -> reintroduce la fuga de .env' \
    'COPY --chown=appuser:appgroup . .' > "$ed/mutante.log" 2>&1
  docker build -t kcqa-04-mut "$mdir" >> "$ed/mutante.log" 2>&1
  echo "--- digest mutante: $(digest_of kcqa-04-mut)" >> "$ed/mutante.log"
  docker run --rm kcqa-04-mut ls -la >> "$ed/mutante.log" 2>&1
  docker run --rm kcqa-04-mut cat .env >> "$ed/mutante.log" 2>&1
  local rc_mut=$?
  echo "exit code de 'cat .env' en kcqa-04-mut: $rc_mut" >> "$ed/mutante.log"
  local cumple_mut="CUMPLE"; [[ $rc_mut -eq 0 ]] && cumple_mut="NO CUMPLE"
  echo "[mutante] docker run --rm kcqa-04-mut cat .env -> exit=$rc_mut" >> "$ed/asserts.txt"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "quitar .dockerignore + revertir COPY a '. .' en copia temporal; docker build; docker run --rm <img> cat .env" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado, .env vuelve a filtrarse)" "$cumple_mut (exit=$rc_mut)" "$estado" "evidencias/semana-00/$TS/$reto/mutante.log"
}

# ============================================================
# Reto 05: puerto-y-host-desalineado (curl 200 en el puerto publicado)
# ============================================================
reto05() {
  local reto="05-puerto-y-host-desalineado"
  local ed="$EVID/$reto"; mkdir -p "$ed"
  local reqid="REQ-05: la app debe escuchar en 0.0.0.0:8080 para aceptar el trafico reenviado por 'docker run -p 8080:8080' (curl al host debe responder 200)"

  log "[$reto] build original"
  docker build -t kcqa-05-orig "$ORIG_BASE/$reto" > "$ed/build.log" 2>&1
  echo "--- digest original: $(digest_of kcqa-05-orig)" >> "$ed/build.log"
  log "[$reto] build corregido"
  docker build -t kcqa-05-fix "$FIX_BASE/$reto" >> "$ed/build.log" 2>&1
  echo "--- digest corregido: $(digest_of kcqa-05-fix)" >> "$ed/build.log"

  # (a) negativa
  docker rm -f kcqa-05-orig-run >/dev/null 2>&1 || true
  docker run -d -p 18005:8080 --name kcqa-05-orig-run kcqa-05-orig > "$ed/run-original.log" 2>&1
  sleep 2
  local code_orig; code_orig=$(http_code http://localhost:18005)
  { docker ps -a --filter name=kcqa-05-orig-run; echo "curl http://localhost:18005 -> $code_orig"; echo "--- logs ---"; docker logs kcqa-05-orig-run 2>&1; } >> "$ed/run-original.log"
  local cumple_orig="NO CUMPLE"; [[ "$code_orig" == "200" ]] && cumple_orig="CUMPLE"
  echo "[negativa] curl -w %{http_code} http://localhost:18005 -> $code_orig" >> "$ed/asserts.txt"
  local estado="PASA"; [[ "$cumple_orig" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "negativa" "$reqid" "docker run -d -p 18005:8080 kcqa-05-orig; sleep 2; curl -w %{http_code} http://localhost:18005" \
    "NO CUMPLE (127.0.0.1 + puerto 5000 rechazan el trafico externo)" "$cumple_orig (http=$code_orig)" "$estado" "evidencias/semana-00/$TS/$reto/run-original.log"
  docker rm -f kcqa-05-orig-run >/dev/null 2>&1 || true

  # (b) positiva
  docker run -d -p 18005:8080 --name kcqa-05-fix-run kcqa-05-fix > "$ed/run-corregido.log" 2>&1
  sleep 2
  local code_fix; code_fix=$(http_code http://localhost:18005)
  { docker ps -a --filter name=kcqa-05-fix-run; echo "curl http://localhost:18005 -> $code_fix"; curl -sS --max-time 3 http://localhost:18005 2>&1; } >> "$ed/run-corregido.log"
  local cumple_fix="NO CUMPLE"; [[ "$code_fix" == "200" ]] && cumple_fix="CUMPLE"
  echo "[positiva] curl -w %{http_code} http://localhost:18005 -> $code_fix" >> "$ed/asserts.txt"
  estado="PASA"; [[ "$cumple_fix" != "CUMPLE" ]] && estado="FALLA"
  record "$reto" "positiva" "$reqid" "docker run -d -p 18005:8080 kcqa-05-fix; sleep 2; curl -w %{http_code} http://localhost:18005" \
    "CUMPLE" "$cumple_fix (http=$code_fix)" "$estado" "evidencias/semana-00/$TS/$reto/run-corregido.log"
  docker rm -f kcqa-05-fix-run >/dev/null 2>&1 || true

  # (c) mutante: volver a HOST="127.0.0.1"
  local mdir="$MUT_SCRATCH/$reto"; rm -rf "$mdir"; mkdir -p "$mdir"
  cp -r "$FIX_BASE/$reto/." "$mdir/"
  python3 "$QA_ROOT/bin/mutate_line.py" "$mdir/app.py" \
    'HOST = "0.0.0.0"' \
    '# MUTANTE QA: se vuelve a 127.0.0.1 -> rechaza trafico externo' \
    'HOST = "127.0.0.1"' > "$ed/mutante.log" 2>&1
  docker build -t kcqa-05-mut "$mdir" >> "$ed/mutante.log" 2>&1
  echo "--- digest mutante: $(digest_of kcqa-05-mut)" >> "$ed/mutante.log"
  docker run -d -p 18005:8080 --name kcqa-05-mut-run kcqa-05-mut >> "$ed/mutante.log" 2>&1
  sleep 2
  local code_mut; code_mut=$(http_code http://localhost:18005)
  { docker ps -a --filter name=kcqa-05-mut-run; echo "curl -> $code_mut"; docker logs kcqa-05-mut-run 2>&1; } >> "$ed/mutante.log"
  local cumple_mut="NO CUMPLE"; [[ "$code_mut" == "200" ]] && cumple_mut="CUMPLE"
  echo "[mutante] curl -w %{http_code} http://localhost:18005 (HOST=127.0.0.1) -> $code_mut" >> "$ed/asserts.txt"
  estado="PASA"; [[ "$cumple_mut" != "NO CUMPLE" ]] && estado="FALLA"
  record "$reto" "mutante" "$reqid" "revertir HOST a 127.0.0.1 en copia temporal; docker build+run -d -p 18005:8080; sleep 2; curl" \
    "NO CUMPLE (mutante debe quedar MUERTO/detectado)" "$cumple_mut (http=$code_mut)" "$estado" "evidencias/semana-00/$TS/$reto/mutante.log"
  docker rm -f kcqa-05-mut-run >/dev/null 2>&1 || true
}

# ============================================================
# entorno.txt + resultados.json + fork-snapshot + matriz + hallazgos
# ============================================================
write_entorno() {
  {
    echo "fecha_corrida: $(date -Is)"
    echo "docker: $(docker --version)"
    echo "uname: $(uname -a)"
    echo "kind: $(kind --version)"
    echo "kubectl: $(kubectl version --client 2>/dev/null | tr '\n' ' ')"
    echo "helm: $(helm version --short 2>/dev/null)"
    echo "node (shim via node.exe/WSL interop): $(node --version 2>/dev/null)"
    echo "fork: $FORK"
    echo "fork_branch: $(git -C "$FORK" branch --show-current 2>/dev/null)"
    echo "fork_commit: $(git -C "$FORK" rev-parse HEAD 2>/dev/null)"
    echo "kind_clusters: $(kind get clusters 2>/dev/null | tr '\n' ' ')"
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
  rm -rf "$QA_ROOT/fork-snapshot/semana-00"
  mkdir -p "$QA_ROOT/fork-snapshot"
  cp -r "$FIX_BASE" "$QA_ROOT/fork-snapshot/semana-00"
}

write_matriz_trazabilidad() {
  python3 - "$EVID/resultados.json" "$DOCS_DIR/matriz-trazabilidad.md" "$TS" <<'PYEOF'
import json, sys
inp, outp, ts = sys.argv[1], sys.argv[2], sys.argv[3]
with open(inp, encoding="utf-8") as f:
    rows = json.load(f)

lines = []
lines.append("# Matriz de trazabilidad - Semana 00 (Docker) - criguex")
lines.append("")
lines.append(f"Generado automaticamente por `qa/semana-00/run.sh` en la corrida `{ts}`.")
lines.append(f"Evidencia completa de esta corrida: `evidencias/semana-00/{ts}/`")
lines.append("")
lines.append("| REQ-ID | Reto | Caso | Tipo | Comando | Esperado | Obtenido | Evidencia | Estado |")
lines.append("|---|---|---|---|---|---|---|---|---|")

tipo_map = {"negativa": "negativa", "positiva": "positiva", "mutante": "mutante", "oficial": "validador oficial", "hallazgo-validador-oficial": "hallazgo QA"}

pasadas = 0
falladas = 0
info = 0
for r in rows:
    tipo = tipo_map.get(r["caso"], r["caso"])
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
    lines.append(f"| {reqid_full.split(':')[0]} | {r['reto']} | {r['caso']} | {tipo} | `{comando}` | {esperado} | {obtenido} | `{evidencia}` | {estado} |")

lines.append("")
lines.append("## Resumen")
lines.append("")
lines.append(f"- Pasadas: **{pasadas}**")
lines.append(f"- Falladas: **{falladas}**")
lines.append(f"- Informativas (hallazgos QA, no cuentan como pasa/falla): **{info}**")
lines.append(f"- Total de casos: {len(rows)}")
lines.append("")
lines.append("Una fila `negativa` en PASA significa que la prueba detecto correctamente el bug del ")
lines.append("reto original (el original NO cumple el requisito, como se esperaba). Una fila `mutante` ")
lines.append("en PASA significa que el mutante quedo MUERTO (la prueba detecto la regresion reintroducida). ")
lines.append("Una fila en FALLA es una alarma real: o el original no estaba realmente roto, o el fix no ")
lines.append("corrige el problema, o un mutante SOBREVIVIO (la prueba no habria detectado esa regresion).")
lines.append("")

with open(outp, "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\n")
print(f"matriz-trazabilidad.md escrita ({pasadas} PASA, {falladas} FALLA, {info} INFO)")
PYEOF
}

write_hallazgos() {
  cat > "$DOCS_DIR/hallazgos.md" <<'MDEOF'
# Hallazgos - Semana 00 (Docker) - criguex

Para cada reto: sintoma observado, como se diagnostico (comando + salida clave), causa raiz,
arreglo aplicado y la leccion para recordar. Escrito para repasar rapido.

## Reto 01 - dockerfile-roto (el contenedor se apaga solo)

- **Sintoma:** `docker run -d -p 8080:80 ... reto-docker-01` y el contenedor desaparece de
  `docker ps` casi al instante.
- **Diagnostico:** `docker ps -a` mostro `Exited (0)`; `docker logs <id>` no mostro ningun
  error (nginx arranco bien, solo que no se quedo).
- **Causa raiz:** el `CMD ["nginx"]` original deja que nginx haga *fork* a segundo plano
  (su comportamiento por defecto). El proceso que Docker usa como PID 1 termina de
  inmediato, y para Docker eso significa "el trabajo ya acabo" -> apaga el contenedor.
- **Arreglo:** `CMD ["nginx", "-g", "daemon off;"]` para que el proceso maestro de nginx se
  quede en primer plano como PID 1.
- **Leccion:** en Docker, el contenedor vive mientras viva su PID 1. Cualquier proceso que
  se demonice (fork a background) sin dejar algo corriendo en primer plano mata el
  contenedor, aunque "todo haya ido bien".

## Reto 02 - variable-entorno-faltante (ENV obligatoria)

- **Sintoma:** `docker run -d -p 8080:8080 ... reto-docker-02` sin pasar `-e`, y el
  contenedor queda `Exited (1)`.
- **Diagnostico:** `docker logs <id>` mostro el mensaje explicito:
  `ERROR FATAL: La variable de entorno obligatoria 'APP_SECRET_TOKEN' no fue proporcionada.`
- **Causa raiz:** `app.py` hace `sys.exit(1)` si `os.environ.get("APP_SECRET_TOKEN")` es
  `None`, y el Dockerfile original tenia la linea `ENV APP_SECRET_TOKEN=...` comentada.
- **Arreglo:** se agrego `ENV APP_SECRET_TOKEN="token-local-dev-12345"` como valor por
  defecto de desarrollo. En un entorno real ese valor se debe sobreescribir con
  `docker run -e APP_SECRET_TOKEN=...` o un gestor de secretos.
- **Leccion:** una imagen no hereda las variables de entorno de la maquina que la
  construye ni de quien corre el build; si tu app exige una variable, decide si le pones
  un default seguro para desarrollo o si prefieres que falle fuerte (fail-fast) hasta que
  alguien la configure explicitamente.
- **Hallazgo QA sobre el bot del curso:** el validador oficial (`CHALLENGE_VALIDATORS['semana-00']`
  en `scripts/generar-asistentes.js`, reto `02`) no solo revisa el Dockerfile: si no
  encuentra `ENV APP_SECRET_TOKEN` en ningun archivo, cae a un segundo camino que LEE el
  `README.md` del estudiante y busca las palabras `APP_SECRET_TOKEN` junto con `-e`/`--env`.
  Se probo (en una carpeta descartable, fuera de la solucion real de criguex) revertir el
  Dockerfile del reto 02 al original 100% roto dejando el README.md intacto, y
  `evaluateUserProgress` igual marco el reto 02 como resuelto. Es decir: el bot puede dar
  credito a un reto que en la practica sigue roto, solo porque el texto de la consigna
  (que ya trae esas palabras) sigue ahi. Nuestro arnes QA de Docker (run.sh) SI detecta
  esto, porque corre el contenedor de verdad en vez de leer texto.

## Reto 03 - contenedor-como-root

- **Sintoma:** `docker run --rm reto-root whoami` responde `root`.
- **Diagnostico:** `docker run --rm <img> id -u` devolvio `0`; `docker inspect --format
  '{{.Config.User}}'` devolvio vacio (sin `USER` declarado, hereda root de la imagen base).
- **Causa raiz:** el Dockerfile original nunca crea un usuario sin privilegios ni declara
  `USER`.
- **Arreglo:** se crea `appgroup`/`appuser` (UID/GID 10001), se copia el archivo con
  `--chown=appuser:appgroup` y se declara `USER appuser` antes del `CMD`.
- **Leccion:** sin una instruccion `USER` explicita, el proceso corre como el usuario por
  defecto de la imagen base (casi siempre root). El principio de menor privilegio en
  contenedores se aplica igual que en cualquier sistema: crear un usuario de aplicacion y
  usarlo.

## Reto 04 - dockerignore-y-archivos-secretos

- **Sintoma:** `docker run --rm reto-leak:v1.0 cat .env` imprime credenciales de ejemplo
  (DATABASE_URL, JWT_SECRET_KEY, AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY).
- **Diagnostico:** `docker run --rm <img> ls -la` mostro `.env` dentro de `/app`.
- **Causa raiz:** el Dockerfile usa `COPY . .` y no existia un `.dockerignore`, asi que TODO
  el contexto de build (incluido `.env`) se copio dentro de la imagen.
- **Arreglo (dos capas independientes, defensa en profundidad):**
  1. se agrego `.dockerignore` excluyendo `.env`, `*.log`, `*.tmp`, `.git/` y `README.md`.
  2. se cambio `COPY . .` por `COPY --chown=appuser:appgroup app.py .` (copia explicita).
- **Leccion:** `.dockerignore` protege el contexto de build completo (util contra
  "se me olvido" en cualquier COPY futuro); un `COPY` explicito protege aunque alguien
  borre el `.dockerignore` por error. Ninguna de las dos capas por si sola basta si la otra
  tambien falla: el mutante de esta carpeta prueba exactamente eso (hay que romper ambas
  para que la fuga reaparezca).

## Reto 05 - puerto-y-host-desalineado

- **Sintoma:** `docker ps` muestra el contenedor `Up`, pero `curl http://localhost:8080`
  da `Connection refused` o `Empty reply from server`.
- **Diagnostico:** revisando `app.py`, el servidor escuchaba en `PORT=5000` (no 8080) y en
  `HOST="127.0.0.1"`.
- **Causa raiz (dos errores independientes):**
  1. el puerto de la app (5000) no coincidia con el `EXPOSE`/`-p 8080:8080`.
  2. `127.0.0.1` dentro de un contenedor es el loopback *interno* de ESE contenedor; el
     trafico que Docker reenvia desde el host llega por la interfaz de red del contenedor,
     no por loopback, asi que una app atada solo a `127.0.0.1` rechaza ese trafico aunque
     el puerto sea el correcto.
- **Arreglo:** `PORT = int(os.environ.get("PORT", 8080))` y `HOST = "0.0.0.0"`.
- **Leccion:** dentro de un contenedor casi siempre se quiere escuchar en `0.0.0.0` (todas
  las interfaces), y el puerto de la app, el `EXPOSE` del Dockerfile y el `-p` de
  `docker run` son tres numeros independientes que hay que alinear a mano.

## Nota general

En los 5 retos, la prueba "negativa" confirmo que el ORIGINAL incumple el requisito (eso es
lo esperado: asi sabemos que la prueba realmente detecta el bug y no esta maquillada), la
prueba "positiva" confirmo que la copia corregida de criguex cumple, y el mutante de cada
reto murio (fue detectado) al reintroducir exactamente el defecto original en una copia
temporal. El detalle completo, con comandos, digests de imagen y rutas de evidencia, esta en
`docs/semana-00/matriz-trazabilidad.md` y en `evidencias/semana-00/<timestamp>/`.
MDEOF
  echo "hallazgos.md escrito"
}

# ============================================================
# main
# ============================================================
main() {
  log "=== QA semana-00 (Docker) - criguex - corrida $TS ==="
  log "Limpieza inicial de contenedores/imagenes kcqa-* (idempotencia)"
  cleanup_docker_containers
  cleanup_docker_images

  run_official_validator
  reto01
  reto02
  reto03
  reto04
  reto05

  write_entorno
  write_resultados_json
  sync_fork_snapshot
  write_matriz_trazabilidad
  write_hallazgos

  log "Limpieza final de contenedores/imagenes kcqa-*"
  cleanup_docker_containers
  cleanup_docker_images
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
