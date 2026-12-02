#!/bin/bash

# KubeCafé QA — Verificar que conftest.py está correcto
# Uso: bash scripts/check-fixtures.sh

echo "Verificando fixtures en tests/conftest.py..."
echo ""

if [ ! -f "tests/conftest.py" ]; then
  echo "Error: tests/conftest.py no encontrado"
  exit 1
fi

echo "Recolectando fixtures..."
python -m pytest --collect-only tests/features/ 2>&1 | grep -E "fixture|test_|Feature|Scenario" | head -50

echo ""
echo "Sintaxis de conftest.py..."
python -m py_compile tests/conftest.py && echo "✓ OK" || exit 1

echo ""
echo "Fixtures disponibles:"
python -m pytest --fixtures tests/conftest.py 2>&1 | grep -A 2 "^[a-z_]*" | head -30

exit 0
