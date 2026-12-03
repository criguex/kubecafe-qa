#!/usr/bin/env bash
# Corre los 15 escenarios pytest-bdd de la semana 00 y deja la evidencia en evidencias/semana-00/pytest-bdd-<fecha>/.
# Uso: FORK=~/k8s/Fundamentos-Kubernetes bash tests/run_semana_00.sh [argumentos extra de pytest, p. ej. -m mutante]
set -uo pipefail
cd "$(dirname "$0")/.."

export FORK="${FORK:-$HOME/k8s/Fundamentos-Kubernetes}"
export KCQA_EVID="evidencias/semana-00/pytest-bdd-$(date +%Y%m%d-%H%M%S)"
VENV="${VENV:-$HOME/.venvs/kcqa-bdd}"

if [[ ! -x "$VENV/bin/python" ]]; then
  python3 -m venv "$VENV" && "$VENV/bin/pip" install -q -r requirements.txt || exit 2
fi

mkdir -p "$KCQA_EVID"
inicio=$(date +%s)
"$VENV/bin/python" -m pytest -v -p no:cacheprovider --junitxml="$KCQA_EVID/junit.xml" "$@" 2>&1 | tee "$KCQA_EVID/pytest.log"
rc=${PIPESTATUS[0]}
echo "duracion_total_s: $(( $(date +%s) - inicio ))" >> "$KCQA_EVID/entorno.txt"
echo "evidencia: $KCQA_EVID (exit $rc)"
exit "$rc"
