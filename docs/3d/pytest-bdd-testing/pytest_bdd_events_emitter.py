#!/usr/bin/env python3
"""
pytest-bdd Events Emitter para KubeCafé QA Testing Pipeline.

Emite eventos JSON que la UI 3D (kubecafe-qa-testing.html) consume para animar
transiciones de estado en tiempo real.

Uso:
  $ pytest -k "s00_01" --pytest-bdd-events

Integración con conftest.py:
  - Intercepta cada step de pytest-bdd
  - Emite JSON con { reto, caso, estado, tiempo, timestamp }
  - Acumula resultados en events.json
"""

import json
import time
from datetime import datetime
from pathlib import Path
from typing import Dict, List, Any

import pytest


class BDDEventsCollector:
    """Colecta eventos de pytest-bdd y emite JSON."""

    def __init__(self, output_file: str = "pytest-bdd-events.json"):
        self.output_file = Path(output_file)
        self.events: List[Dict[str, Any]] = []
        self.test_start_time: float = 0
        self.reto: str = ""
        self.caso: str = ""

    def emit_event(self, reto: str, caso: str, estado: str, tiempo: float) -> None:
        """Emite un evento BDD."""
        event = {
            "reto": reto,
            "caso": caso,
            "estado": estado,
            "tiempo": round(tiempo, 2),
            "timestamp": datetime.utcnow().isoformat() + "Z",
        }
        self.events.append(event)
        print(f"BDD_EVENT: {json.dumps(event)}")

    def save_events(self) -> None:
        """Guarda eventos a JSON."""
        with open(self.output_file, "w") as f:
            json.dump(self.events, f, indent=2)
        print(f"\nEventos guardados en {self.output_file}")

    def parse_test_name(self, test_name: str) -> tuple:
        """Extrae reto y caso del nombre del test.

        Ejemplo:
          test_s00_01_dockerfile_negativa → ("01", "negativa")
          test_s03_01_selector_positiva → ("S03-01", "positiva")
        """
        parts = test_name.lower().split("_")

        if "s00" in test_name.lower():
            # Semana 00
            reto_idx = next((i for i, p in enumerate(parts) if p.startswith("s00")), None)
            if reto_idx is not None and reto_idx + 1 < len(parts):
                reto = parts[reto_idx + 1]  # 01, 02, etc.
            else:
                reto = "??"
        elif "s03" in test_name.lower():
            # Semana 03
            reto_idx = next((i for i, p in enumerate(parts) if p.startswith("s03")), None)
            if reto_idx is not None and reto_idx + 1 < len(parts):
                reto = f"S03-{parts[reto_idx + 1]}"
            else:
                reto = "??"
        else:
            reto = "??"

        # Extrae el caso (negativa, positiva, mutante)
        for caso_name in ["negativa", "positiva", "mutante"]:
            if caso_name in test_name.lower():
                return (reto, caso_name)

        return (reto, "unknown")


# Instancia global
_collector = None


def pytest_configure(config):
    """Hook de pytest: configura el collector."""
    global _collector
    if config.option.pytest_bdd_events:
        _collector = BDDEventsCollector()


def pytest_runtest_setup(item):
    """Hook de pytest: inicia un test."""
    global _collector
    if _collector is not None:
        _collector.test_start_time = time.time()
        reto, caso = _collector.parse_test_name(item.name)
        _collector.reto = reto
        _collector.caso = caso


def pytest_runtest_makereport(item, call):
    """Hook de pytest: genera reporte después de cada test."""
    global _collector
    if _collector is not None and call.when == "call":
        tiempo = time.time() - _collector.test_start_time
        estado = "PASS" if call.excinfo is None else "FAIL"
        _collector.emit_event(_collector.reto, _collector.caso, estado, tiempo)


def pytest_sessionfinish(session, exitstatus):
    """Hook de pytest: sesión terminada."""
    global _collector
    if _collector is not None:
        _collector.save_events()


def pytest_addoption(parser):
    """Agrega opción --pytest-bdd-events."""
    parser.addoption(
        "--pytest-bdd-events",
        action="store_true",
        default=False,
        help="Emite eventos BDD a JSON para la UI 3D",
    )


# ============================================================================
# FIXTURE AUXILIAR: para tests que necesiten emitir eventos manualmente
# ============================================================================

@pytest.fixture
def bdd_events():
    """Fixture que proporciona el collector para emitir eventos manualmente."""
    global _collector
    return _collector


# ============================================================================
# EJEMPLO DE USO EN UN TEST
# ============================================================================

"""
# test_kubecafe_docker.py

from pytest_bdd import given, when, then, scenario
from subprocess import run, PIPE
import time

@scenario('features/s00_01_dockerfile.feature', 'Caso Negativa')
def test_s00_01_dockerfile_negativa(bdd_events):
    pass

@scenario('features/s00_01_dockerfile.feature', 'Caso Positiva')
def test_s00_01_dockerfile_positiva(bdd_events):
    pass

@scenario('features/s00_01_dockerfile.feature', 'Caso Mutante')
def test_s00_01_dockerfile_mutante(bdd_events):
    pass


@given("el Dockerfile tiene un typo en el comando")
def fixture_dockerfile_typo():
    # Setup: crea un Dockerfile con typo
    dockerfile = '''
    FROM python:3.9-slim
    RUN pip install flask
    CMD ["echho", "Starting..."]
    '''
    Path("Dockerfile").write_text(dockerfile)
    run(["docker", "build", "-t", "test-dockerfile-negativa", "."], check=True)

@when("se construye la imagen")
def step_build_image():
    start = time.time()
    result = run(
        ["docker", "run", "--rm", "test-dockerfile-negativa"],
        capture_output=True,
        timeout=5
    )
    elapsed = time.time() - start
    return result, elapsed

@then("el contenedor falla con exit code 127")
def step_check_failure(bdd_events):
    result, elapsed = step_build_image()
    assert result.returncode != 0, "Esperaba que el contenedor fallara"
    # Emitido automáticamente por pytest_runtest_makereport, pero puedes hacerlo manual:
    # bdd_events.emit_event("01", "negativa", "FAIL", elapsed)
"""

if __name__ == "__main__":
    # Ejemplo de uso directo (sin pytest)
    collector = BDDEventsCollector("events-manual.json")

    # Simula 3 casos del Reto 01
    collector.emit_event("01", "negativa", "FAIL", 0.8)
    time.sleep(2)
    collector.emit_event("01", "positiva", "PASS", 2.1)
    time.sleep(2)
    collector.emit_event("01", "mutante", "FAIL", 0.9)

    collector.save_events()
    print("\nEjemplo completado. Verifica events-manual.json")
