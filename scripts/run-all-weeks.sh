#!/bin/bash
set -e

# KubeCafé QA — Correr tests de todas las semanas
# Uso: bash scripts/run-all-weeks.sh
# O con un prefijo de salida: bash scripts/run-all-weeks.sh /path/to/output

WEEKS=(00 01 02 03 04 05 06)
RESULTS_DIR="${1:-.}"
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
RUN_DIR="$RESULTS_DIR/run-$TIMESTAMP"

mkdir -p "$RUN_DIR"

echo "=================================="
echo "KubeCafé QA — Test Run (all weeks)"
echo "=================================="
echo "Timestamp: $TIMESTAMP"
echo "Results: $RUN_DIR"
echo ""

PASSED=0
FAILED=0
SKIPPED=0

for WEEK in "${WEEKS[@]}"; do
  FEATURE_FILE="tests/features/semana_${WEEK}*.feature"

  echo -n "Semana $WEEK ... "

  if ! compgen -G "$FEATURE_FILE" > /dev/null; then
    echo "SKIP (no features)"
    ((SKIPPED++))
    continue
  fi

  if python -m pytest tests/features/semana_${WEEK}*.feature -v --tb=short > "$RUN_DIR/semana-$WEEK.log" 2>&1; then
    echo "PASS"
    ((PASSED++))
  else
    echo "FAIL"
    ((FAILED++))
    cat "$RUN_DIR/semana-$WEEK.log" | tail -20
  fi
done

echo ""
echo "=================================="
echo "Summary: $PASSED PASS, $FAILED FAIL, $SKIPPED SKIP"
echo "Logs: $RUN_DIR"
echo "=================================="

exit $FAILED
