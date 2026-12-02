"""
Oráculos Kubernetes para kubecafe-qa.

Los oráculos consultan la verdad (kubectl describe, kubectl logs, etc).
No suponen; preguntan siempre al cluster.

Emiten eventos para integración con la UI 3D de Kubernetes.
"""
import json
import subprocess
import os
from typing import Optional


class KubernetesOracle:
    """
    Consulta el estado real de recursos en el cluster Kind.
    Cada método retorna True/False o un dato verificable.
    """

    def __init__(self, kubeconfig: str, namespace: str):
        self.kubeconfig = kubeconfig
        self.namespace = namespace
        self.env = os.environ.copy()
        self.env["KUBECONFIG"] = kubeconfig

    def _run_kubectl(self, cmd: str, check=False):
        """
        Ejecuta un comando kubectl con el kubeconfig configurado.

        Args:
            cmd: comando completo (sin 'kubectl' al inicio)
            check: si True, levanta excepción si falla

        Returns:
            (exit_code, stdout, stderr)
        """
        full_cmd = f"kubectl {cmd}"
        result = subprocess.run(
            full_cmd,
            shell=True,
            capture_output=True,
            text=True,
            env=self.env,
            timeout=30
        )

        if check and result.returncode != 0:
            raise RuntimeError(f"kubectl failed: {full_cmd}\n{result.stderr}")

        return result.returncode, result.stdout.strip(), result.stderr.strip()

    def pod_exists(self, pod_name: str) -> bool:
        """
        Verifica si un Pod existe en el namespace.

        Args:
            pod_name: nombre del Pod

        Returns:
            bool: True si existe
        """
        rc, _, _ = self._run_kubectl(
            f"get pod {pod_name} -n {self.namespace}",
            check=False
        )
        return rc == 0

    def pod_phase(self, pod_name: str) -> str:
        """
        Obtiene la fase actual de un Pod.

        Las fases típicas son:
        - Pending: esperando recursos
        - Running: corriendo
        - Succeeded: completado exitosamente
        - Failed: falló
        - Unknown: estado desconocido
        - CrashLoopBackOff: crash repetido (visto en .status.reason)
        - ImagePullBackOff: no puede descargar imagen
        - CreateContainerConfigError: manifiesto inválido

        Args:
            pod_name: nombre del Pod

        Returns:
            str: fase del Pod o "NotFound" si no existe
        """
        rc, stdout, _ = self._run_kubectl(
            f"get pod {pod_name} -n {self.namespace} -o jsonpath='{{.status.phase}}'",
            check=False
        )

        if rc != 0:
            return "NotFound"

        return stdout or "Unknown"

    def pod_restarts(self, pod_name: str) -> int:
        """
        Cuenta cuántas veces se ha reiniciado el contenedor del Pod.

        Args:
            pod_name: nombre del Pod

        Returns:
            int: número de reinicios (0 si el Pod no existe o no tiene contenedores)
        """
        rc, stdout, _ = self._run_kubectl(
            f"get pod {pod_name} -n {self.namespace} -o jsonpath='{{.status.containerStatuses[0].restartCount}}'",
            check=False
        )

        if rc != 0 or not stdout:
            return 0

        try:
            return int(stdout)
        except ValueError:
            return 0

    def pod_ready(self, pod_name: str) -> bool:
        """
        Verifica si el Pod está Ready (1/1 contenedores listos).

        Args:
            pod_name: nombre del Pod

        Returns:
            bool: True si el Pod está en Ready condition con status True
        """
        rc, stdout, _ = self._run_kubectl(
            f"get pod {pod_name} -n {self.namespace} -o jsonpath='{{.status.conditions[?(@.type==\"Ready\")].status}}'",
            check=False
        )

        if rc != 0:
            return False

        return stdout.strip().lower() == "true"

    def service_has_endpoints(self, service_name: str) -> bool:
        """
        Verifica si un Service tiene Endpoints (es decir, hay Pods seleccionados).

        Args:
            service_name: nombre del Service

        Returns:
            bool: True si el Service tiene al menos un Endpoint
        """
        rc, stdout, _ = self._run_kubectl(
            f"get endpoints {service_name} -n {self.namespace} -o jsonpath='{{.subsets[0].addresses[0].ip}}'",
            check=False
        )

        if rc != 0:
            return False

        return bool(stdout.strip())

    def pod_logs(self, pod_name: str) -> str:
        """
        Obtiene los logs del contenedor principal del Pod.

        Args:
            pod_name: nombre del Pod

        Returns:
            str: contenido de los logs, o cadena vacía si no hay logs
        """
        rc, stdout, _ = self._run_kubectl(
            f"logs {pod_name} -n {self.namespace}",
            check=False
        )

        if rc != 0:
            return ""

        return stdout

    def exec_in_pod(self, pod_name: str, cmd: str) -> tuple:
        """
        Ejecuta un comando adentro del Pod.

        Args:
            pod_name: nombre del Pod
            cmd: comando a ejecutar (ej: "id -u")

        Returns:
            (exit_code, stdout, stderr)
        """
        rc, stdout, stderr = self._run_kubectl(
            f"exec {pod_name} -n {self.namespace} -- {cmd}",
            check=False
        )

        return rc, stdout, stderr

    def pod_cpu_usage(self, pod_name: str) -> Optional[str]:
        """
        Obtiene el uso actual de CPU del Pod (requiere metrics-server).

        Args:
            pod_name: nombre del Pod

        Returns:
            str: uso de CPU (ej: "100m"), o None si no hay datos
        """
        rc, stdout, _ = self._run_kubectl(
            f"top pod {pod_name} -n {self.namespace} --no-headers",
            check=False
        )

        if rc != 0:
            return None

        # Formato: POD_NAME   CPU(cores)   MEMORY(bytes)
        parts = stdout.split()
        return parts[1] if len(parts) >= 2 else None

    def pod_memory_usage(self, pod_name: str) -> Optional[str]:
        """
        Obtiene el uso actual de memoria del Pod (requiere metrics-server).

        Args:
            pod_name: nombre del Pod

        Returns:
            str: uso de memoria (ej: "128Mi"), o None si no hay datos
        """
        rc, stdout, _ = self._run_kubectl(
            f"top pod {pod_name} -n {self.namespace} --no-headers",
            check=False
        )

        if rc != 0:
            return None

        # Formato: POD_NAME   CPU(cores)   MEMORY(bytes)
        parts = stdout.split()
        return parts[2] if len(parts) >= 3 else None

    def pod_condition_reason(self, pod_name: str, condition_type: str = "Ready") -> Optional[str]:
        """
        Obtiene el reason de una condición del Pod.

        Útil para diagnosticar CrashLoopBackOff, ImagePullBackOff, etc.

        Args:
            pod_name: nombre del Pod
            condition_type: tipo de condición ("Ready", "Initialized", etc)

        Returns:
            str: reason de la condición, o None si no existe
        """
        rc, stdout, _ = self._run_kubectl(
            f"get pod {pod_name} -n {self.namespace} -o jsonpath='{{.status.conditions[?(@.type==\"{condition_type}\")].reason}}'",
            check=False
        )

        if rc != 0:
            return None

        return stdout.strip() or None

    def pod_image_pull_error(self, pod_name: str) -> bool:
        """
        Verifica si el Pod falló en descargar la imagen (ImagePullBackOff).

        Args:
            pod_name: nombre del Pod

        Returns:
            bool: True si hay error de image pull
        """
        reason = self.pod_condition_reason(pod_name, "Ready")
        return reason == "ImagePullBackOff" if reason else False

    def pod_crash_loop(self, pod_name: str) -> bool:
        """
        Verifica si el Pod está en crash loop.

        Args:
            pod_name: nombre del Pod

        Returns:
            bool: True si está en CrashLoopBackOff
        """
        reason = self.pod_condition_reason(pod_name, "Ready")
        return reason == "CrashLoopBackOff" if reason else False

    def deployment_replicas_ready(self, deployment_name: str) -> bool:
        """
        Verifica si todos los replicas del Deployment están Ready.

        Args:
            deployment_name: nombre del Deployment

        Returns:
            bool: True si ready replicas == desired replicas
        """
        rc, stdout, _ = self._run_kubectl(
            f"get deployment {deployment_name} -n {self.namespace} -o jsonpath='{{.status.replicas}} {{.status.readyReplicas}}'",
            check=False
        )

        if rc != 0:
            return False

        parts = stdout.split()
        if len(parts) < 2:
            return False

        return parts[0] == parts[1]

    def namespace_exists(self, namespace_name: str) -> bool:
        """
        Verifica si un namespace existe.

        Args:
            namespace_name: nombre del namespace

        Returns:
            bool: True si existe
        """
        rc, _, _ = self._run_kubectl(
            f"get namespace {namespace_name}",
            check=False
        )
        return rc == 0


# ============================================================
# Eventos para UI 3D
# ============================================================

def emit_k8s_oracle_event(reto, caso, estado, pod_state=None, detalles=None):
    """
    Emite un evento que la UI 3D puede consumir.

    Formato: {"reto": "01", "caso": "k8s", "estado": "PASS", "pod_state": "Running", ...}

    Args:
        reto: nombre del reto (ej: "01-dockerfile-roto")
        caso: "k8s", "deployment", "service", etc
        estado: "PASS", "FAIL", "SKIPPED"
        pod_state: "Running", "Pending", "CrashLoopBackOff", etc (optional)
        detalles: dict opcional con más información
    """
    event = {
        "reto": reto,
        "caso": caso,
        "estado": estado,
        "pod_state": pod_state,
        "detalles": detalles or {}
    }
    print(json.dumps(event, ensure_ascii=False))
