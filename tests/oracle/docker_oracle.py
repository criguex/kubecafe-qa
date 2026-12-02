"""
Oráculos Docker para kubecafe-qa.

Los oráculos consultan la verdad (docker inspect, docker run, etc).
No suponen; preguntan siempre al sistema.

Emiten eventos para integración con la UI 3D de Kubernetes.
"""
import json
import subprocess
from pathlib import Path


class DockerOracle:
    """
    Consulta el estado real de contenedores Docker.
    Cada método retorna True/False o un dato verificable.
    """

    @staticmethod
    def container_exists(image_or_id):
        """
        Verifica si un contenedor o imagen existe.

        Args:
            image_or_id: nombre de imagen o ID de contenedor

        Returns:
            bool: True si existe, False en caso contrario
        """
        result = subprocess.run(
            ["docker", "inspect", image_or_id],
            capture_output=True,
            timeout=5
        )
        return result.returncode == 0

    @staticmethod
    def container_is_running(container_id):
        """
        Verifica si un contenedor está corriendo ahora mismo.

        Args:
            container_id: ID o nombre del contenedor

        Returns:
            bool: True si State.Running == true, False en caso contrario
        """
        result = subprocess.run(
            ["docker", "inspect", "-f", "{{.State.Running}}", container_id],
            capture_output=True,
            text=True,
            timeout=5
        )

        if result.returncode != 0:
            return False

        return result.stdout.strip().lower() == "true"

    @staticmethod
    def container_pid_is_one(container_id):
        """
        Verifica si el proceso principal corre como UID 1 (no root).

        Usa 'id -u' adentro del contenedor para verificar.

        Args:
            container_id: ID o nombre del contenedor

        Returns:
            bool: True si el UID es distinto de 0, False si es root (0)
        """
        try:
            result = subprocess.run(
                ["docker", "run", "--rm", container_id, "id", "-u"],
                capture_output=True,
                text=True,
                timeout=10
            )

            if result.returncode != 0:
                return False

            uid = result.stdout.strip()
            return uid != "0"
        except Exception:
            return False

    @staticmethod
    def container_has_env(container_id, key, value=None):
        """
        Verifica si un contenedor tiene una variable de entorno.

        Si value es None, solo verifica que la key exista.
        Si value es una cadena, verifica que sea exactamente ese valor.

        Args:
            container_id: ID o nombre del contenedor
            key: nombre de la variable (ej: "APP_SECRET_TOKEN")
            value: valor esperado (optional)

        Returns:
            bool: True si la variable existe (y coincide si value se especifica)
        """
        try:
            result = subprocess.run(
                ["docker", "run", "--rm", container_id, "printenv", key],
                capture_output=True,
                text=True,
                timeout=10
            )

            if result.returncode != 0:
                return False

            env_value = result.stdout.strip()

            if value is None:
                return len(env_value) > 0

            return env_value == value
        except Exception:
            return False

    @staticmethod
    def container_port_accessible(port, timeout=3):
        """
        Verifica si un puerto del host es accesible HTTP.

        Realiza un curl a http://localhost:{port}

        Args:
            port: número de puerto en el host (ej: 18001)
            timeout: segundos a esperar (default 3)

        Returns:
            int: código HTTP (200, 404, 000=sin respuesta, etc)
        """
        try:
            result = subprocess.run(
                [
                    "curl", "-sS", "-o", "/dev/null", "-w", "%{http_code}",
                    f"--max-time", str(timeout),
                    f"http://localhost:{port}"
                ],
                capture_output=True,
                text=True,
                timeout=timeout + 2
            )

            return int(result.stdout.strip()) if result.stdout.strip().isdigit() else 0
        except Exception:
            return 0

    @staticmethod
    def get_container_logs(container_id):
        """
        Obtiene los logs de un contenedor.

        Args:
            container_id: ID o nombre del contenedor

        Returns:
            str: contenido de los logs, o cadena vacía si no hay logs
        """
        result = subprocess.run(
            ["docker", "logs", container_id],
            capture_output=True,
            text=True,
            timeout=10
        )

        if result.returncode != 0:
            return ""

        return result.stdout.strip()

    @staticmethod
    def get_container_exit_code(container_id):
        """
        Obtiene el exit code del último comando ejecutado en el contenedor.

        Args:
            container_id: ID o nombre del contenedor

        Returns:
            int: código de salida, o -1 si el contenedor no existe
        """
        result = subprocess.run(
            ["docker", "inspect", "-f", "{{.State.ExitCode}}", container_id],
            capture_output=True,
            text=True,
            timeout=5
        )

        if result.returncode != 0:
            return -1

        try:
            return int(result.stdout.strip())
        except ValueError:
            return -1

    @staticmethod
    def image_digest(image):
        """
        Obtiene el SHA256 digest de una imagen.

        Usa 'docker inspect --format {{.Id}}'

        Args:
            image: nombre o ID de la imagen

        Returns:
            str: digest completo, o "sin-digest" si no existe
        """
        result = subprocess.run(
            ["docker", "inspect", "--format", "{{.Id}}", image],
            capture_output=True,
            text=True,
            timeout=5
        )

        if result.returncode != 0:
            return "sin-digest"

        return result.stdout.strip()


# ============================================================
# Eventos para UI 3D
# ============================================================

def emit_oracle_event(reto, caso, estado, detalles=None):
    """
    Emite un evento que la UI 3D puede consumir para actualizar animaciones.

    Formato: {"reto": "01", "caso": "negativa", "estado": "PASS", ...}

    Los eventos se escriben a stdout en JSON NDJSON para que la UI pueda suscribirse.

    Args:
        reto: nombre del reto (ej: "01-dockerfile-roto")
        caso: "negativa", "positiva" o "mutante"
        estado: "PASS", "FAIL" o "SKIPPED"
        detalles: dict opcional con más información
    """
    event = {
        "reto": reto,
        "caso": caso,
        "estado": estado,
        "detalles": detalles or {}
    }
    print(json.dumps(event, ensure_ascii=False))
