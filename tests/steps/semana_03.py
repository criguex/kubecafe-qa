"""Pasos en español de la semana 03: cada frase del Gherkin es una tarea o una pregunta del actor sobre el clúster."""
from __future__ import annotations

from pytest_bdd import given, parsers, then, when

from screenplay import (ApplyManifest, CreateNamespace, EndpointsSubsets, HttpRouteConditionStatus,
                        HttpRouteParents, HttpStatusFromPod, JsonPath, MutateManifest, MutateManifestAfterMarker,
                        RunClientPod, ServerDryRun, UseKubectl, WaitSeconds)
from screenplay.k8s_extra_semana_03 import RolloutStatus

REQUISITOS = {
    "01": "REQ-01: el Service barra-svc debe tener Endpoints no vacios y un curl desde un Pod cliente debe devolver 200",
    "02": "REQ-02: el Service caja-svc debe tener Endpoints en el puerto 80 y un curl desde un Pod cliente debe devolver 200",
    "03": "REQ-03: el Service vitrina-svc debe crearse con un nodePort valido (30000-32767) y responder 200 por ese puerto en un worker",
    "04": "REQ-04: el HTTPRoute kubecafe-api-route debe enlazarse al Gateway kubecafe-gateway (status.parents con Accepted=True y ResolvedRefs=True)",
}
REQ_ESTATICOS = "Los 4 YAML corregidos deben pasar kubectl apply --dry-run=server y yamllint -c .yamllint.yml"
CLIENTE = "kcqa-client"

# El reto 03 pide un Service NodePort "responda 200"; el archivo del reto solo trae el
# Service, asi que el arnés agrega este Deployment propio (prefijo kcqa-, igual al backend
# de 1.ejemplos/02) solo como respaldo para medir una respuesta real, sin tocar el reto.
MENU_BACKEND_YAML = """apiVersion: apps/v1
kind: Deployment
metadata:
  name: kcqa-menu-backend
  labels:
    app: kubecafe-menu
spec:
  replicas: 1
  selector:
    matchLabels:
      app: kubecafe-menu
  template:
    metadata:
      labels:
        app: kubecafe-menu
    spec:
      containers:
        - name: web
          image: nginx:alpine
          ports:
            - containerPort: 80
"""

# El reto 04 (HTTPRoute) necesita un Gateway y un backend reales ya en pie; el arnés los
# crea una sola vez por namespace (gatewayClassName cilium, igual a 1.ejemplos/04).
COCINA_YAML = """apiVersion: apps/v1
kind: Deployment
metadata:
  name: kubecafe-cocina
  labels:
    app: kubecafe-cocina
spec:
  replicas: 1
  selector:
    matchLabels:
      app: kubecafe-cocina
  template:
    metadata:
      labels:
        app: kubecafe-cocina
    spec:
      containers:
        - name: cocina
          image: nginx:alpine
          ports:
            - containerPort: 80
---
apiVersion: v1
kind: Service
metadata:
  name: cocina-svc
spec:
  type: ClusterIP
  selector:
    app: kubecafe-cocina
  ports:
    - port: 80
      targetPort: 80
"""

GATEWAY_YAML = """apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: kubecafe-gateway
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


@given("el fork del curso con los retos de la semana 03")
def fork_con_retos(rutas_k8s):
    assert rutas_k8s.original.is_dir(), f"no encuentro los retos originales en {rutas_k8s.original}; exporta FORK"
    assert rutas_k8s.corregido.is_dir(), f"no encuentro las soluciones en {rutas_k8s.corregido}; exporta FORK"


@given(parsers.parse('el reto "{reto}" tal como viene en el curso'))
def reto_original(actor_k8s, caso_k8s, rutas_k8s, reto):
    archivo = rutas_k8s.original / f"{reto}.yaml"
    caso_k8s.preparar(reto, "negativa", archivo, REQUISITOS[reto[:2]])
    actor_k8s.attempts_to(CreateNamespace(caso_k8s.namespace))
    caso_k8s.namespace_creado = True


@given(parsers.parse('el reto "{reto}" con mi solución'))
def reto_corregido(actor_k8s, caso_k8s, rutas_k8s, reto):
    archivo = rutas_k8s.corregido / f"{reto}.yaml"
    caso_k8s.preparar(reto, "positiva", archivo, REQUISITOS[reto[:2]])
    actor_k8s.attempts_to(CreateNamespace(caso_k8s.namespace))
    caso_k8s.namespace_creado = True


@given("los manifiestos corregidos de la semana 03")
def manifiestos_corregidos(caso_k8s, rutas_k8s):
    caso_k8s.preparar("estaticos", "dry-run+yamllint", rutas_k8s.corregido, REQ_ESTATICOS)


@given("el Gateway kubecafe-gateway y el backend cocina-svc ya están desplegados")
def gateway_y_backend(actor_k8s, caso_k8s):
    cocina = caso_k8s.tmp / "cocina.yaml"
    cocina.write_text(COCINA_YAML, encoding="utf-8")
    cocina_tarea = ApplyManifest(cocina, caso_k8s.namespace)
    actor_k8s.attempts_to(cocina_tarea)
    actor_k8s.attempts_to(RolloutStatus(caso_k8s.namespace, "kubecafe-cocina", 60))
    gateway = caso_k8s.tmp / "gateway.yaml"
    gateway.write_text(GATEWAY_YAML, encoding="utf-8")
    gw_tarea = ApplyManifest(gateway, caso_k8s.namespace)
    actor_k8s.attempts_to(gw_tarea)
    actor_k8s.attempts_to(WaitSeconds(8))
    caso_k8s.comandos += [cocina_tarea.command, gw_tarea.command]


@given(parsers.parse('le reintroduzco el defecto "{nombre}" en el manifiesto:'))
def reintroducir_defecto(actor_k8s, caso_k8s, nombre, datatable):
    caso_k8s.volver_mutante(nombre)
    for antes, despues in datatable[1:]:
        actor_k8s.attempts_to(MutateManifest(caso_k8s.contexto, antes, despues))
        caso_k8s.comandos.append(f"mutate_line.py {caso_k8s.contexto.name} {antes!r} -> {despues!r}")


@given(parsers.parse('le reintroduzco el defecto "{nombre}" en el manifiesto tras el marcador "{marcador}":'))
def reintroducir_defecto_tras_marcador(actor_k8s, caso_k8s, nombre, marcador, datatable):
    caso_k8s.volver_mutante(nombre)
    for antes, despues in datatable[1:]:
        actor_k8s.attempts_to(MutateManifestAfterMarker(caso_k8s.contexto, marcador, antes, despues))
        caso_k8s.comandos.append(f"mutate_service_selector.py {caso_k8s.contexto.name} tras {marcador!r}: "
                                 f"{antes!r} -> {despues!r}")


@when("aplico el manifiesto")
def aplicar_manifiesto(actor_k8s, caso_k8s):
    tarea = ApplyManifest(caso_k8s.contexto, caso_k8s.namespace)
    actor_k8s.attempts_to(tarea)
    caso_k8s.resultado_apply = tarea.result
    caso_k8s.comandos.append(tarea.command)


@when(parsers.parse('reemplazo el HTTPRoute "{nombre}" por el manifiesto'))
def reemplazar_httproute(actor_k8s, caso_k8s, nombre):
    actor_k8s.ability_to(UseKubectl).run("delete", "httproute", nombre, "-n", caso_k8s.namespace,
                                         "--ignore-not-found=true", "--wait=true", "--timeout=30s")
    tarea = ApplyManifest(caso_k8s.contexto, caso_k8s.namespace)
    actor_k8s.attempts_to(tarea)
    caso_k8s.resultado_apply = tarea.result
    caso_k8s.comandos.append(f"kubectl delete httproute {nombre} -n {caso_k8s.namespace}; {tarea.command}")


@when(parsers.parse("espero {segundos:d} segundos"))
def esperar(actor_k8s, caso_k8s, segundos):
    actor_k8s.attempts_to(WaitSeconds(segundos))
    caso_k8s.comandos.append(f"sleep {segundos}")


@when(parsers.parse('espero el rollout de "{nombre}" con tiempo límite {timeout:d} segundos'))
def esperar_rollout(actor_k8s, caso_k8s, nombre, timeout):
    tarea = RolloutStatus(caso_k8s.namespace, nombre, timeout)
    actor_k8s.attempts_to(tarea)
    caso_k8s.comandos.append(tarea.command)


@when("arranco un Pod cliente curl")
def arrancar_cliente(actor_k8s, caso_k8s):
    tarea = RunClientPod(caso_k8s.namespace, CLIENTE)
    actor_k8s.attempts_to(tarea)
    caso_k8s.comandos.append(tarea.command)


@when("despliego el backend del arnés para el NodePort")
def desplegar_backend_nodeport(actor_k8s, caso_k8s):
    archivo = caso_k8s.tmp / "kcqa-menu-backend.yaml"
    archivo.write_text(MENU_BACKEND_YAML, encoding="utf-8")
    tarea = ApplyManifest(archivo, caso_k8s.namespace)
    actor_k8s.attempts_to(tarea)
    rollout = RolloutStatus(caso_k8s.namespace, "kcqa-menu-backend", 60)
    actor_k8s.attempts_to(rollout)
    caso_k8s.comandos += [tarea.command, rollout.command]


@when(parsers.parse('les aplico kubectl apply --dry-run=server y yamllint a los archivos "{patron}"'))
def chequeo_estatico(actor_k8s, caso_k8s, rutas_k8s, patron):
    kubectl = actor_k8s.ability_to(UseKubectl)
    yamllint_cfg = str(rutas_k8s.fork / ".yamllint.yml")
    resultados = []
    for archivo in sorted(caso_k8s.contexto.glob(patron)):
        dry = ServerDryRun(archivo, namespace="default")
        actor_k8s.attempts_to(dry)
        yl = kubectl.run_raw("yamllint", "-c", yamllint_cfg, str(archivo))
        resultados.append((archivo.name, dry.result.returncode, yl.returncode))
    caso_k8s.resultados_estaticos = resultados
    caso_k8s.comandos.append(f"kubectl apply --dry-run=server -f <archivo>; yamllint -c .yamllint.yml <archivo> "
                             f"({patron})")


@then("el API server rechaza el manifiesto")
def api_rechaza(caso_k8s):
    rc = caso_k8s.resultado_apply.returncode
    caso_k8s.comprobar("", "NO CUMPLE (exit != 0)", f"exit={rc}", rc != 0)


@then(parsers.parse('los Endpoints de "{svc}" están vacíos'))
def endpoints_vacios(actor_k8s, caso_k8s, svc):
    pregunta = EndpointsSubsets(caso_k8s.namespace, svc)
    subsets = actor_k8s.asks_for(pregunta)
    caso_k8s.comprobar(pregunta.command, "NO CUMPLE (Endpoints vacios)", f"subsets={subsets!r}", subsets == "")


@then(parsers.parse('el Service "{svc}" tiene Endpoints y responde 200 por HTTP'))
def service_con_endpoints_y_200(actor_k8s, caso_k8s, svc):
    subsets = actor_k8s.asks_for(EndpointsSubsets(caso_k8s.namespace, svc))
    http = actor_k8s.asks_for(HttpStatusFromPod(caso_k8s.namespace, CLIENTE, f"http://{svc}"))
    cumple = subsets != "" and http == "200"
    caso_k8s.comprobar("", "CUMPLE (Endpoints no vacios, curl 200)",
                       f"subsets_no_vacio={subsets != ''} http_code={http}", cumple)


@then(parsers.parse('el Service "{svc}" responde 200 por HTTP'))
def service_responde_200(actor_k8s, caso_k8s, svc):
    pregunta = HttpStatusFromPod(caso_k8s.namespace, CLIENTE, f"http://{svc}")
    http = actor_k8s.asks_for(pregunta)
    caso_k8s.comprobar(pregunta.command, "CUMPLE (curl 200)", f"http_code={http}", http == "200")


@then(parsers.parse('el Service "{svc}" no responde 200 por HTTP'))
def service_no_responde_200(actor_k8s, caso_k8s, svc):
    pregunta = HttpStatusFromPod(caso_k8s.namespace, CLIENTE, f"http://{svc}")
    http = actor_k8s.asks_for(pregunta)
    caso_k8s.comprobar(pregunta.command, "NO CUMPLE (connection refused u otro != 200)", f"http_code={http}",
                       http != "200")


@then(parsers.parse('el Service "{svc}" tiene un nodePort válido y responde 200 en "{nodo}"'))
def service_nodeport_valido_y_responde(actor_k8s, caso_k8s, svc, nodo):
    rc = caso_k8s.resultado_apply.returncode
    nodeport = actor_k8s.asks_for(JsonPath("svc", svc, ".spec.ports[0].nodePort", namespace=caso_k8s.namespace))
    puerto_ok = nodeport.isdigit() and 30000 <= int(nodeport) <= 32767
    http = "000"
    if puerto_ok:
        node_ip = actor_k8s.asks_for(JsonPath("node", nodo, '.status.addresses[?(@.type=="InternalIP")].address'))
        if node_ip:
            http = actor_k8s.asks_for(HttpStatusFromPod(caso_k8s.namespace, CLIENTE, f"http://{node_ip}:{nodeport}"))
    cumple = rc == 0 and puerto_ok and http == "200"
    caso_k8s.comprobar("", "CUMPLE (Service creado, nodePort valido, curl 200)",
                       f"rc={rc} nodePort={nodeport} http_code={http}", cumple)


@then(parsers.parse('el HTTPRoute "{nombre}" no tiene status.parents'))
def httproute_sin_parents(actor_k8s, caso_k8s, nombre):
    pregunta = HttpRouteParents(caso_k8s.namespace, nombre)
    parents = actor_k8s.asks_for(pregunta)
    caso_k8s.comprobar(pregunta.command, "NO CUMPLE (status.parents vacio)", f"parents={parents!r}", parents == "")


@then(parsers.parse('el HTTPRoute "{nombre}" está Accepted y ResolvedRefs en True'))
def httproute_accepted_resolved(actor_k8s, caso_k8s, nombre):
    accepted = actor_k8s.asks_for(HttpRouteConditionStatus(caso_k8s.namespace, nombre, "Accepted"))
    resolved = actor_k8s.asks_for(HttpRouteConditionStatus(caso_k8s.namespace, nombre, "ResolvedRefs"))
    cumple = accepted == "True" and resolved == "True"
    caso_k8s.comprobar("", "CUMPLE (Accepted=True, ResolvedRefs=True)",
                       f"accepted={accepted} resolvedRefs={resolved}", cumple)


@then(parsers.parse("los {n:d} pasan ambos chequeos"))
def estaticos_pasan(caso_k8s, n):
    obtenido = " ".join(f"{nm}(dry={d},yl={y})" for nm, d, y in caso_k8s.resultados_estaticos)
    cumple = len(caso_k8s.resultados_estaticos) == n and all(d == 0 and y == 0
                                                             for _, d, y in caso_k8s.resultados_estaticos)
    caso_k8s.comprobar("", f"exit 0 en todos ({n} archivos)", obtenido, cumple)


@then("el archivo pasa ambos chequeos")
def estatico_pasa_uno(caso_k8s):
    estaticos_pasan(caso_k8s, 1)
