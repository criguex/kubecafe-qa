#!/usr/bin/env bash
# Corre los escenarios pytest-bdd de una semana (marca semana_0X; exit 5 sin escenarios se trata como OK) y deja la evidencia en evidencias/semana-0X/pytest-bdd-<fecha>/.
# Uso: FORK=~/k8s/Fundamentos-Kubernetes bash tests/run.sh semana-0X [argumentos extra de pytest, p. ej. -m mutante]
set -uo pipefail
cd "$(dirname "$0")/.." || exit 2

SEMANA_ARG="${1:-}"
if [[ -z "$SEMANA_ARG" ]]; then
  echo "uso: tests/run.sh semana-0X [argumentos extra de pytest]" >&2
  exit 2
fi
shift
SEMANA="${SEMANA_ARG#semana-}"

# se combina con "and" en vez de pasarle dos "-m" a pytest si el llamador trae su propio "-m".
MARCA="semana_$SEMANA"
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
KCQA_EVID="evidencias/semana-$SEMANA/pytest-bdd-$(date +%Y%m%d-%H%M%S)"
export KCQA_EVID
VENV="${VENV:-$HOME/.venvs/kcqa-bdd}"

if [[ ! -x "$VENV/bin/python" ]]; then
  python3 -m venv "$VENV" && "$VENV/bin/pip" install -q -r requirements.txt || exit 2
fi
export PATH="$VENV/bin:$PATH"  # yamllint (y cualquier otra herramienta del requirements.txt) queda en el PATH

mkdir -p "$KCQA_EVID"
inicio=$(date +%s)
"$VENV/bin/python" -m pytest -v -p no:cacheprovider --junitxml="$KCQA_EVID/junit.xml" -m "$MARCA" \
  ${EXTRA[@]+"${EXTRA[@]}"} 2>&1 | tee "$KCQA_EVID/pytest.log"
rc=${PIPESTATUS[0]}
if [[ $rc -eq 5 ]]; then
  echo "AVISO: semana-$SEMANA todavia no tiene escenarios pytest-bdd (marca '$MARCA' no seleccionó ningún test); exit 5 tratado como OK." | tee -a "$KCQA_EVID/pytest.log"
  rc=0
fi
mkdir -p "$KCQA_EVID"
echo "duracion_total_s: $(( $(date +%s) - inicio ))" >> "$KCQA_EVID/entorno.txt"
if [[ -n "${GITHUB_RUN_ID:-}" ]]; then echo "corrida_ci: https://github.com/${GITHUB_REPOSITORY}/actions/runs/${GITHUB_RUN_ID}" >> "$KCQA_EVID/entorno.txt"; fi
echo "evidencia: $KCQA_EVID (exit $rc)"
exit "$rc"
