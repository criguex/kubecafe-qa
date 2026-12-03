"""
Step definitions para Semanas 01-06 - Kubernetes Fundamentos (pytest-bdd).

Mapea los pasos Gherkin a acciones reales contra Kubernetes.
Usa los oráculos KubernetesOracle y DockerOracle para verificar estado.

Patrón Screenpy:
  Given -> preparar (crear namespaces, cargar manifiestos, etc)
  When  -> actuar (kubectl apply, kubectl exec, curl, etc)
  Then  -> verificar (con oráculos)

Semanas cubiertas:
  01: Pods
  02: Deployments
  03: Services
  04: ConfigMaps & Secrets
  05: Operación & Seguridad
  06: Helm

Reutiliza Abilities de conftest.py:
  - UseKubectl: ejecutar comandos kubectl
  - UseDocker: build, run, logs
  - ManifestLoader: cargar YAML
"""
import os
import json
import shutil
import subprocess
import time
from pathlib import Path
from typing import Dict, List, Optional

import pytest
from pytest_bdd import given, when, then, scenario, parsers

from tests.oracle import KubernetesOracle, emit_k8s_oracle_event


# ============================================================
# Configuración Global
# ============================================================

PROJECT_ROOT = Path(__file__).parent.parent.parent
FORK_DEFAULT = Path.home() / "k8s" / "Fundamentos-Kubernetes"
FEATURES_DIR = PROJECT_ROOT / "tests" / "features"


# ============================================================
# Fixtures: Estado por scenario
# ============================================================

@pytest.fixture
def k8s_state():
    """
    Estado local para cada scenario Kubernetes.

    Almacena:
      - fork_path: ruta del fork oficial
      - manifests: manifiestos aplicados
      - namespaces: namespaces creados
      - pods: pods observados
      - services: services creados
      - deployments: deployments creados
      - last_output: salida del último comando
      - last_rc: exit code del último comando
      - last_logs: logs del último kubectl
      - pod_states: estados de pods observados
    """
    return {
        "fork": None,
        "manifests": [],
        "namespaces": [],
        "pods": [],
        "services": [],
        "deployments": [],
        "configmaps": [],
        "secrets": [],
        "pvcs": [],
        "last_output": None,
        "last_rc": None,
        "last_logs": None,
        "last_http_code": None,
        "pod_states": {},
        "oracle_events": [],
    }


# ============================================================
# GIVEN: Setup / Preparación
# ============================================================

@given(parsers.parse('que el fork se encuentra en "{fork_path}"'))
def set_fork_path_k8s(k8s_state, fork_path, actor):
    """
    Establece la ruta del fork del repositorio.

    Por defecto se usa $FORK o ~/k8s/Fundamentos-Kubernetes
    """
    fork_path = fork_path.replace("$FORK", str(FORK_DEFAULT))
    fork = Path(fork_path)

    if not fork.exists():
        raise FileNotFoundError(f"Fork no encontrado: {fork}")

    k8s_state["fork"] = fork
    actor.fork_path = fork


@given(parsers.parse('que tengo un namespace "{ns_name}"'))
def create_namespace(k8s_state, ns_name, actor):
    """
    Crea un namespace (si no existe).

    Args:
        ns_name: nombre del namespace (ej: "semana-01-pods")
    """
    kubectl = actor.uses(UseKubectl) if hasattr(actor, 'uses') else None
    if not kubectl:
        # Fallback: usar subprocess directo
        result = subprocess.run(
            ["kubectl", "create", "namespace", ns_name, "--dry-run=client", "-o", "yaml"],
            capture_output=True,
            text=True,
            timeout=10
        )
        if result.returncode == 0:
            # Aplica el namespace
            subprocess.run(
                ["kubectl", "create", "namespace", ns_name],
                capture_output=True,
                timeout=10
            )

    if ns_name not in k8s_state["namespaces"]:
        k8s_state["namespaces"].append(ns_name)

    # Registrar en el actor para usarlo después
    if hasattr(actor, 'namespace'):
        actor.namespace = ns_name


@given(parsers.parse('que cargo el manifiesto "{manifest_file}" en "{ns_name}"'))
def load_and_store_manifest(k8s_state, manifest_file, ns_name, actor):
    """
    Carga un manifiesto YAML del fork.

    El manifiesto se almacena en memoria para aplicar luego.

    Args:
        manifest_file: ruta relativa al fork (ej: "semana-01/01-pod-simple.yaml")
        ns_name: namespace donde se aplicará
    """
    fork = k8s_state["fork"]
    if not fork:
        raise RuntimeError("Fork no establecido. Usa 'que el fork se encuentra en...' primero.")

    manifest_path = fork / manifest_file
    if not manifest_path.exists():
        raise FileNotFoundError(f"Manifiesto no encontrado: {manifest_path}")

    with open(manifest_path, "r") as f:
        import yaml
        manifest = yaml.safe_load(f)

    # Inyectar namespace si es necesario
    if isinstance(manifest, dict) and "metadata" not in manifest:
        manifest["metadata"] = {}
    if isinstance(manifest, dict) and manifest.get("kind") != "Namespace":
        manifest["metadata"]["namespace"] = ns_name

    # Almacenar para aplicar luego
    k8s_state["manifests"].append({
        "file": manifest_file,
        "namespace": ns_name,
        "content": manifest
    })


@given(parsers.parse('que el pod "{pod_name}" debe estar en fase "{expected_phase}"'))
def expect_pod_phase(k8s_state, pod_name, expected_phase, actor):
    """
    Establece una expectativa sobre la fase del pod.
    Se usa para validaciones posteriores.
    """
    if pod_name not in k8s_state["pod_states"]:
        k8s_state["pod_states"][pod_name] = {}

    k8s_state["pod_states"][pod_name]["expected_phase"] = expected_phase


@given(parsers.parse('que el contenedor base "{image}" está disponible'))
def ensure_container_image(image):
    """
    Verifica que la imagen base esté disponible localmente.
    Si no, la descarga.
    """
    result = subprocess.run(
        ["docker", "pull", image],
        capture_output=True,
        timeout=120
    )
    if result.returncode != 0:
        raise RuntimeError(f"No se pudo descargar la imagen: {image}")


# ============================================================
# WHEN: Acciones
# ============================================================

@when(parsers.parse('aplico el manifiesto en "{ns_name}"'))
def apply_manifest_to_namespace(k8s_state, ns_name):
    """
    Aplica todos los manifiestos almacenados en el namespace especificado.
    """
    if not k8s_state["manifests"]:
        raise RuntimeError("No hay manifiestos cargados. Usa 'que cargo el manifiesto...' primero.")

    env = os.environ.copy()
    env["KUBECONFIG"] = os.environ.get("KUBECONFIG", f"{Path.home()}/.kube/kind-kubecafe.yaml")

    for manifest_info in k8s_state["manifests"]:
        manifest = manifest_info["content"]

        # Convertir a YAML
        import yaml
        manifest_yaml = yaml.dump(manifest, default_flow_style=False)

        # Aplicar con kubectl
        result = subprocess.run(
            ["kubectl", "apply", "-f", "-", "-n", ns_name],
            input=manifest_yaml,
            capture_output=True,
            text=True,
            env=env,
            timeout=30
        )

        if result.returncode != 0:
            raise RuntimeError(f"kubectl apply falló: {result.stderr}")

        k8s_state["last_output"] = result.stdout
        k8s_state["last_rc"] = result.returncode


@when(parsers.parse('ejecuto "kubectl get pods -n {ns_name}"'))
def kubectl_get_pods(k8s_state, ns_name):
    """
    Lista los pods en un namespace.
    """
    env = os.environ.copy()
    env["KUBECONFIG"] = os.environ.get("KUBECONFIG", f"{Path.home()}/.kube/kind-kubecafe.yaml")

    result = subprocess.run(
        ["kubectl", "get", "pods", "-n", ns_name, "-o", "json"],
        capture_output=True,
        text=True,
        env=env,
        timeout=30
    )

    if result.returncode != 0:
        raise RuntimeError(f"kubectl get pods falló: {result.stderr}")

    pods = json.loads(result.stdout)
    k8s_state["pods"] = pods.get("items", [])
    k8s_state["last_output"] = result.stdout


@when(parsers.parse('ejecuto "kubectl describe pod {pod_name} -n {ns_name}"'))
def kubectl_describe_pod(k8s_state, pod_name, ns_name):
    """
    Describe un pod específico.
    """
    env = os.environ.copy()
    env["KUBECONFIG"] = os.environ.get("KUBECONFIG", f"{Path.home()}/.kube/kind-kubecafe.yaml")

    result = subprocess.run(
        ["kubectl", "describe", "pod", pod_name, "-n", ns_name],
        capture_output=True,
        text=True,
        env=env,
        timeout=30
    )

    k8s_state["last_output"] = result.stdout + result.stderr
    k8s_state["last_rc"] = result.returncode


@when(parsers.parse('ejecuto "kubectl logs {pod_name} -n {ns_name}"'))
def kubectl_logs(k8s_state, pod_name, ns_name):
    """
    Obtiene los logs de un pod.
    """
    env = os.environ.copy()
    env["KUBECONFIG"] = os.environ.get("KUBECONFIG", f"{Path.home()}/.kube/kind-kubecafe.yaml")

    result = subprocess.run(
        ["kubectl", "logs", pod_name, "-n", ns_name],
        capture_output=True,
        text=True,
        env=env,
        timeout=30
    )

    k8s_state["last_logs"] = result.stdout
    k8s_state["last_output"] = result.stdout
    k8s_state["last_rc"] = result.returncode


@when(parsers.parse('ejecuto "kubectl exec {pod_name} -n {ns_name} -- {cmd}"'))
def kubectl_exec_pod(k8s_state, pod_name, ns_name, cmd):
    """
    Ejecuta un comando dentro de un pod.
    """
    env = os.environ.copy()
    env["KUBECONFIG"] = os.environ.get("KUBECONFIG", f"{Path.home()}/.kube/kind-kubecafe.yaml")

    cmd_parts = cmd.split()
    result = subprocess.run(
        ["kubectl", "exec", pod_name, "-n", ns_name, "--"] + cmd_parts,
        capture_output=True,
        text=True,
        env=env,
        timeout=30
    )

    k8s_state["last_output"] = result.stdout + result.stderr
    k8s_state["last_rc"] = result.returncode


@when(parsers.parse('ejecuto "curl -s -o /dev/null -w %{{http_code}} --max-time {timeout} {url}"'))
def curl_service(k8s_state, timeout, url):
    """
    Realiza un curl a un servicio/pod.
    """
    result = subprocess.run(
        ["curl", "-sS", "-o", "/dev/null", "-w", "%{http_code}", "--max-time", timeout, url],
        capture_output=True,
        text=True,
        timeout=int(timeout) + 2
    )

    if result.returncode != 0:
        code = "000"
    else:
        code = result.stdout.strip()
        if not code.isdigit():
            code = "000"

    k8s_state["last_http_code"] = int(code)
    k8s_state["last_output"] = code


@when(parsers.parse('espero {segundos:d} segundos'))
def wait_seconds(segundos):
    """
    Espera N segundos.
    """
    time.sleep(segundos)


@when(parsers.parse('espero a que el pod "{pod_name}" esté Ready -n {ns_name}'))
def wait_pod_ready(k8s_state, pod_name, ns_name):
    """
    Espera hasta 60 segundos a que un pod esté Ready.
    """
    env = os.environ.copy()
    env["KUBECONFIG"] = os.environ.get("KUBECONFIG", f"{Path.home()}/.kube/kind-kubecafe.yaml")

    max_wait = 60
    interval = 2
    elapsed = 0

    while elapsed < max_wait:
        result = subprocess.run(
            ["kubectl", "get", "pod", pod_name, "-n", ns_name, "-o", "jsonpath={.status.phase}"],
            capture_output=True,
            text=True,
            env=env,
            timeout=10
        )

        phase = result.stdout.strip()
        if phase == "Running":
            # Verificar que esté Ready (all containers ready)
            result2 = subprocess.run(
                ["kubectl", "get", "pod", pod_name, "-n", ns_name, "-o", "jsonpath={.status.conditions[?(@.type==\"Ready\")].status}"],
                capture_output=True,
                text=True,
                env=env,
                timeout=10
            )

            if result2.stdout.strip() == "True":
                k8s_state["pod_states"][pod_name] = {"phase": "Running", "ready": True}
                return

        time.sleep(interval)
        elapsed += interval

    raise RuntimeError(f"Pod {pod_name} no estó Ready después de {max_wait} segundos")


# ============================================================
# THEN: Aserciones / Verificaciones con Oráculos
# ============================================================

@then(parsers.parse('el pod "{pod_name}" debe estar en fase "{expected_phase}"'))
def assert_pod_phase(k8s_state, pod_name, expected_phase):
    """
    Verifica que un pod esté en la fase especificada.

    Fases válidas: Pending, Running, Succeeded, Failed, Unknown
    """
    env = os.environ.copy()
    env["KUBECONFIG"] = os.environ.get("KUBECONFIG", f"{Path.home()}/.kube/kind-kubecafe.yaml")

    result = subprocess.run(
        ["kubectl", "get", "pod", pod_name, "-o", "jsonpath={.status.phase}"],
        capture_output=True,
        text=True,
        env=env,
        timeout=10
    )

    actual_phase = result.stdout.strip()
    assert actual_phase == expected_phase, \
        f"Pod fase: esperado '{expected_phase}', obtenido '{actual_phase}'"

    k8s_state["pod_states"][pod_name] = {"phase": actual_phase}


@then(parsers.parse('el pod "{pod_name}" debe estar Ready'))
def assert_pod_ready(k8s_state, pod_name):
    """
    Verifica que un pod esté Ready (todas sus condiciones cumplen).
    """
    env = os.environ.copy()
    env["KUBECONFIG"] = os.environ.get("KUBECONFIG", f"{Path.home()}/.kube/kind-kubecafe.yaml")

    result = subprocess.run(
        ["kubectl", "get", "pod", pod_name, "-o", "jsonpath={.status.conditions[?(@.type==\"Ready\")].status}"],
        capture_output=True,
        text=True,
        env=env,
        timeout=10
    )

    ready_status = result.stdout.strip()
    assert ready_status == "True", \
        f"Pod no está Ready (status: {ready_status})"

    k8s_state["pod_states"][pod_name] = {"ready": True}


@then(parsers.parse('el pod "{pod_name}" debe NO estar Ready'))
def assert_pod_not_ready(k8s_state, pod_name):
    """
    Verifica que un pod NO esté Ready.
    """
    env = os.environ.copy()
    env["KUBECONFIG"] = os.environ.get("KUBECONFIG", f"{Path.home()}/.kube/kind-kubecafe.yaml")

    result = subprocess.run(
        ["kubectl", "get", "pod", pod_name, "-o", "jsonpath={.status.conditions[?(@.type==\"Ready\")].status}"],
        capture_output=True,
        text=True,
        env=env,
        timeout=10
    )

    ready_status = result.stdout.strip()
    assert ready_status != "True", \
        f"Pod está Ready cuando no debería estarlo"


@then(parsers.parse('el pod "{pod_name}" debe NO haber restartado'))
def assert_pod_no_restarts(k8s_state, pod_name):
    """
    Verifica que un pod no haya sufrido reinicios.
    """
    env = os.environ.copy()
    env["KUBECONFIG"] = os.environ.get("KUBECONFIG", f"{Path.home()}/.kube/kind-kubecafe.yaml")

    result = subprocess.run(
        ["kubectl", "get", "pod", pod_name, "-o", "jsonpath={.status.containerStatuses[0].restartCount}"],
        capture_output=True,
        text=True,
        env=env,
        timeout=10
    )

    restart_count = int(result.stdout.strip() or 0)
    assert restart_count == 0, \
        f"Pod ha restartado {restart_count} veces (debería ser 0)"


@then(parsers.parse('el pod "{pod_name}" debe contener en sus logs "{substring}"'))
def assert_pod_logs_contain(k8s_state, pod_name, substring):
    """
    Verifica que los logs del pod contengan una substring.
    """
    env = os.environ.copy()
    env["KUBECONFIG"] = os.environ.get("KUBECONFIG", f"{Path.home()}/.kube/kind-kubecafe.yaml")

    result = subprocess.run(
        ["kubectl", "logs", pod_name],
        capture_output=True,
        text=True,
        env=env,
        timeout=30
    )

    logs = result.stdout + result.stderr
    assert substring in logs, \
        f"Esperado que los logs contengan '{substring}', obtenido:\n{logs}"


@then(parsers.parse('el código HTTP debe ser {code:d}'))
def assert_http_code(k8s_state, code):
    """
    Verifica que el código HTTP sea exacto.
    """
    actual = k8s_state["last_http_code"]
    assert actual == code, \
        f"HTTP code: esperado {code}, obtenido {actual}"


@then(parsers.parse('el resultado debe contener "{substring}"'))
def assert_output_contains(k8s_state, substring):
    """
    Verifica que la salida del último comando contenga la substring.
    """
    output = k8s_state["last_output"] or ""
    assert substring in output, \
        f"Esperado que salida contenga '{substring}', obtenido:\n{output}"


@then(parsers.parse('el exit code debe ser {code:d}'))
def assert_exit_code(k8s_state, code):
    """
    Verifica que el exit code sea exacto.
    """
    actual = k8s_state["last_rc"]
    assert actual == code, \
        f"Exit code: esperado {code}, obtenido {actual}"


@then(parsers.parse('registro el resultado para "{reto}" caso "{caso}" estado "{estado}"'))
def record_k8s_result(k8s_state, reto, caso, estado):
    """
    Registra el resultado del test para estadísticas.
    Emite evento para la UI 3D.
    """
    event = {
        "reto": reto,
        "caso": caso,
        "estado": "PASS" if estado == "PASA" else "FAIL",
        "timestamp": time.time(),
    }

    k8s_state["oracle_events"].append(event)
    emit_k8s_oracle_event(
        reto=reto,
        caso=caso,
        estado="PASS" if estado == "PASA" else "FAIL"
    )


# ============================================================
# Cleanup automático
# ============================================================

@pytest.fixture(autouse=True)
def cleanup_k8s_after_scenario(k8s_state):
    """
    Limpia recursos Kubernetes después de cada scenario.
    """
    yield

    env = os.environ.copy()
    env["KUBECONFIG"] = os.environ.get("KUBECONFIG", f"{Path.home()}/.kube/kind-kubecafe.yaml")

    # Eliminar namespaces (cascada)
    for ns in k8s_state.get("namespaces", []):
        subprocess.run(
            ["kubectl", "delete", "namespace", ns, "--ignore-not-found=true"],
            capture_output=True,
            env=env,
            timeout=30
        )
