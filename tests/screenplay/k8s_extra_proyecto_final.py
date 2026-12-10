"""Tareas, preguntas y defectos propios del Proyecto Final (KubeCafé Express) sobre el chart real del curso."""
from __future__ import annotations

import difflib
import json
import re
import time
from dataclasses import dataclass, field
from pathlib import Path

from .abilities import Command
from .k8s_abilities import UseHelm, UseKubectl
from .tasks import TaskFailed

RELEASE = "kubecafe"
SEGURIDAD_PSS = {
    "allowPrivilegeEscalation": False,
    "capabilities": {"drop": ["ALL"]},
    "runAsNonRoot": True,
    "runAsUser": 10001,
    "seccompProfile": {"type": "RuntimeDefault"},
}


def _quitar_documento(texto: str, fragmento: str) -> str:
    documentos = texto.split("\n---\n")
    resultado, quitado = [], False
    for doc in documentos:
        if fragmento in doc:
            quitado = True
            doc = "\n".join(linea for linea in doc.split("\n") if linea.lstrip().startswith("{{"))
        resultado.append(doc)
    if not quitado:
        raise TaskFailed(f"no hay ningún documento con {fragmento!r}")
    return "\n---\n".join(resultado)


def _reemplazar_una_vez(texto: str, antes: str, despues: str) -> str:
    if texto.count(antes) < 1:
        raise TaskFailed(f"no encuentro {antes!r}")
    return texto.replace(antes, despues, 1)


def _sin_pvc(texto: str) -> str:
    corte = texto.index("  volumeClaimTemplates:")
    texto = texto[:corte]
    return _reemplazar_una_vez(texto, "      volumes:\n", "      volumes:\n        - name: pgdata\n          emptyDir: {}\n")


DEFECTOS = {
    "sin-default-deny": ("templates/networkpolicy.yaml", lambda t: _quitar_documento(t, "-default-deny-all")),
    "sin-allow-caja-to-db": ("templates/networkpolicy.yaml", lambda t: _quitar_documento(t, "-allow-caja-to-db-only")),
    "caja-como-root": ("templates/deployment-caja.yaml", lambda t: _reemplazar_una_vez(t, "runAsUser: 10001", "runAsUser: 0")),
    "sin-pvc": ("templates/statefulset-db.yaml", _sin_pvc),
}


@dataclass
class ReintroducirDefecto:
    """Reescribe una plantilla de la copia del chart con el defecto nombrado y deja el diff en la bitácora."""

    chart: Path
    nombre: str

    def perform_as(self, actor) -> None:
        archivo, transformar = DEFECTOS[self.nombre]
        ruta = self.chart / archivo
        antes = ruta.read_text(encoding="utf-8")
        despues = transformar(antes)
        if despues == antes:
            raise TaskFailed(f"el defecto {self.nombre} no cambió {archivo}")
        ruta.write_text(despues, encoding="utf-8")
        diff = "".join(difflib.unified_diff(antes.splitlines(True), despues.splitlines(True), f"a/{archivo}",
                                            f"b/{archivo}"))
        actor.ability_to(UseKubectl).note(f"MUTANTE {self.nombre}: {archivo}\n{diff}")


@dataclass
class CreateRestrictedNamespace:
    """Crea el namespace con Pod Security Standards restricted (enforce, audit y warn), como pide el Proyecto Final."""

    name: str

    def perform_as(self, actor) -> None:
        kubectl = actor.ability_to(UseKubectl)
        if kubectl.run("create", "ns", self.name).returncode != 0:
            raise TaskFailed(f"no se pudo crear el namespace {self.name}")
        etiquetas = [f"pod-security.kubernetes.io/{modo}=restricted" for modo in ("enforce", "audit", "warn")]
        kubectl.run("label", "ns", self.name, *etiquetas, "--overwrite")


@dataclass
class CreatePlainNamespace:
    name: str

    def perform_as(self, actor) -> None:
        if actor.ability_to(UseKubectl).run("create", "ns", self.name).returncode != 0:
            raise TaskFailed(f"no se pudo crear el namespace {self.name}")


@dataclass
class HelmInstallWait:
    """helm install --wait: el exit code dice si todo el Release llegó a Ready dentro del plazo."""

    chart: Path
    namespace: str
    timeout_s: int = 300
    sets: tuple = ()
    result: Command | None = field(default=None, init=False)

    def perform_as(self, actor) -> None:
        valores = [arg for v in self.sets for arg in ("--set", v)]
        self.result = actor.ability_to(UseHelm).run("install", RELEASE, str(self.chart), "-n", self.namespace,
                                                     "--wait", "--timeout", f"{self.timeout_s}s", *valores)

    @property
    def command(self) -> str:
        valores = "".join(f" --set {v}" for v in self.sets)
        return f"helm install {RELEASE} {self.chart.name} -n {self.namespace} --wait --timeout {self.timeout_s}s{valores}"


@dataclass
class StartPod:
    """Pod efímero que cumple PSS restricted, con las etiquetas dadas, dormido para usarlo con exec."""

    namespace: str
    name: str
    labels: dict
    image: str = "busybox:1.36"
    command: tuple = ("sleep", "900")
    ready_timeout: int = 90

    def perform_as(self, actor) -> None:
        kubectl = actor.ability_to(UseKubectl)
        overrides = {"spec": {"securityContext": {"runAsNonRoot": True, "runAsUser": 10001, "runAsGroup": 10001,
                                                   "seccompProfile": {"type": "RuntimeDefault"}},
                              "containers": [{"name": self.name, "image": self.image,
                                              "command": list(self.command),
                                              "securityContext": {k: v for k, v in SEGURIDAD_PSS.items()
                                                                  if k in ("allowPrivilegeEscalation", "capabilities")}}]}}
        labels = ",".join(f"{k}={v}" for k, v in self.labels.items())
        cmd = kubectl.run("run", self.name, f"--image={self.image}", "-n", self.namespace, "--restart=Never",
                          f"--labels={labels}", f"--overrides={json.dumps(overrides)}")
        if cmd.returncode != 0:
            raise TaskFailed(f"no se pudo crear el pod {self.name}: {cmd.stderr.strip()}")
        kubectl.run("wait", "--for=condition=Ready", f"pod/{self.name}", "-n", self.namespace,
                    f"--timeout={self.ready_timeout}s")


@dataclass
class TryPrivilegedPod:
    """Intenta crear un Pod privilegiado y root; el exit code y el mensaje del API Server son el dato."""

    namespace: str
    name: str = "pod-inseguro"
    result: Command | None = field(default=None, init=False)

    def perform_as(self, actor) -> None:
        overrides = {"spec": {"containers": [{"name": self.name, "image": "busybox:1.36", "command": ["sleep", "30"],
                                              "securityContext": {"privileged": True, "runAsUser": 0}}]}}
        self.result = actor.ability_to(UseKubectl).run("run", self.name, "--image=busybox:1.36", "-n", self.namespace,
                                                       "--restart=Never", f"--overrides={json.dumps(overrides)}")


@dataclass
class ScaleDeployment:
    namespace: str
    name: str
    replicas: int

    def perform_as(self, actor) -> None:
        kubectl = actor.ability_to(UseKubectl)
        kubectl.run("scale", f"deployment/{self.name}", f"--replicas={self.replicas}", "-n", self.namespace)
        kubectl.run("rollout", "status", f"deployment/{self.name}", "-n", self.namespace, "--timeout=120s")
        if self.replicas == 0:
            kubectl.run("wait", "--for=delete", "pod", "-l", f"app={self.name}", "-n", self.namespace,
                        "--timeout=90s")


@dataclass
class DeletePodAndWait:
    """Borra el Pod y espera a que el StatefulSet lo recree y vuelva a Ready."""

    namespace: str
    name: str

    def perform_as(self, actor) -> None:
        kubectl = actor.ability_to(UseKubectl)
        kubectl.run("delete", "pod", self.name, "-n", self.namespace, "--wait=true", "--timeout=60s")
        for _ in range(30):
            if kubectl.run("get", "pod", self.name, "-n", self.namespace).returncode == 0:
                break
            time.sleep(2)
        kubectl.run("wait", "--for=condition=Ready", f"pod/{self.name}", "-n", self.namespace, "--timeout=150s")


@dataclass
class HttpFromPod:
    """curl desde un Pod cliente; devuelve (código HTTP, cuerpo). Código "000" si no hubo respuesta."""

    namespace: str
    pod: str
    url: str
    method: str = "GET"
    body: str | None = None
    timeout: int = 10

    def answered_by(self, actor) -> tuple[str, str]:
        cuerpo_http = ["-H", "Content-Type: application/json", "-d", self.body] if self.body is not None else []
        args = ["exec", "-n", self.namespace, self.pod, "--", "curl", "-sS", "--max-time", str(self.timeout),
                "-X", self.method, *cuerpo_http, "-w", "\n%{http_code}", self.url]
        cmd = actor.ability_to(UseKubectl).run(*args)
        cuerpo, _, codigo = cmd.stdout.rpartition("\n")
        return (codigo.strip() or "000"), cuerpo

    @property
    def command(self) -> str:
        return f"kubectl exec -n {self.namespace} {self.pod} -- curl -X {self.method} {self.url}"


@dataclass
class TcpConnects:
    """nc -z con plazo desde un Pod; True solo si la conexión TCP se abrió."""

    namespace: str
    pod: str
    host: str
    port: int
    timeout: int = 4

    def answered_by(self, actor) -> bool:
        cmd = actor.ability_to(UseKubectl).run("exec", "-n", self.namespace, self.pod, "--", "nc", "-zv", "-w",
                                               str(self.timeout), self.host, str(self.port))
        return cmd.returncode == 0

    @property
    def command(self) -> str:
        return f"kubectl exec -n {self.namespace} {self.pod} -- nc -zv -w {self.timeout} {self.host} {self.port}"


@dataclass
class Orders:
    """GET /api/orders por el Mostrador, reintentando hasta que haya JSON; [] si nunca respondió 200."""

    namespace: str
    pod: str
    intentos: int = 1
    espera: int = 3

    def answered_by(self, actor) -> list[dict]:
        for _ in range(self.intentos):
            codigo, cuerpo = HttpFromPod(self.namespace, self.pod, "http://kubecafe-mostrador/api/orders").answered_by(actor)
            if codigo == "200":
                return json.loads(cuerpo)["orders"]
            time.sleep(self.espera)
        return []


@dataclass
class WaitOrdersDone:
    """Espera (hasta timeout) a que haya `total` pedidos y todos estén 'listo'; devuelve la última lista vista."""

    namespace: str
    pod: str
    total: int
    timeout: int = 150
    orders: list = field(default_factory=list, init=False)

    def perform_as(self, actor) -> None:
        limite = time.monotonic() + self.timeout
        while time.monotonic() < limite:
            self.orders = Orders(self.namespace, self.pod).answered_by(actor)
            if len(self.orders) == self.total and all(o["status"] == "listo" for o in self.orders):
                return
            time.sleep(4)


@dataclass
class BaristaClaims:
    """Ids de pedido que cada Barista dice haber preparado, leídos de los logs de todos los Pods barista."""

    namespace: str

    def answered_by(self, actor) -> list[int]:
        cmd = actor.ability_to(UseKubectl).run("logs", "-n", self.namespace, "-l", "app=kubecafe-barista",
                                               "--tail=-1", "--prefix=false", "--max-log-requests=10")
        return [int(i) for i in re.findall(r"Preparando pedido #(\d+)", cmd.stdout)]


@dataclass
class ReleasePodUsers:
    """runAsUser de cada Pod del Release, como lo guarda el API Server: lista de (pod, uid)."""

    namespace: str

    def answered_by(self, actor) -> list[tuple[str, str]]:
        cmd = actor.ability_to(UseKubectl).run(
            "get", "pods", "-n", self.namespace, "-l", f"release={RELEASE}", "-o",
            r'jsonpath={range .items[*]}{.metadata.name}={.spec.securityContext.runAsUser}{"\n"}{end}')
        return [tuple(linea.split("=", 1)) for linea in cmd.stdout.split() if "=" in linea]


@dataclass
class WaitListening:
    """Espera a que un Pod escuche en su propio puerto (para que 'rechazado' nunca se confunda con 'aún no arranca')."""

    namespace: str
    pod: str
    port: int
    listening: bool = field(default=False, init=False)

    def perform_as(self, actor) -> None:
        for _ in range(15):
            self.listening = TcpConnects(self.namespace, self.pod, "127.0.0.1", self.port, 2).answered_by(actor)
            if self.listening:
                return
            time.sleep(2)


GATEWAY_YAML = """apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: {nombre}
spec:
  gatewayClassName: cilium
  listeners:
    - name: http
      protocol: HTTP
      port: 80
      allowedRoutes:
        namespaces:
          from: Same
"""
PROMETHEUS_TARGETS = ("/api/v1/namespaces/monitoring/services/monitoring-kube-prometheus-prometheus:http-web"
                      "/proxy/api/v1/targets?state=active")


@dataclass
class CreateGateway:
    """Gateway de Cilium en el namespace del Release (el chart solo enlaza su HTTPRoute a él)."""

    namespace: str
    name: str
    tmp: Path

    def perform_as(self, actor) -> None:
        archivo = self.tmp / "gateway.yaml"
        archivo.write_text(GATEWAY_YAML.format(nombre=self.name), encoding="utf-8")
        cmd = actor.ability_to(UseKubectl).run("apply", "-n", self.namespace, "-f", str(archivo))
        if cmd.returncode != 0:
            raise TaskFailed(f"no se pudo crear el Gateway {self.name}")


@dataclass
class BurnCpu:
    """Carga sintética de CPU dentro del Barista (bucle de Python acotado por timeout) para que el HPA la mida."""

    namespace: str
    segundos: int = 400

    def perform_as(self, actor) -> None:
        actor.ability_to(UseKubectl).run(
            "exec", "-n", self.namespace, "deploy/kubecafe-barista", "--", "sh", "-c",
            f"timeout {self.segundos} python -c 'while True: pass' >/dev/null 2>&1 &")


@dataclass
class WaitBaristaScaled:
    """Espera (hasta timeout) a que el Deployment del Barista pida más de una réplica; guarda la última lectura."""

    namespace: str
    timeout: int = 240
    replicas: int = field(default=1, init=False)

    def perform_as(self, actor) -> None:
        kubectl = actor.ability_to(UseKubectl)
        limite = time.monotonic() + self.timeout
        while time.monotonic() < limite:
            salida = kubectl.run("get", "deploy", "kubecafe-barista", "-n", self.namespace, "-o",
                                 "jsonpath={.spec.replicas}").stdout.strip()
            self.replicas = int(salida or 1)
            if self.replicas > 1:
                return
            time.sleep(10)


@dataclass
class HpaExists:
    namespace: str

    def answered_by(self, actor) -> bool:
        return actor.ability_to(UseKubectl).run("get", "hpa", "kubecafe-barista-hpa", "-n",
                                                 self.namespace).returncode == 0


@dataclass
class PrometheusTarget:
    """Salud ('up', 'down' o '' si no existe) del target serviceMonitor/<ns>/kubecafe-caja-monitor/0 en Prometheus."""

    namespace: str
    espera: int = 0

    def answered_by(self, actor) -> str:
        limite = time.monotonic() + self.espera
        salud = ""
        while True:
            cmd = actor.ability_to(UseKubectl).run("get", "--raw", PROMETHEUS_TARGETS, hide_stdout=True)
            if cmd.returncode == 0:
                activos = json.loads(cmd.stdout)["data"]["activeTargets"]
                pool = f"serviceMonitor/{self.namespace}/{RELEASE}-caja-monitor/0"
                salud = next((t["health"] for t in activos if t.get("scrapePool") == pool), "")
            if salud == "up" or time.monotonic() >= limite:
                return salud
            time.sleep(10)


@dataclass
class GatewayHttp:
    """GET por la dirección del Gateway desde un Pod externo, reintentando hasta que responda 200 o venza el plazo."""

    namespace: str
    gateway: str
    pod_namespace: str
    pod: str
    espera: int = 150
    codigo: str = field(default="000", init=False)

    def answered_by(self, actor) -> str:
        kubectl = actor.ability_to(UseKubectl)
        limite = time.monotonic() + self.espera
        while True:
            direccion = kubectl.run("get", "gateway", self.gateway, "-n", self.namespace, "-o",
                                    "jsonpath={.status.addresses[0].value}").stdout.strip()
            if direccion:
                self.codigo, _ = HttpFromPod(self.pod_namespace, self.pod, f"http://{direccion}/", timeout=5).answered_by(actor)
            if self.codigo == "200" or time.monotonic() >= limite:
                return self.codigo
            time.sleep(8)
