"""Pasos del bonus Producción del Proyecto Final: HPA, ServiceMonitor y HTTPRoute por el Gateway. Reutiliza los pasos
del Proyecto Final y agrega los de carga, Prometheus y Gateway."""
from __future__ import annotations

from pytest_bdd import parsers, then, when

from screenplay import HttpRouteConditionStatus, UseKubectl
from screenplay.k8s_extra_proyecto_final import (RELEASE, BurnCpu, CreateGateway, CreatePlainNamespace, GatewayHttp,
                                                 HelmInstallWait, HpaExists, PrometheusTarget, StartPod,
                                                 WaitBaristaScaled)
from steps.proyecto_final import *  # noqa: F403  los pasos de pytest-bdd son fixtures y deben vivir en este módulo
from steps.proyecto_final import REQUISITOS

REQUISITOS.update({
    "07": "REQ-07: con hpa.enabled el HPA escala los Baristas por encima de 1 réplica cuando hay carga de CPU",
    "08": "REQ-08: con monitoring.serviceMonitor.enabled el target kubecafe-caja-monitor aparece UP en Prometheus",
    "09": "REQ-09: con gateway.enabled el HTTPRoute del Mostrador se enlaza al Gateway y la ruta responde 200",
})
CURL = "curlimages/curl:8.10.1"


@when(parsers.parse('lo instalo con helm con los valores "{valores}" esperando hasta {segundos:d} segundos'))
def instalar_con_valores(actor_k8s, caso_k8s, valores, segundos):
    sets = tuple(v.replace("{ns}", caso_k8s.namespace) for v in valores.split(","))
    tarea = HelmInstallWait(caso_k8s.contexto, caso_k8s.namespace, segundos, sets)
    actor_k8s.attempts_to(tarea)
    caso_k8s.instalacion = tarea.result
    caso_k8s.comandos.append(tarea.command)


@when(parsers.parse('creo el Gateway "{nombre}" de Cilium en el namespace del Release'))
def crear_gateway(actor_k8s, caso_k8s, nombre):
    actor_k8s.attempts_to(CreateGateway(caso_k8s.namespace, nombre, caso_k8s.tmp))
    caso_k8s.gateway = nombre
    caso_k8s.comandos.append(f"kubectl apply Gateway {nombre} (gatewayClassName cilium)")


@when(parsers.parse('creo un namespace externo sin políticas con el Pod "{pod}" de curl'))
def externo_con_curl(actor_k8s, caso_k8s, request, pod):
    caso_k8s.externo = f"{caso_k8s.namespace}-ext"[:63]
    actor_k8s.attempts_to(CreatePlainNamespace(caso_k8s.externo))
    request.addfinalizer(lambda: actor_k8s.ability_to(UseKubectl).run(
        "delete", "ns", caso_k8s.externo, "--ignore-not-found=true", "--wait=false"))
    actor_k8s.attempts_to(StartPod(caso_k8s.externo, pod, {"app": "externo"}, CURL))
    caso_k8s.pod_externo = pod


@when("genero carga de CPU en los Baristas y espero a que el HPA reaccione")
def carga_y_espera(actor_k8s, caso_k8s):
    actor_k8s.attempts_to(BurnCpu(caso_k8s.namespace))
    espera = WaitBaristaScaled(caso_k8s.namespace)
    actor_k8s.attempts_to(espera)
    caso_k8s.replicas_barista = espera.replicas
    caso_k8s.comandos.append("python 'while True: pass' dentro del Barista; kubectl get deploy kubecafe-barista hasta spec.replicas > 1")


@then(parsers.parse("el Barista escala a más de 1 réplica y existe el HPA"))
def barista_escala(actor_k8s, caso_k8s):
    hay = actor_k8s.asks_for(HpaExists(caso_k8s.namespace))
    caso_k8s.comprobar("kubectl get hpa kubecafe-barista-hpa", "CUMPLE (HPA activo y Barista > 1 réplica)",
                       f"hpa={hay} replicas={caso_k8s.replicas_barista}", hay and caso_k8s.replicas_barista > 1)


@then("el Barista sigue en 1 réplica y no existe el HPA")
def barista_no_escala(actor_k8s, caso_k8s):
    hay = actor_k8s.asks_for(HpaExists(caso_k8s.namespace))
    caso_k8s.comprobar("kubectl get hpa kubecafe-barista-hpa", "NO CUMPLE (sin HPA el Barista no escala)",
                       f"hpa={hay} replicas={caso_k8s.replicas_barista}", not hay and caso_k8s.replicas_barista == 1)


@then("Prometheus muestra el target de la Caja en UP")
def target_up(actor_k8s, caso_k8s):
    salud = actor_k8s.asks_for(PrometheusTarget(caso_k8s.namespace, espera=240))
    caso_k8s.comprobar("GET /api/v1/targets de Prometheus", "CUMPLE (kubecafe-caja-monitor UP)", f"salud={salud!r}",
                       salud == "up")


@then("Prometheus no tiene ningún target de la Caja")
def target_ausente(actor_k8s, caso_k8s):
    salud = actor_k8s.asks_for(PrometheusTarget(caso_k8s.namespace, espera=90))
    caso_k8s.comprobar("GET /api/v1/targets de Prometheus", "NO CUMPLE (sin ServiceMonitor no hay target)",
                       f"salud={salud!r}", salud == "")


@then("el HTTPRoute queda enlazado al Gateway")
def route_enlazada(actor_k8s, caso_k8s):
    nombre = f"{RELEASE}-mostrador-route"
    estados = [actor_k8s.asks_for(HttpRouteConditionStatus(caso_k8s.namespace, nombre, c))
               for c in ("Accepted", "ResolvedRefs")]
    caso_k8s.comprobar(f"kubectl get httproute {nombre}", "CUMPLE (Accepted=True y ResolvedRefs=True)",
                       f"estados={estados}", estados == ["True", "True"])


@then("el HTTPRoute no queda enlazado al Gateway")
def route_sin_enlace(actor_k8s, caso_k8s):
    nombre = f"{RELEASE}-mostrador-route"
    aceptada = actor_k8s.asks_for(HttpRouteConditionStatus(caso_k8s.namespace, nombre, "Accepted"))
    caso_k8s.comprobar(f"kubectl get httproute {nombre}", "NO CUMPLE (parentRef roto: no Accepted)",
                       f"accepted={aceptada!r}", aceptada != "True")


@then("la ruta por el Gateway responde 200")
def gateway_200(actor_k8s, caso_k8s):
    codigo = actor_k8s.asks_for(GatewayHttp(caso_k8s.namespace, caso_k8s.gateway, caso_k8s.externo,
                                            caso_k8s.pod_externo))
    caso_k8s.comprobar("curl http://<dirección del Gateway>/", "CUMPLE (HTTP 200 por el Gateway)", f"HTTP {codigo}",
                       codigo == "200")


@then("la ruta por el Gateway no responde 200")
def gateway_no_200(actor_k8s, caso_k8s):
    codigo = actor_k8s.asks_for(GatewayHttp(caso_k8s.namespace, caso_k8s.gateway, caso_k8s.externo,
                                            caso_k8s.pod_externo, espera=60))
    caso_k8s.comprobar("curl http://<dirección del Gateway>/", "NO CUMPLE (sin ruta válida no hay 200)",
                       f"HTTP {codigo}", codigo != "200")
