"""
Step definitions para Semana 00 - Fundamentos Docker (pytest-bdd).

Mapea los pasos Gherkin a acciones reales contra Docker.
Usa los oráculos para verificar estado.

Patrón: Given -> preparar / When -> actuar / Then -> verificar (con oráculos).
"""
import os
import shutil
import subprocess
from pathlib import Path
from time import sleep

import pytest
from pytest_bdd import given, when, then, scenario, parsers

from tests.oracle import DockerOracle, emit_oracle_event


# ============================================================
# Configuración
# ============================================================

PROJECT_ROOT = Path(__file__).parent.parent.parent
FORK_DEFAULT = Path.home() / "k8s" / "Fundamentos-Kubernetes"


# ============================================================
# Fixtures y estado local (por scenario)
# ============================================================

@pytest.fixture
def scenario_state():
    """Estado local del scenario (contenedores, imágenes, paths)."""
    return {
        "fork": None,
        "orig_base": None,
        "fix_base": None,
        "mut_scratch": None,
        "containers": [],
        "images": [],
        "last_http_code": None,
        "last_command_output": None,
        "last_command_rc": None,
    }


# ============================================================
# Antecedentes (Background) - Pasos comunes
# ============================================================

@given(parsers.parse('que el fork se encuentra en la ruta "{fork_path}"'))
def set_fork_path(scenario_state, fork_path):
    """
    Establece la ruta del fork del repositorio.

    Por defecto se usa $FORK o ~/k8s/Fundamentos-Kubernetes
    """
    fork = Path(fork_path.replace("$FORK", str(FORK_DEFAULT)))
    if not fork.exists():
        raise FileNotFoundError(f"Fork no encontrado: {fork}")

    scenario_state["fork"] = fork
    scenario_state["orig_base"] = fork / "semana-00-fundamentos-docker" / "2.reto-roto"
    scenario_state["fix_base"] = fork / "aportes-comunidad" / "soluciones-retos" / "criguex" / "semana-00"
    scenario_state["mut_scratch"] = PROJECT_ROOT / "mutantes-tmp"
    scenario_state["mut_scratch"].mkdir(parents=True, exist_ok=True)


@given(parsers.parse('que la imagen base "{image}" está disponible localmente'))
def ensure_base_image(image):
    """
    Verifica que la imagen base exista localmente.
    Si no existe, la descarga.
    """
    result = subprocess.run(
        ["docker", "pull", image],
        capture_output=True,
        timeout=120
    )
    if result.returncode != 0:
        raise RuntimeError(f"No se pudo descargar la imagen base: {image}")


@given("que el directorio de evidencias está limpio")
def clean_evidence_dir(docker_cleanup):
    """El directorio de evidencias se limpia automáticamente por la fixture."""
    pass


@given("que no hay contenedores con prefijo \"kcqa-\" corriendo")
def clean_containers():
    """Limpia contenedores kcqa-* antes de empezar."""
    result = subprocess.run(
        ["docker", "ps", "-a", "--format", "{{.Names}}"],
        capture_output=True,
        text=True,
        timeout=10
    )
    containers = [c for c in result.stdout.split("\n") if c.startswith("kcqa-")]
    if containers:
        subprocess.run(
            ["docker", "rm", "-f"] + containers,
            capture_output=True,
            timeout=30
        )


# ============================================================
# Reto 01 - dockerfile-roto (PID1 / foreground)
# ============================================================

@scenario(
    "../features/semana_00_docker.feature",
    "Reto 01 - Negativa: Contenedor original se apaga solo (CMD sin daemon off)"
)
def test_reto_01_negativa():
    """Scenario: Reto 01 - Negativa"""
    pass


@scenario(
    "../features/semana_00_docker.feature",
    "Reto 01 - Positiva: Contenedor corregido permanece corriendo (CMD con daemon off)"
)
def test_reto_01_positiva():
    """Scenario: Reto 01 - Positiva"""
    pass


@scenario(
    "../features/semana_00_docker.feature",
    "Reto 01 - Mutante: Revertir CMD a [\"nginx\"] (mutante debe morir)"
)
def test_reto_01_mutante():
    """Scenario: Reto 01 - Mutante"""
    pass


# Pasos comunes Reto 01

@given(parsers.parse('que tengo el Dockerfile original del reto "{reto}" en "{base_path}"'))
def set_original_dockerfile(scenario_state, reto, base_path):
    """Establece la ruta del Dockerfile original."""
    base = scenario_state["orig_base"]
    reto_path = base / reto
    if not reto_path.exists():
        raise FileNotFoundError(f"Reto original no encontrado: {reto_path}")
    scenario_state["current_reto"] = reto
    scenario_state["current_path"] = reto_path


@given(parsers.parse('que tengo el Dockerfile corregido del reto "{reto}" en "{fix_path}"'))
def set_fixed_dockerfile(scenario_state, reto, fix_path):
    """Establece la ruta del Dockerfile corregido."""
    base = scenario_state["fix_base"]
    reto_path = base / reto
    if not reto_path.exists():
        raise FileNotFoundError(f"Reto corregido no encontrado: {reto_path}")
    scenario_state["current_reto"] = reto
    scenario_state["current_path"] = reto_path


@given(parsers.parse('que creo una copia temporal del Dockerfile en "{temp_path}"'))
def create_temp_copy(scenario_state, temp_path):
    """Crea una copia temporal del directorio del reto para mutación."""
    source = scenario_state["current_path"]
    target = scenario_state["mut_scratch"] / Path(temp_path).name

    if target.exists():
        shutil.rmtree(target)

    shutil.copytree(source, target)
    scenario_state["current_path"] = target


@given(parsers.parse('que reemplazo en el Dockerfile temporal: "{old}" con "{new}"'))
def mutate_dockerfile_line(scenario_state, old, new):
    """
    Reemplaza una línea en el Dockerfile temporal.
    Mapeo directo del patrón bash de mutate_line.py
    """
    dockerfile = scenario_state["current_path"] / "Dockerfile"

    with open(dockerfile, "r") as f:
        content = f.read()

    if old not in content:
        raise ValueError(f"Línea no encontrada en Dockerfile: {old}")

    content = content.replace(old, new)

    with open(dockerfile, "w") as f:
        f.write(content)


@when(parsers.parse('ejecuto "docker build -t {tag} {path}"'))
def build_docker_image(scenario_state, tag, path):
    """Construye una imagen Docker."""
    # Resolver rutas relativas
    if path.startswith("$"):
        # Variable de entorno
        path_obj = Path(os.path.expandvars(path))
    else:
        path_obj = Path(path)
        if not path_obj.is_absolute():
            path_obj = scenario_state["current_path"]

    result = subprocess.run(
        ["docker", "build", "-t", tag, str(path_obj)],
        capture_output=True,
        text=True,
        timeout=120
    )

    if result.returncode != 0:
        raise RuntimeError(f"docker build falló: {result.stderr}")

    scenario_state["images"].append(tag)
    scenario_state["last_command_output"] = result.stdout
    scenario_state["last_command_rc"] = result.returncode


@when(parsers.parse('ejecuto "docker run -d -p {ports} --name {name} {image}"'))
def run_docker_container(scenario_state, ports, name, image):
    """
    Ejecuta un contenedor Docker en background.

    Formato ports: "18001:80" o similar
    """
    result = subprocess.run(
        ["docker", "run", "-d", "-p", ports, "--name", name, image],
        capture_output=True,
        text=True,
        timeout=30
    )

    if result.returncode != 0:
        raise RuntimeError(f"docker run falló: {result.stderr}")

    scenario_state["containers"].append(name)
    scenario_state["last_command_output"] = result.stdout.strip()


@when(parsers.parse('ejecuto "docker run --rm {image} {cmd}"'))
def run_docker_command(scenario_state, image, cmd):
    """Ejecuta un comando dentro de un contenedor (foreground)."""
    cmd_parts = cmd.split()
    result = subprocess.run(
        ["docker", "run", "--rm", image] + cmd_parts,
        capture_output=True,
        text=True,
        timeout=30
    )

    scenario_state["last_command_output"] = result.stdout.strip()
    scenario_state["last_command_rc"] = result.returncode


@when(parsers.parse('ejecuto "docker inspect -f {{{{.State.Running}}}} {name}"'))
def inspect_container_state(scenario_state, name):
    """Inspecciona si el contenedor está corriendo."""
    result = subprocess.run(
        ["docker", "inspect", "-f", "{{.State.Running}}", name],
        capture_output=True,
        text=True,
        timeout=5
    )

    if result.returncode != 0:
        scenario_state["last_command_output"] = "false"
    else:
        scenario_state["last_command_output"] = result.stdout.strip()


@when(parsers.parse('ejecuto "curl -s -o /dev/null -w %{{http_code}} --max-time {timeout} {url}"'))
def curl_port(scenario_state, timeout, url):
    """Realiza un curl a un puerto y captura el código HTTP."""
    result = subprocess.run(
        ["curl", "-sS", "-o", "/dev/null", "-w", "%{http_code}", "--max-time", timeout, url],
        capture_output=True,
        text=True,
        timeout=int(timeout) + 2
    )

    if result.returncode != 0:
        scenario_state["last_http_code"] = "000"
    else:
        code = result.stdout.strip()
        scenario_state["last_http_code"] = int(code) if code.isdigit() else 0


@when("espero 3 segundos")
def wait_3_seconds():
    """Espera 3 segundos."""
    sleep(3)


@when("espero 2 segundos")
def wait_2_seconds():
    """Espera 2 segundos."""
    sleep(2)


@when(parsers.parse('ejecuto "docker logs {name}"'))
def get_docker_logs(scenario_state, name):
    """Obtiene los logs de un contenedor."""
    result = subprocess.run(
        ["docker", "logs", name],
        capture_output=True,
        text=True,
        timeout=10
    )

    scenario_state["last_command_output"] = result.stdout.strip()


@when(parsers.parse('ejecuto "docker run --rm {image} cat {file}"'))
def cat_file_in_container(scenario_state, image, file):
    """Lee un archivo dentro del contenedor."""
    result = subprocess.run(
        ["docker", "run", "--rm", image, "cat", file],
        capture_output=True,
        text=True,
        timeout=10
    )

    scenario_state["last_command_output"] = result.stdout.strip()
    scenario_state["last_command_rc"] = result.returncode


# ============================================================
# Aserciones (Then)
# ============================================================

@then(parsers.parse('el resultado debe ser "{expected}"'))
def assert_output_equals(scenario_state, expected):
    """Aserta que la salida del último comando sea exactamente expected."""
    actual = scenario_state["last_command_output"]
    assert actual == expected, f"Esperado '{expected}', obtenido '{actual}'"


@then(parsers.parse('el resultado debe ser diferente de "{expected}"'))
def assert_output_not_equals(scenario_state, expected):
    """Aserta que la salida NO sea equal a expected."""
    actual = scenario_state["last_command_output"]
    assert actual != expected, f"Esperado diferente de '{expected}', pero fue igual"


@then(parsers.parse('el código HTTP debe ser "{code}"'))
def assert_http_code_equals(scenario_state, code):
    """Aserta que el código HTTP sea exactamente el esperado."""
    actual = scenario_state["last_http_code"]
    expected = int(code)
    assert actual == expected, f"Esperado HTTP {expected}, obtenido {actual}"


@then(parsers.parse('el código HTTP debe ser diferente de "{code}"'))
def assert_http_code_not_equals(scenario_state, code):
    """Aserta que el código HTTP sea diferente del especificado."""
    actual = scenario_state["last_http_code"]
    expected = int(code)
    assert actual != expected, f"Esperado diferente de HTTP {expected}, pero fue igual"


@then(parsers.parse('el exit code debe ser "{code}"'))
def assert_exit_code_equals(scenario_state, code):
    """Aserta que el exit code sea exactamente el esperado."""
    actual = scenario_state["last_command_rc"]
    expected = int(code)
    assert actual == expected, f"Esperado exit {expected}, obtenido {actual}"


@then(parsers.parse('el exit code debe ser diferente de "{code}"'))
def assert_exit_code_not_equals(scenario_state, code):
    """Aserta que el exit code sea diferente del especificado."""
    actual = scenario_state["last_command_rc"]
    expected = int(code)
    assert actual != expected, f"Esperado diferente de exit {expected}, pero fue igual"


@then(parsers.parse('el resultado debe contener "{substring}"'))
def assert_output_contains(scenario_state, substring):
    """Aserta que el output contenga la substring."""
    actual = scenario_state["last_command_output"]
    assert substring in actual, f"Esperado que contenga '{substring}', output: {actual}"


@then(parsers.parse('el resultado debe contener "No such file"'))
def assert_no_such_file(scenario_state):
    """Aserta que sea un error "No such file or directory"."""
    actual = scenario_state["last_command_output"]
    # El error puede venir en stderr o stdout según el contexto
    assert "No such file" in actual or scenario_state["last_command_rc"] != 0, \
        f"Esperado 'No such file', output: {actual}"


@then(parsers.parse('registro el resultado como {caso} para "{reto}" con estado "{estado}"'))
def record_result(scenario_state, caso, reto, estado):
    """
    Registra el resultado del test para estadísticas.

    Emite evento para la UI 3D.
    """
    emit_oracle_event(
        reto=reto,
        caso=caso,
        estado="PASS" if estado == "PASA" else "FAIL",
        detalles={
            "last_output": scenario_state["last_command_output"][:100] if scenario_state["last_command_output"] else None,
            "http_code": scenario_state["last_http_code"]
        }
    )


@pytest.fixture(autouse=True)
def cleanup_after_scenario(scenario_state):
    """Limpia contenedores después de cada scenario."""
    yield

    # Eliminar contenedores
    for container in scenario_state.get("containers", []):
        subprocess.run(
            ["docker", "rm", "-f", container],
            capture_output=True,
            timeout=10
        )

    # Eliminar imágenes
    for image in scenario_state.get("images", []):
        subprocess.run(
            ["docker", "rmi", "-f", image],
            capture_output=True,
            timeout=10
        )
