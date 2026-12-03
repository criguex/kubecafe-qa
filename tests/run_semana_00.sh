#!/usr/bin/env bash
# Envoltorio delgado de tests/run.sh para la semana 00 (se conserva por compatibilidad).
# Uso: FORK=~/k8s/Fundamentos-Kubernetes bash tests/run_semana_00.sh [argumentos extra de pytest, p. ej. -m mutante]
set -uo pipefail
cd "$(dirname "$0")" || exit 2
exec bash run.sh semana-00 "$@"
