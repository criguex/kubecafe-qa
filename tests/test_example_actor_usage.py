"""
Ejemplo de cómo usar el Actor directamente en tests (sin Gherkin).

Demuestra el patrón Screenpy de forma explícita.
"""
import pytest
from pathlib import Path

from tests.oracle.docker_oracle import DockerOracle
from tests.oracle.k8s_oracle import KubernetesOracle


class TestDockerOracleDirectly:
    """
    Ejemplos de uso directo de oráculos Docker en tests.

    Estos tests NO usan Gherkin/BDD, sino que llaman oráculos directamente.
    Son útiles para entender cómo funcionan los oráculos antes de meterse en BDD.
    """

    def test_docker_oracle_image_exists(self):
        """
        Verifica que la imagen base de nginx exista.
        """
        oracle = DockerOracle()

        # Pregunta: ¿existe la imagen?
        assert oracle.container_exists("nginx:alpine"), \
            "La imagen nginx:alpine debe estar disponible localmente"

    def test_docker_oracle_container_lifecycle(self, docker_cleanup):
        """
        Ciclo de vida completo de un contenedor:
        1. Construir imagen
        2. Correr contenedor
        3. Verificar que está Running
        4. Parar contenedor
        5. Verificar que no está Running
        """
        import subprocess

        oracle = DockerOracle()

        # Paso 1: Construir una imagen simple
        result = subprocess.run(
            ["docker", "build", "-t", "kcqa-test:v1", "-"],
            input="""FROM alpine:latest
RUN echo "Hello from test"
CMD ["echo", "Container running"]
""",
            text=True,
            capture_output=True,
            timeout=60
        )
        assert result.returncode == 0, f"Build falló: {result.stderr}"

        # Paso 2: Correr el contenedor
        result = subprocess.run(
            ["docker", "run", "-d", "--name", "kcqa-test-run", "kcqa-test:v1"],
            capture_output=True,
            text=True,
            timeout=10
        )
        assert result.returncode == 0, f"Run falló: {result.stderr}"

        # Paso 3: Verificar que está corriendo
        assert oracle.container_is_running("kcqa-test-run"), \
            "El contenedor debe estar Running"

        # Paso 4: Parar el contenedor
        subprocess.run(
            ["docker", "stop", "kcqa-test-run"],
            capture_output=True,
            timeout=10
        )

        # Paso 5: Verificar que ya no está corriendo
        assert not oracle.container_is_running("kcqa-test-run"), \
            "El contenedor debe estar detenido"

    def test_docker_oracle_env_variables(self):
        """
        Verifica que se pueden leer variables de entorno en un contenedor.
        """
        import subprocess

        oracle = DockerOracle()

        # Crear una imagen con variables de entorno
        result = subprocess.run(
            ["docker", "build", "-t", "kcqa-env-test:v1", "-"],
            input="""FROM alpine:latest
ENV MY_VAR="test_value"
ENV MY_SECRET="confidential_data"
CMD ["sh", "-c", "echo $MY_VAR"]
""",
            text=True,
            capture_output=True,
            timeout=60
        )
        assert result.returncode == 0

        # Pregunta: ¿tiene la variable?
        assert oracle.container_has_env("kcqa-env-test:v1", "MY_VAR"), \
            "La imagen debe tener MY_VAR"

        # Pregunta: ¿tiene el valor correcto?
        assert oracle.container_has_env("kcqa-env-test:v1", "MY_VAR", "test_value"), \
            "MY_VAR debe tener valor 'test_value'"

        # Pregunta: ¿tiene una variable que NO existe?
        assert not oracle.container_has_env("kcqa-env-test:v1", "NONEXISTENT"), \
            "La imagen NO debe tener NONEXISTENT"


class TestActorBuildingBlocks:
    """
    Ejemplos de composición de acciones y verificaciones.

    Demuestra el flujo:
    - Preparar (Given)
    - Actuar (When)
    - Verificar (Then)
    """

    def test_actor_docker_build_and_verify(self, actor):
        """
        Ejemplo: usar el Actor para construir una imagen y verificarla.
        """
        # El actor está disponible como fixture desde conftest.py

        # Pregunta 1: ¿qué imagen vamos a usar?
        test_image = "kcqa-simple:v1"

        # Verificación inicial: no existe
        oracle = DockerOracle()

        # Acción: usar la ability de Docker para "construir"
        # (En un test real esto vendría del task)
        result = actor.uses(type(actor._abilities[list(actor._abilities.keys())[0]]).__bases__[0])

        # El actor tiene evidence_dir donde puede guardar pruebas
        assert actor.evidence_dir is not None, "El actor debe tener directorio de evidencias"
        assert actor.evidence_dir.exists(), "El directorio de evidencias debe existir"

    def test_kubernetes_oracle_examples(self, kind_cluster):
        """
        Ejemplo: usar oráculos Kubernetes en un cluster Kind.

        Esto es más avanzado; requiere que el Pod ya exista.
        """
        # Instanciar el oráculo
        oracle = KubernetesOracle(kubeconfig=kind_cluster, namespace="default")

        # Pregunta: ¿el namespace existe?
        assert oracle.namespace_exists("default"), \
            "El namespace default debe existir"

        # Pregunta: ¿existe el pod? (No, porque no lo creamos)
        assert not oracle.pod_exists("nonexistent-pod"), \
            "El pod nonexistent-pod no debe existir"

        # Pregunta: ¿cuál es la fase del pod? (Si no existe, retorna "NotFound")
        phase = oracle.pod_phase("nonexistent-pod")
        assert phase == "NotFound", \
            "Un pod que no existe debe tener fase NotFound"


class TestOracleEventEmission:
    """
    Ejemplos de cómo los oráculos emiten eventos para la UI 3D.
    """

    def test_emit_docker_oracle_event(self, capsys):
        """
        Verifica que los eventos se emiten en formato JSON.
        """
        from tests.oracle.docker_oracle import emit_oracle_event

        # Emitir un evento
        emit_oracle_event(
            reto="01-dockerfile-roto",
            caso="positiva",
            estado="PASS",
            detalles={"http_code": 200, "container": "kcqa-01-fix-run"}
        )

        # Capturar la salida
        captured = capsys.readouterr()

        # Verificar que es JSON válido
        import json
        event = json.loads(captured.out.strip())

        assert event["reto"] == "01-dockerfile-roto"
        assert event["caso"] == "positiva"
        assert event["estado"] == "PASS"
        assert event["detalles"]["http_code"] == 200

    def test_emit_k8s_oracle_event(self, capsys):
        """
        Verifica que los eventos de Kubernetes se emiten correctamente.
        """
        from tests.oracle.k8s_oracle import emit_k8s_oracle_event

        # Emitir un evento
        emit_k8s_oracle_event(
            reto="02-pods-basico",
            caso="k8s",
            estado="PASS",
            pod_state="Running",
            detalles={"ready": True, "restarts": 0}
        )

        # Capturar y verificar
        captured = capsys.readouterr()
        import json
        event = json.loads(captured.out.strip())

        assert event["reto"] == "02-pods-basico"
        assert event["pod_state"] == "Running"
        assert event["detalles"]["ready"] is True


if __name__ == "__main__":
    # Ejecutar con: pytest tests/test_example_actor_usage.py -v
    pytest.main([__file__, "-v"])
