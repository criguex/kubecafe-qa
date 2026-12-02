"""
pytest configuration para kubecafe-qa.

Levanta Kind cluster, crea namespaces aislados, instancia Actor con Abilities.
Usa el patrón Screenpy (Question, Task, Ability).
"""
import os
import json
import shutil
import subprocess
from pathlib import Path
from datetime import datetime

import pytest


# ============================================================
# Configuración global
# ============================================================

CLUSTER_NAME = "kubecafe"
DOCKER_PREFIX = "kcqa-"
PROJECT_ROOT = Path(__file__).parent.parent
EVIDENCIAS = PROJECT_ROOT / "evidencias" / "pytest"


@pytest.fixture(scope="session")
def kind_cluster():
    """
    Levanta un cluster Kind llamado 'kubecafe' al inicio.
    Lo tumba al final de la sesión.

    Proporciona la ruta kubeconfig del cluster listo para kubectl.
    """
    kubeconfig = Path.home() / ".kube" / f"kind-{CLUSTER_NAME}.yaml"

    # Verificar si el cluster ya existe
    result = subprocess.run(
        ["kind", "get", "clusters"],
        capture_output=True,
        text=True,
        timeout=10
    )

    if CLUSTER_NAME not in result.stdout:
        # Crear el cluster
        subprocess.run(
            ["kind", "create", "cluster", "--name", CLUSTER_NAME, "--kubeconfig", str(kubeconfig)],
            check=True,
            capture_output=True,
            timeout=60
        )

    # Esperar a que el cluster esté listo
    max_retries = 30
    for i in range(max_retries):
        result = subprocess.run(
            ["kubectl", "cluster-info", "--kubeconfig", str(kubeconfig)],
            capture_output=True,
            text=True,
            timeout=10
        )
        if result.returncode == 0:
            break
        if i == max_retries - 1:
            raise RuntimeError(f"Cluster Kind '{CLUSTER_NAME}' no está listo después de {max_retries} intentos")
        subprocess.run(["sleep", "2"], check=False)

    yield str(kubeconfig)

    # Teardown: mantener el cluster vivo (reutilizable)
    # Descomenta la siguiente línea para destruir el cluster al final
    # subprocess.run(["kind", "delete", "cluster", "--name", CLUSTER_NAME], check=False)


@pytest.fixture(scope="function")
def namespace(kind_cluster):
    """
    Crea un namespace aislado para cada test.
    Lo limpia después de terminar.

    Proporciona el nombre del namespace (ej: 'test-01-dockerfile-roto-negativa').
    """
    ns_name = f"test-{datetime.now().strftime('%Y%m%d%H%M%S')}"
    kubeconfig = kind_cluster
    env = os.environ.copy()
    env["KUBECONFIG"] = kubeconfig

    # Crear namespace
    subprocess.run(
        ["kubectl", "create", "namespace", ns_name],
        check=True,
        capture_output=True,
        env=env,
        timeout=10
    )

    yield ns_name

    # Cleanup: borrar namespace y todo lo que contiene
    subprocess.run(
        ["kubectl", "delete", "namespace", ns_name, "--ignore-not-found"],
        capture_output=True,
        env=env,
        timeout=10
    )


@pytest.fixture(scope="function")
def docker_cleanup():
    """
    Limpia imágenes y contenedores con prefijo 'kcqa-' antes y después de cada test.

    Proporciona la ruta base para evidencias de este test.
    """
    # Cleanup inicial
    _cleanup_docker_images()
    _cleanup_docker_containers()

    # Crear directorio de evidencias para este test
    test_dir = EVIDENCIAS / datetime.now().strftime("%Y%m%d-%H%M%S")
    test_dir.mkdir(parents=True, exist_ok=True)

    yield test_dir

    # Cleanup final
    _cleanup_docker_containers()
    _cleanup_docker_images()


@pytest.fixture(scope="function")
def actor(kind_cluster, namespace, docker_cleanup):
    """
    Instancia un Actor (patrón Screenpy) con Abilities para Kubectl, Docker y ManifestLoader.

    El Actor es el personaje que realiza las acciones en el sistema bajo prueba.
    Sus Abilities le permiten:
    - UseKubectl: ejecutar comandos kubectl en el cluster
    - UseDocker: construir y ejecutar contenedores
    - ManifestLoader: cargar y aplicar manifiestos YAML/JSON

    Proporciona el Actor listo para usar en los steps.
    """
    kubeconfig = kind_cluster
    test_namespace = namespace
    evidence_dir = docker_cleanup

    # Crear el Actor con sus Abilities
    act = Actor()
    act.can_use(UseKubectl(kubeconfig=kubeconfig, namespace=test_namespace))
    act.can_use(UseDocker())
    act.can_use(ManifestLoader(base_dir=PROJECT_ROOT / "qa"))
    act.evidence_dir = evidence_dir
    act.kubeconfig = kubeconfig
    act.namespace = test_namespace

    return act


# ============================================================
# Actor - Patrón Screenpy
# ============================================================

class Actor:
    """
    Personaje que realiza acciones en el sistema bajo prueba.
    Tiene Abilities que ejecutan tareas contra APIs (Kubernetes, Docker, etc).
    """

    def __init__(self):
        self._abilities = {}
        self.evidence_dir = None
        self.kubeconfig = None
        self.namespace = None

    def can_use(self, ability):
        """Registra una nueva Ability."""
        self._abilities[type(ability).__name__] = ability
        return self

    def uses(self, ability_type):
        """Obtiene una Ability registrada."""
        ability_name = ability_type.__name__
        if ability_name not in self._abilities:
            raise RuntimeError(f"Actor no tiene la Ability '{ability_name}'")
        return self._abilities[ability_name]

    def attends_to(self, task):
        """Realiza una tarea (Task)."""
        return task.perform_as(self)

    def asks(self, question):
        """Formula una pregunta (Question) y espera respuesta."""
        return question.answered_by(self)


# ============================================================
# Abilities - Lo que el Actor PUEDE HACER
# ============================================================

class Ability:
    """Base de todas las Abilities."""
    pass


class UseKubectl(Ability):
    """Ability: ejecutar comandos kubectl contra el cluster Kind."""

    def __init__(self, kubeconfig, namespace):
        self.kubeconfig = kubeconfig
        self.namespace = namespace

    def run(self, cmd, check=True):
        """
        Ejecuta un comando kubectl.
        Retorna (exit_code, stdout, stderr).
        """
        env = os.environ.copy()
        env["KUBECONFIG"] = self.kubeconfig

        # Inyectar namespace por defecto si no viene en cmd
        if "-n" not in cmd and "--namespace" not in cmd and self.namespace:
            cmd = f"{cmd} -n {self.namespace}"

        result = subprocess.run(
            cmd,
            shell=True,
            capture_output=True,
            text=True,
            env=env,
            timeout=30
        )

        if check and result.returncode != 0:
            raise RuntimeError(
                f"kubectl command failed: {cmd}\n"
                f"stderr: {result.stderr}"
            )

        return result.returncode, result.stdout.strip(), result.stderr.strip()


class UseDocker(Ability):
    """Ability: construir y ejecutar contenedores Docker."""

    def build(self, dockerfile_dir, tag):
        """Construye una imagen Docker."""
        result = subprocess.run(
            ["docker", "build", "-t", tag, dockerfile_dir],
            capture_output=True,
            text=True,
            timeout=120
        )
        if result.returncode != 0:
            raise RuntimeError(f"docker build failed: {result.stderr}")
        return result.returncode, result.stdout.strip(), result.stderr.strip()

    def run_container(self, image, container_name, ports=None, env_vars=None, rm=False):
        """Ejecuta un contenedor Docker en background."""
        cmd = ["docker", "run", "-d"]

        if rm:
            cmd.append("--rm")

        if container_name:
            cmd.extend(["--name", container_name])

        if ports:
            for host_port, container_port in ports:
                cmd.extend(["-p", f"{host_port}:{container_port}"])

        if env_vars:
            for key, value in env_vars.items():
                cmd.extend(["-e", f"{key}={value}"])

        cmd.append(image)

        result = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            timeout=30
        )

        if result.returncode != 0:
            raise RuntimeError(f"docker run failed: {result.stderr}")

        return result.stdout.strip()  # container_id

    def run_command(self, image, cmd, rm=True):
        """Ejecuta un comando dentro de un contenedor (foreground)."""
        docker_cmd = ["docker", "run"]
        if rm:
            docker_cmd.append("--rm")
        docker_cmd.append(image)
        docker_cmd.extend(cmd.split())

        result = subprocess.run(
            docker_cmd,
            capture_output=True,
            text=True,
            timeout=30
        )

        return result.returncode, result.stdout.strip(), result.stderr.strip()


class ManifestLoader(Ability):
    """Ability: cargar y aplicar manifiestos YAML/JSON."""

    def __init__(self, base_dir):
        self.base_dir = Path(base_dir)

    def load_manifest(self, path_relative_to_base):
        """Carga un manifiesto YAML/JSON."""
        full_path = self.base_dir / path_relative_to_base
        if not full_path.exists():
            raise FileNotFoundError(f"Manifest not found: {full_path}")

        with open(full_path, "r") as f:
            if full_path.suffix in [".json"]:
                return json.load(f)
            else:  # YAML
                import yaml
                return yaml.safe_load(f)

    def apply_manifest(self, manifest_content):
        """Retorna el contenido del manifiesto (el Actor lo aplicará con kubectl)."""
        return manifest_content


# ============================================================
# Tasks - Lo que el Actor HACE (acciones complejas)
# ============================================================

class Task:
    """Base de todas las Tasks."""

    def perform_as(self, actor):
        raise NotImplementedError


class BuildDockerImage(Task):
    """Construye una imagen Docker."""

    def __init__(self, dockerfile_dir, tag):
        self.dockerfile_dir = dockerfile_dir
        self.tag = tag

    def perform_as(self, actor):
        ability = actor.uses(UseDocker)
        return ability.build(self.dockerfile_dir, self.tag)


class RunContainer(Task):
    """Ejecuta un contenedor Docker."""

    def __init__(self, image, container_name, ports=None, env_vars=None):
        self.image = image
        self.container_name = container_name
        self.ports = ports
        self.env_vars = env_vars

    def perform_as(self, actor):
        ability = actor.uses(UseDocker)
        return ability.run_container(
            self.image,
            self.container_name,
            ports=self.ports,
            env_vars=self.env_vars
        )


class ApplyKubernetesManifest(Task):
    """Aplica un manifiesto en Kubernetes."""

    def __init__(self, manifest_path):
        self.manifest_path = manifest_path

    def perform_as(self, actor):
        ability = actor.uses(UseKubectl)
        # TODO: implementar
        pass


# ============================================================
# Questions - Lo que el Actor PREGUNTA (oráculos)
# ============================================================

class Question:
    """Base de todas las Questions."""

    def answered_by(self, actor):
        raise NotImplementedError


# ============================================================
# Helpers privadas
# ============================================================

def _cleanup_docker_containers():
    """Limpia contenedores con prefijo kcqa-."""
    result = subprocess.run(
        ["docker", "ps", "-a", "--format", "{{.Names}}"],
        capture_output=True,
        text=True,
        timeout=10
    )

    if result.returncode == 0:
        containers = [line for line in result.stdout.split("\n") if line.startswith(DOCKER_PREFIX)]
        if containers:
            subprocess.run(
                ["docker", "rm", "-f"] + containers,
                capture_output=True,
                timeout=30
            )


def _cleanup_docker_images():
    """Limpia imágenes con prefijo kcqa."""
    result = subprocess.run(
        ["docker", "images", "--format", "{{.Repository}}"],
        capture_output=True,
        text=True,
        timeout=10
    )

    if result.returncode == 0:
        images = [line for line in result.stdout.split("\n") if line.startswith(DOCKER_PREFIX)]
        if images:
            subprocess.run(
                ["docker", "rmi", "-f"] + images,
                capture_output=True,
                timeout=30
            )
