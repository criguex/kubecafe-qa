#!/usr/bin/env bash
################################################################################
# run-with-validator.sh
#
# Integración: Validador Oficial del Curso + Pytest-BDD Suite
#
# PROPÓSITO:
#   Levanta un cluster Kind limpio, corre el validador oficial para cada semana
#   en paralelo con la suite pytest-bdd, compara resultados y genera una matriz
#   de trazabilidad que conecta:
#     Reto → Validador Oficial → Pytest-BDD → Oráculo → Resultado
#
# ENTREGA:
#   - evidencias/<YYYYMMDD-HHMMSS>/validacion.json
#   - evidencias/<YYYYMMDD-HHMMSS>/matriz-trazabilidad.txt
#   - evidencias/<YYYYMMDD-HHMMSS>/logs/
#
# REQUISITOS:
#   - kind, kubectl, docker instalados
#   - fork oficial en ~/k8s/Fundamentos-Kubernetes (o $FORK)
#   - pytest, pytest-bdd, pyyaml instalados
#
# USO:
#   bash scripts/run-with-validator.sh [--semana NN] [--fork /path]
#
# EJEMPLOS:
#   bash scripts/run-with-validator.sh               # todas las semanas
#   bash scripts/run-with-validator.sh --semana 00   # solo semana 00
#   bash scripts/run-with-validator.sh --fork ~/my-fork
#
################################################################################

set -uo pipefail

# ============================================================
# Configuración
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
QA_ROOT="$PROJECT_ROOT"

FORK="${FORK:-$HOME/k8s/Fundamentos-Kubernetes}"
CLUSTER_NAME="kubecafe-validator"
KIND_CONFIG="${KIND_CONFIG:-}"
KUBECONFIG="$HOME/.kube/kind-${CLUSTER_NAME}.yaml"

# Timestamp para evidencias
TS="$(date +%Y%m%d-%H%M%S)"
EVID_ROOT="$PROJECT_ROOT/evidencias/$TS"
EVID_LOGS="$EVID_ROOT/logs"

# Variables de control
SEMANA_FILTER=""  # Si se especifica, solo corre esa semana
PULL_IMAGES=1     # Descargar imágenes base
PARALLEL_JOBS=2   # Jobs paralelos (validador + pytest)

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'  # No Color

# ============================================================
# Funciones auxiliares
# ============================================================

log_info() {
    echo -e "${BLUE}[INFO]${NC} $*" >&2
}

log_ok() {
    echo -e "${GREEN}[✓]${NC} $*" >&2
}

log_warn() {
    echo -e "${YELLOW}[⚠]${NC} $*" >&2
}

log_error() {
    echo -e "${RED}[✗]${NC} $*" >&2
}

die() {
    log_error "$*"
    exit 1
}

# Crear directorio de evidencias
init_evidence_dir() {
    mkdir -p "$EVID_LOGS"
    log_ok "Evidencias en: $EVID_ROOT"
}

# Parsear argumentos CLI
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --semana)
                SEMANA_FILTER="$2"
                shift 2
                ;;
            --fork)
                FORK="$2"
                shift 2
                ;;
            --help)
                show_help
                exit 0
                ;;
            *)
                die "Argumento desconocido: $1"
                ;;
        esac
    done
}

show_help() {
    cat << 'EOF'
run-with-validator.sh - Integración validador oficial + pytest-bdd

USO:
  bash scripts/run-with-validator.sh [opciones]

OPCIONES:
  --semana NN           Solo correr la semana especificada (00-06)
  --fork /path          Ruta del fork oficial (default: ~/k8s/Fundamentos-Kubernetes)
  --help                Mostrar esta ayuda

ENTREGA:
  - evidencias/<YYYYMMDD-HHMMSS>/validacion.json
  - evidencias/<YYYYMMDD-HHMMSS>/matriz-trazabilidad.txt
  - evidencias/<YYYYMMDD-HHMMSS>/logs/

EJEMPLOS:
  bash scripts/run-with-validator.sh                    # todas las semanas
  bash scripts/run-with-validator.sh --semana 00        # solo semana 00
  bash scripts/run-with-validator.sh --fork ~/my-fork   # fork custom
EOF
}

# Verificar dependencias
check_dependencies() {
    local missing=0
    for cmd in kind kubectl docker pytest python; do
        if ! command -v "$cmd" &> /dev/null; then
            log_error "No encontrado: $cmd"
            missing=$((missing + 1))
        fi
    done
    if [ $missing -gt 0 ]; then
        die "Faltan $missing dependencias. Instálalas antes de continuar."
    fi
    log_ok "Todas las dependencias están presentes"
}

# Verificar que el fork existe
check_fork() {
    if [ ! -d "$FORK" ]; then
        die "Fork no encontrado: $FORK"
    fi
    log_ok "Fork OK: $FORK"
}

# Crear o reutilizar cluster Kind
init_kind_cluster() {
    log_info "Inicializando cluster Kind: $CLUSTER_NAME"

    # Verificar si ya existe
    if kind get clusters 2>/dev/null | grep -q "^${CLUSTER_NAME}$"; then
        log_warn "Cluster ya existe, reutilizando..."
        return 0
    fi

    # Crear cluster nuevo
    local kind_config_arg=""
    if [ -n "$KIND_CONFIG" ] && [ -f "$KIND_CONFIG" ]; then
        kind_config_arg="--config=$KIND_CONFIG"
    fi

    if ! kind create cluster --name "$CLUSTER_NAME" $kind_config_arg 2>&1 | tee "$EVID_LOGS/kind-create.log"; then
        die "Fallo al crear cluster Kind"
    fi

    log_ok "Cluster Kind creado/reutilizado"
}

# Esperar a que el cluster esté ready
wait_cluster_ready() {
    log_info "Esperando a que el cluster esté listo..."
    local max_retries=30
    local i=0

    export KUBECONFIG="$KUBECONFIG"

    while [ $i -lt $max_retries ]; do
        if kubectl cluster-info &>/dev/null; then
            log_ok "Cluster está listo"
            return 0
        fi
        i=$((i + 1))
        sleep 2
    done

    die "Cluster no está listo después de $((max_retries * 2)) segundos"
}

# Limpiar docker (contenedores e imágenes kcqa-*)
cleanup_docker() {
    log_info "Limpiando Docker (contenedores e imágenes kcqa-*)..."

    # Contenedores
    docker ps -a --filter "name=kcqa-" --format "{{.Names}}" | while read -r container; do
        docker rm -f "$container" 2>/dev/null || true
    done

    # Imágenes
    docker images -q "kcqa-*" | while read -r image; do
        docker rmi -f "$image" 2>/dev/null || true
    done

    log_ok "Docker limpio"
}

# Descargar imágenes base requeridas
pull_base_images() {
    if [ $PULL_IMAGES -eq 0 ]; then
        log_warn "Skip: descarga de imágenes base deshabilitada"
        return 0
    fi

    log_info "Descargando imágenes base..."
    local images=(
        "nginx:alpine"
        "python:3.12-alpine"
        "ubuntu:22.04"
        "busybox:latest"
    )

    for image in "${images[@]}"; do
        log_info "  → $image"
        if ! docker pull "$image" 2>&1 | tee -a "$EVID_LOGS/pull-images.log"; then
            log_warn "Fallo descargando $image (continuando...)"
        fi
    done

    log_ok "Imágenes base descargadas"
}

# ============================================================
# CÁLCULO: Comparación entre validador oficial y pytest-bdd
# ============================================================

# Generar matriz de trazabilidad: Reto → Validador → Pytest → Resultado
generate_traceability_matrix() {
    local validator_results="$1"
    local pytest_results="$2"
    local output_file="$3"

    log_info "Generando matriz de trazabilidad..."

    cat > "$output_file" << 'MATRIX_HEADER'
╔════════════════════════════════════════════════════════════════════════════════╗
║                     MATRIZ DE TRAZABILIDAD (Validación)                        ║
║                                                                                ║
║  Reto → Validador Oficial → Pytest-BDD → Oráculo → Resultado                  ║
║                                                                                ║
║  ✓ = coincide (oficial ✓ && pytest ✓)                                         ║
║  ✗ = discrepancia (oficial ≠ pytest)                                          ║
║  ⚠ = pendiente de análisis                                                    ║
╚════════════════════════════════════════════════════════════════════════════════╝

MATRIX_HEADER

    # Semanas 00-06
    for semana in {0..6}; do
        printf -v semana_fmt "%02d" "$semana"

        # Buscar resultados en JSON
        local validator_status=$(jq -r ".semanas[\"$semana_fmt\"].validador.exitcode // \"?\?" "$validator_results" 2>/dev/null || echo "?")
        local pytest_status=$(jq -r ".semanas[\"$semana_fmt\"].pytest.exitcode // \"?\?" "$pytest_results" 2>/dev/null || echo "?")

        # Comparación simple
        local match="✗"
        if [ "$validator_status" = "$pytest_status" ] && [ "$validator_status" != "?" ]; then
            match="✓"
        fi

        {
            printf "SEMANA-%s\n" "$semana_fmt"
            printf "  Validador oficial:  exitcode=%s\n" "$validator_status"
            printf "  Pytest-BDD:         exitcode=%s\n" "$pytest_status"
            printf "  Coincidencia:       %s\n\n" "$match"
        } >> "$output_file"
    done
}

# ============================================================
# EJECUCIÓN: Validador Oficial
# ============================================================

run_official_validator() {
    local semana="$1"
    local semana_fmt=$(printf "%02d" "$semana")
    local validator_script="$QA_ROOT/qa/semana-${semana_fmt}/run.sh"
    local log_file="$EVID_LOGS/validador-semana-${semana_fmt}.log"

    if [ ! -f "$validator_script" ]; then
        log_warn "Script del validador no encontrado: $validator_script"
        return 1
    fi

    log_info "Ejecutando validador oficial para semana $semana_fmt..."

    export KUBECONFIG="$KUBECONFIG"
    export FORK="$FORK"

    # Ejecutar con timeout y capturar exit code
    if bash "$validator_script" > "$log_file" 2>&1; then
        log_ok "Validador semana $semana_fmt: EXITCODE 0"
        echo "0" > "$EVID_LOGS/validator-exitcode-${semana_fmt}"
        return 0
    else
        local exitcode=$?
        log_warn "Validador semana $semana_fmt: EXITCODE $exitcode"
        echo "$exitcode" > "$EVID_LOGS/validator-exitcode-${semana_fmt}"
        return $exitcode
    fi
}

# ============================================================
# EJECUCIÓN: Pytest-BDD Suite
# ============================================================

run_pytest_suite() {
    local semana="$1"
    local semana_fmt=$(printf "%02d" "$semana")
    local log_file="$EVID_LOGS/pytest-semana-${semana_fmt}.log"

    log_info "Ejecutando pytest-bdd para semana $semana_fmt..."

    export KUBECONFIG="$KUBECONFIG"
    export FORK="$FORK"
    export PYTHONPATH="$PROJECT_ROOT:$PYTHONPATH"

    # Buscar archivos feature de esta semana
    local feature_pattern="tests/features/semana_${semana_fmt}*.feature"

    # Ejecutar pytest con timeout y capturar exit code
    if python -m pytest \
        "$feature_pattern" \
        -v --tb=short \
        --junit-xml="$EVID_LOGS/junit-semana-${semana_fmt}.xml" \
        > "$log_file" 2>&1; then

        log_ok "Pytest semana $semana_fmt: EXITCODE 0"
        echo "0" > "$EVID_LOGS/pytest-exitcode-${semana_fmt}"
        return 0
    else
        local exitcode=$?
        log_warn "Pytest semana $semana_fmt: EXITCODE $exitcode"
        echo "$exitcode" > "$EVID_LOGS/pytest-exitcode-${semana_fmt}"
        return $exitcode
    fi
}

# ============================================================
# ORQUESTACIÓN: Correr ambos en paralelo
# ============================================================

run_semana_parallel() {
    local semana="$1"
    local semana_fmt=$(printf "%02d" "$semana")

    log_info "═══ SEMANA $semana_fmt ═══"

    # Lanzar validador y pytest en background
    run_official_validator "$semana" &
    local pid_validator=$!

    run_pytest_suite "$semana" &
    local pid_pytest=$!

    # Esperar a ambos
    wait $pid_validator
    local validator_rc=$?

    wait $pid_pytest
    local pytest_rc=$?

    # Registrar resultados
    echo "{\"validator_rc\":$validator_rc,\"pytest_rc\":$pytest_rc}" > "$EVID_LOGS/semana-${semana_fmt}-results.json"

    log_info "Semana $semana_fmt completada (validador=$validator_rc, pytest=$pytest_rc)"
}

# ============================================================
# REPORTE FINAL
# ============================================================

generate_final_report() {
    local report_file="$EVID_ROOT/validacion.json"
    local matrix_file="$EVID_ROOT/matriz-trazabilidad.txt"

    log_info "Generando reporte final..."

    # Iniciar JSON
    {
        echo "{"
        echo "  \"timestamp\": \"$(date -Iseconds)\","
        echo "  \"cluster_name\": \"$CLUSTER_NAME\","
        echo "  \"fork\": \"$FORK\","
        echo "  \"kubeconfig\": \"$KUBECONFIG\","
        echo "  \"evidence_root\": \"$EVID_ROOT\","
        echo "  \"semanas\": {"

        local first=1
        for semana in {0..6}; do
            if [ -n "$SEMANA_FILTER" ] && [ "$semana" != "${SEMANA_FILTER#0}" ]; then
                continue
            fi

            local semana_fmt=$(printf "%02d" "$semana")
            local validator_rc_file="$EVID_LOGS/validator-exitcode-${semana_fmt}"
            local pytest_rc_file="$EVID_LOGS/pytest-exitcode-${semana_fmt}"

            local validator_rc="null"
            local pytest_rc="null"

            if [ -f "$validator_rc_file" ]; then
                validator_rc=$(cat "$validator_rc_file")
            fi
            if [ -f "$pytest_rc_file" ]; then
                pytest_rc=$(cat "$pytest_rc_file")
            fi

            if [ $first -eq 0 ]; then
                echo ","
            fi

            {
                echo "    \"$semana_fmt\": {"
                echo "      \"validador\": {\"exitcode\": $validator_rc},"
                echo "      \"pytest\": {\"exitcode\": $pytest_rc},"
                echo "      \"match\": $([ "$validator_rc" = "$pytest_rc" ] && echo "true" || echo "false")"
                echo "    }"
            }

            first=0
        done

        echo "  },"
        echo "  \"logs_dir\": \"$EVID_LOGS\""
        echo "}"
    } > "$report_file"

    log_ok "Reporte JSON: $report_file"

    # Generar matriz de trazabilidad
    generate_traceability_matrix "$report_file" "$report_file" "$matrix_file"
    log_ok "Matriz de trazabilidad: $matrix_file"

    # Mostrar resumen en stdout
    echo ""
    echo "╔════════════════════════════════════════════════════════╗"
    echo "║                    RESUMEN FINAL                       ║"
    echo "╚════════════════════════════════════════════════════════╝"
    echo ""
    cat "$matrix_file"
    echo ""
    echo "Evidencias guardadas en: $EVID_ROOT"
}

# ============================================================
# MAIN
# ============================================================

main() {
    log_info "════════════════════════════════════════════════════════════"
    log_info "Integración: Validador Oficial + Pytest-BDD"
    log_info "════════════════════════════════════════════════════════════"

    parse_args "$@"

    check_dependencies
    check_fork
    init_evidence_dir

    cleanup_docker
    init_kind_cluster
    wait_cluster_ready
    pull_base_images

    log_info ""
    log_info "════════════════════════════════════════════════════════════"
    log_info "EJECUCIÓN DE PRUEBAS"
    log_info "════════════════════════════════════════════════════════════"
    log_info ""

    # Determinar qué semanas correr
    local semanas=(0 1 2 3 4 5 6)
    if [ -n "$SEMANA_FILTER" ]; then
        semanas=("${SEMANA_FILTER#0}")
    fi

    # Ejecutar para cada semana
    for semana in "${semanas[@]}"; do
        run_semana_parallel "$semana"
    done

    log_info ""
    log_info "════════════════════════════════════════════════════════════"
    log_info "GENERACIÓN DE REPORTES"
    log_info "════════════════════════════════════════════════════════════"
    log_info ""

    generate_final_report

    log_info ""
    log_ok "COMPLETADO: Integración validador + pytest-bdd"
    log_info "Evidencias en: $EVID_ROOT"
}

# Ejecutar main
main "$@"
