"""Preguntas sobre el estado real del clúster: todo lo que miden los arneses de las semanas 01-06."""
from __future__ import annotations

from dataclasses import dataclass

from .abilities import Command
from .k8s_abilities import UseKubectl


@dataclass
class JsonPath:
    """Escotilla genérica: kubectl get <kind> <name> [-n ns] -o jsonpath=<expr>; devuelve "default" si falla."""

    kind: str
    name: str
    expr: str
    namespace: str | None = None
    default: str = ""

    def answered_by(self, actor) -> str:
        args = ["get", self.kind, self.name]
        if self.namespace:
            args += ["-n", self.namespace]
        args += ["-o", f"jsonpath={{{self.expr}}}"]
        cmd = actor.ability_to(UseKubectl).run(*args)
        return cmd.stdout.strip() if cmd.returncode == 0 else self.default

    @property
    def command(self) -> str:
        ns = f" -n {self.namespace}" if self.namespace else ""
        return f"kubectl get {self.kind} {self.name}{ns} -o jsonpath='{{{self.expr}}}'"


@dataclass
class PodPhase:
    """status.phase del Pod; "sin-pod" si todavía no existe, como el arnés bash. También deja 'get pod -o wide' en la bitácora."""

    namespace: str
    pod: str

    def answered_by(self, actor) -> str:
        fase = JsonPath("pod", self.pod, ".status.phase", namespace=self.namespace,
                        default="sin-pod").answered_by(actor)
        actor.ability_to(UseKubectl).run("get", "pod", self.pod, "-n", self.namespace, "-o", "wide")
        return fase

    @property
    def command(self) -> str:
        return f"kubectl get pod {self.pod} -n {self.namespace} -o jsonpath='{{.status.phase}}'"


@dataclass
class PodReady:
    """status.containerStatuses[i].ready ("" si todavía no hay containerStatuses)."""

    namespace: str
    pod: str
    container: int = 0

    def answered_by(self, actor) -> str:
        expr = f".status.containerStatuses[{self.container}].ready"
        return JsonPath("pod", self.pod, expr, namespace=self.namespace).answered_by(actor)

    @property
    def command(self) -> str:
        return (f"kubectl get pod {self.pod} -n {self.namespace} -o jsonpath="
                f"'{{.status.containerStatuses[{self.container}].ready}}'")


@dataclass
class PodRestartCount:
    """status.containerStatuses[i].restartCount."""

    namespace: str
    pod: str
    container: int = 0

    def answered_by(self, actor) -> str:
        expr = f".status.containerStatuses[{self.container}].restartCount"
        return JsonPath("pod", self.pod, expr, namespace=self.namespace).answered_by(actor)

    @property
    def command(self) -> str:
        return (f"kubectl get pod {self.pod} -n {self.namespace} -o jsonpath="
                f"'{{.status.containerStatuses[{self.container}].restartCount}}'")


@dataclass
class PodWaitingReason:
    """status.containerStatuses[i].state.waiting.reason (p. ej. CreateContainerConfigError, ImagePullBackOff)."""

    namespace: str
    pod: str
    container: int = 0

    def answered_by(self, actor) -> str:
        expr = f".status.containerStatuses[{self.container}].state.waiting.reason"
        return JsonPath("pod", self.pod, expr, namespace=self.namespace).answered_by(actor)

    @property
    def command(self) -> str:
        return (f"kubectl get pod {self.pod} -n {self.namespace} -o jsonpath="
                f"'{{.status.containerStatuses[{self.container}].state.waiting.reason}}'")


@dataclass
class PodTerminatedReason:
    """status.containerStatuses[i].lastState.terminated.reason (p. ej. OOMKilled)."""

    namespace: str
    pod: str
    container: int = 0

    def answered_by(self, actor) -> str:
        expr = f".status.containerStatuses[{self.container}].lastState.terminated.reason"
        return JsonPath("pod", self.pod, expr, namespace=self.namespace).answered_by(actor)

    @property
    def command(self) -> str:
        return (f"kubectl get pod {self.pod} -n {self.namespace} -o jsonpath="
                f"'{{.status.containerStatuses[{self.container}].lastState.terminated.reason}}'")


@dataclass
class PodIP:
    """status.podIP."""

    namespace: str
    pod: str

    def answered_by(self, actor) -> str:
        return JsonPath("pod", self.pod, ".status.podIP", namespace=self.namespace).answered_by(actor)

    @property
    def command(self) -> str:
        return f"kubectl get pod {self.pod} -n {self.namespace} -o jsonpath='{{.status.podIP}}'"


@dataclass
class SchedulingEvents:
    """kubectl get events del Pod (diagnóstico de scheduling; no es una aserción booleana)."""

    namespace: str
    pod: str

    def answered_by(self, actor) -> str:
        cmd = actor.ability_to(UseKubectl).run("get", "events", "-n", self.namespace,
                                               f"--field-selector=involvedObject.name={self.pod}",
                                               "--sort-by=.lastTimestamp")
        return cmd.stdout.strip()

    @property
    def command(self) -> str:
        return (f"kubectl get events -n {self.namespace} "
                f"--field-selector=involvedObject.name={self.pod} --sort-by=.lastTimestamp")


@dataclass
class EndpointsSubsets:
    """.subsets de un Endpoints; vacío si el Service no tiene backends (selector roto)."""

    namespace: str
    service: str

    def answered_by(self, actor) -> str:
        return JsonPath("endpoints", self.service, ".subsets", namespace=self.namespace).answered_by(actor)

    @property
    def command(self) -> str:
        return f"kubectl get endpoints {self.service} -n {self.namespace} -o jsonpath='{{.subsets}}'"


@dataclass
class ExecInPod:
    """kubectl exec -n ns pod -- <comando>; devuelve el Command completo (stdout/stderr/exit), no solo un valor."""

    namespace: str
    pod: str
    command_args: tuple[str, ...]

    def answered_by(self, actor) -> Command:
        return actor.ability_to(UseKubectl).run("exec", "-n", self.namespace, self.pod, "--", *self.command_args)

    @property
    def command(self) -> str:
        return f"kubectl exec -n {self.namespace} {self.pod} -- {' '.join(self.command_args)}"


@dataclass
class HttpStatusFromPod:
    """Código HTTP visto por curl desde un pod cliente ya corriendo (ver tasks.RunClientPod); "000" si no responde."""

    namespace: str
    pod: str
    url: str
    timeout: int = 5

    def answered_by(self, actor) -> str:
        cmd = actor.ability_to(UseKubectl).run("exec", "-n", self.namespace, self.pod, "--", "curl", "-sS", "-o",
                                               "/dev/null", "-w", "%{http_code}", "--max-time", str(self.timeout),
                                               self.url)
        return cmd.stdout.strip() or "000"

    @property
    def command(self) -> str:
        return (f"kubectl exec -n {self.namespace} {self.pod} -- curl -sS -o /dev/null -w %{{http_code}} "
                f"--max-time {self.timeout} {self.url}")


@dataclass
class PvcPhase:
    """status.phase de un PersistentVolumeClaim; "sin-pvc" si no existe."""

    namespace: str
    pvc: str

    def answered_by(self, actor) -> str:
        return JsonPath("pvc", self.pvc, ".status.phase", namespace=self.namespace,
                        default="sin-pvc").answered_by(actor)

    @property
    def command(self) -> str:
        return f"kubectl get pvc {self.pvc} -n {self.namespace} -o jsonpath='{{.status.phase}}'"


@dataclass
class CanI:
    """kubectl auth can-i <verb> <resource> --as=<as_user> -n <namespace>; devuelve "yes" o "no"."""

    verb: str
    resource: str
    namespace: str
    as_user: str

    def answered_by(self, actor) -> str:
        cmd = actor.ability_to(UseKubectl).run("auth", "can-i", self.verb, self.resource, f"--as={self.as_user}",
                                               "-n", self.namespace)
        return cmd.stdout.strip()

    @property
    def command(self) -> str:
        return f"kubectl auth can-i {self.verb} {self.resource} --as={self.as_user} -n {self.namespace}"


@dataclass
class HttpRouteParents:
    """status.parents de un HTTPRoute (Gateway API)."""

    namespace: str
    name: str

    def answered_by(self, actor) -> str:
        return JsonPath("httproute", self.name, ".status.parents", namespace=self.namespace).answered_by(actor)

    @property
    def command(self) -> str:
        return f"kubectl get httproute {self.name} -n {self.namespace} -o jsonpath='{{.status.parents}}'"


@dataclass
class HttpRouteConditionStatus:
    """status de una condición concreta (Accepted, ResolvedRefs) del primer parent de un HTTPRoute."""

    namespace: str
    name: str
    condition_type: str

    def answered_by(self, actor) -> str:
        expr = f'.status.parents[0].conditions[?(@.type=="{self.condition_type}")].status'
        return JsonPath("httproute", self.name, expr, namespace=self.namespace).answered_by(actor)

    @property
    def command(self) -> str:
        return (f"kubectl get httproute {self.name} -n {self.namespace} -o jsonpath="
                f"'{{.status.parents[0].conditions[?(@.type==\"{self.condition_type}\")].status}}'")


@dataclass
class DeploymentReadyReplicas:
    """status.readyReplicas de un Deployment ("" si todavía no hay ninguna)."""

    namespace: str
    name: str

    def answered_by(self, actor) -> str:
        return JsonPath("deploy", self.name, ".status.readyReplicas", namespace=self.namespace).answered_by(actor)

    @property
    def command(self) -> str:
        return f"kubectl get deploy {self.name} -n {self.namespace} -o jsonpath='{{.status.readyReplicas}}'"


@dataclass
class DeploymentImage:
    """spec.template.spec.containers[i].image de un Deployment."""

    namespace: str
    name: str
    container: int = 0

    def answered_by(self, actor) -> str:
        expr = f".spec.template.spec.containers[{self.container}].image"
        return JsonPath("deploy", self.name, expr, namespace=self.namespace).answered_by(actor)

    @property
    def command(self) -> str:
        return (f"kubectl get deploy {self.name} -n {self.namespace} -o jsonpath="
                f"'{{.spec.template.spec.containers[{self.container}].image}}'")
