#!/usr/bin/env bash
# Corre los mutantes automáticos de una semana (marca mutacion_semana_0X; exit 5 sin mutantes
# se trata como OK, igual que tests/run.sh) y deja la evidencia en evidencias/mutacion/<semana>/<fecha>/.
# Uso: FORK=~/k8s/Fundamentos-Kubernetes bash tests/run_mutacion.sh semana-0X [argumentos extra de pytest]
set -uo pipefail
cd "$(dirname "$0")/.." || exit 2

SEMANA_ARG="${1:-}"
if [[ -z "$SEMANA_ARG" ]]; then
  echo "uso: tests/run_mutacion.sh semana-0X [argumentos extra de pytest]" >&2
  exit 2
fi
shift
SEMANA="${SEMANA_ARG#semana-}"

MARCA="mutacion_semana_$SEMANA"
EXTRA=()
while [[ $# -gt 0 ]]; do
  if [[ "$1" == "-m" && -n "${2:-}" ]]; then
    MARCA="$MARCA and ( $2 )"
    shift 2
  else
    EXTRA+=("$1")
    shift
  fi
done

export FORK="${FORK:-$HOME/k8s/Fundamentos-Kubernetes}"
export KCQA_SEMANA="$SEMANA"
KCQA_EVID_MUT="evidencias/mutacion/$SEMANA/$(date +%Y%m%d-%H%M%S)"
export KCQA_EVID_MUT
VENV="${VENV:-$HOME/.venvs/kcqa-bdd}"

if [[ ! -x "$VENV/bin/python" ]]; then
  python3 -m venv "$VENV" && "$VENV/bin/pip" install -q -r requirements.txt || exit 2
fi
export PATH="$VENV/bin:$PATH"

mkdir -p "$KCQA_EVID_MUT"
inicio=$(date +%s)
"$VENV/bin/python" -m pytest -v -p no:cacheprovider --junitxml="$KCQA_EVID_MUT/junit.xml" -m "$MARCA" \
  "${EXTRA[@]}" 2>&1 | tee "$KCQA_EVID_MUT/pytest.log"
rc=${PIPESTATUS[0]}
if [[ $rc -eq 5 ]]; then
  echo "AVISO: semana-$SEMANA todavia no tiene mutantes (marca '$MARCA' no seleccionó ninguno); exit 5 tratado como OK." | tee -a "$KCQA_EVID_MUT/pytest.log"
  rc=0
fi
echo "duracion_total_s: $(( $(date +%s) - inicio ))" >> "$KCQA_EVID_MUT/entorno.txt"
if [[ -n "${GITHUB_RUN_ID:-}" ]]; then echo "corrida_ci: $GITHUB_RUN_ID" >> "$KCQA_EVID_MUT/entorno.txt"; fi
echo "evidencia: $KCQA_EVID_MUT (exit $rc)"
exit "$rc"
