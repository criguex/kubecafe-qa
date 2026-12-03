.PHONY: help test test-semana lint clean install fixtures 3d validate audit

help:
	@echo "KubeCafé QA — Automatización de pruebas con Validación"
	@echo ""
	@echo "Targets:"
	@echo "  make install         Instalar dependencias (pytest, pytest-bdd)"
	@echo "  make fixtures        Verificar fixtures de pytest (conftest.py)"
	@echo "  make test            Correr todos los tests (todas las semanas)"
	@echo "  make test-week=N     Correr tests de una semana (ej: make test week=00)"
	@echo "  make validate        Integrar validador oficial + pytest-bdd (todas las semanas)"
	@echo "  make audit           Auditoría completa con matriz de trazabilidad"
	@echo "  make lint            Verificar sintaxis Python"
	@echo "  make clean           Limpiar cache, .pyc, .pytest_cache"
	@echo "  make 3d              Abrir visualización 3D (macOS)"
	@echo ""

install:
	pip install -r requirements.txt 2>/dev/null || pip install pytest pytest-bdd pyyaml kubernetes docker

fixtures:
	@echo "Verificando fixtures en tests/conftest.py..."
	python -m pytest --collect-only tests/ 2>&1 | head -50

test:
	@echo "Corriendo todos los tests..."
	python -m pytest tests/ -v --tb=short

test-week:
	@if [ -z "$(week)" ]; then \
		echo "Uso: make test week=00"; \
		exit 1; \
	fi
	@echo "Corriendo tests de semana $(week)..."
	python -m pytest tests/features/semana_$(week)*.feature -v --tb=short

lint:
	@echo "Verificando sintaxis Python..."
	find tests/ -name "*.py" -exec python -m py_compile {} \;
	@echo "✓ Sintaxis OK"

clean:
	@echo "Limpiando cache..."
	find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
	find . -name "*.pyc" -delete 2>/dev/null || true
	rm -rf .pytest_cache/ htmlcov/ .coverage 2>/dev/null || true
	@echo "✓ Limpio"

3d:
	@open docs/3d/de-docker-a-kubernetes/de-docker-a-kubernetes.html 2>/dev/null || \
	echo "Abre manualmente: docs/3d/de-docker-a-kubernetes/de-docker-a-kubernetes.html"

validate:
	@echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
	@echo "Integración: Validador Oficial + Pytest-BDD"
	@echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
	bash scripts/run-with-validator.sh

audit:
	@echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
	@echo "Auditoría Completa: Validador + Pytest + Matriz"
	@echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
	bash scripts/run-with-validator.sh
	@echo ""
	@echo "✓ Auditoría completada. Revisa evidencias/"

.PHONY: help install test test-week lint clean 3d fixtures validate audit
