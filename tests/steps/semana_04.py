"""Pasos en español de la semana 04: cada frase del Gherkin es una tarea o una pregunta del actor sobre el clúster."""
from __future__ import annotations

from pytest_bdd import given, parsers, then, when

from screenplay import (ApplyManifest, CreateNamespace, ExecInPod, HttpStatusFromPod, MutateManifest,
                        MutateManifestAfterMarker, PodIP, PodPhase, PodRestartCount, PvcPhase, RunClientPod,
                        ServerDryRun, UseKubectl, WaitSeconds)
from screenplay.k8s_extra_semana_04 import DeletePersistentVolume, WaitPodReady

REQUISITOS = {
    "01": "REQ-01: el Pod barista-reto-01 debe llegar a Running (sin CreateContainerConfigError) con PRECIO_CAFE inyectado desde menu-precios-cfg",
    "02": "REQ-02: el Pod caja-reto-02 debe llegar a Running (sin CreateContainerConfigError) con TOKEN inyectado desde el Secret credenciales-kubecafe (clave API_TOKEN)",
    "03": "REQ-03: el PersistentVolumeClaim bodega-reto-03-pvc debe llegar a status.phase=Bound contra el PV estatico bodega-reto-03-pv",
    "04": "REQ-04: el Pod pod-volumen-reto-04 debe ser aceptado por el API Server y llegar a Running con el volumen volumen-bodega montado en /datos",
    "05": "REQ-05: el Pod web-reto-05 debe llegar a Running y servir por HTTP el archivo montado desde el ConfigMap (curl 200 con el contenido de pagina.html)",
}
REQ_ESTATICOS = "Los 5 YAML corregidos deben pasar kubectl apply --dry-run=server y yamllint -c .yamllint.yml"
CLIENTE = "kcqa-client"


@given("el fork del curso con los retos de la semana 04")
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


@given("los manifiestos corregidos de la semana 04")
def manifiestos_corregidos(caso_k8s, rutas_k8s):
    caso_k8s.preparar("estaticos", "dry-run+yamllint", rutas_k8s.corregido, REQ_ESTATICOS)


@given(parsers.parse('el PV de cluster "{nombre}" recién limpiado'))
def pv_limpio(actor_k8s, caso_k8s, nombre):
    tarea = DeletePersistentVolume(nombre)
    actor_k8s.attempts_to(tarea)
    caso_k8s.comandos.append(tarea.command)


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


@when(parsers.parse("espero {segundos:d} segundos"))
def esperar(actor_k8s, caso_k8s, segundos):
    actor_k8s.attempts_to(WaitSeconds(segundos))
    caso_k8s.comandos.append(f"sleep {segundos}")


@when(parsers.parse('espero a que el Pod "{pod}" esté Ready (tiempo límite {timeout:d} segundos)'))
def esperar_pod_ready(actor_k8s, caso_k8s, pod, timeout):
    tarea = WaitPodReady(caso_k8s.namespace, pod, timeout)
    actor_k8s.attempts_to(tarea)
    caso_k8s.comandos.append(tarea.command)


@when(parsers.parse('mido el Pod "{pod}"'))
def medir_pod(actor_k8s, caso_k8s, pod):
    caso_k8s.fase = actor_k8s.asks_for(PodPhase(caso_k8s.namespace, pod))
    caso_k8s.reinicios = actor_k8s.asks_for(PodRestartCount(caso_k8s.namespace, pod))
    caso_k8s.comandos.append(f"kubectl get pod {pod} -n {caso_k8s.namespace} -o jsonpath (phase+restartCount)")


@when(parsers.parse('pregunto la variable de entorno "{var}" dentro del Pod "{pod}"'))
def preguntar_env(actor_k8s, caso_k8s, var, pod):
    pregunta = ExecInPod(caso_k8s.namespace, pod, ("sh", "-c", f"echo ${var}"))
    resultado = actor_k8s.asks_for(pregunta)
    caso_k8s.valor = resultado.stdout.strip()
    caso_k8s.comandos.append(pregunta.command)


@when(parsers.parse('pregunto el contenido de "{archivo}" dentro del Pod "{pod}"'))
def preguntar_contenido(actor_k8s, caso_k8s, archivo, pod):
    pregunta = ExecInPod(caso_k8s.namespace, pod, ("cat", archivo))
    resultado = actor_k8s.asks_for(pregunta)
    caso_k8s.contenido = resultado.stdout
    caso_k8s.comandos.append(pregunta.command)


@when(parsers.parse('arranco un Pod cliente curl y pido http://<podIP-de-"{pod}">/'))
def curl_a_podip(actor_k8s, caso_k8s, pod):
    actor_k8s.attempts_to(RunClientPod(caso_k8s.namespace, CLIENTE))
    podip = actor_k8s.asks_for(PodIP(caso_k8s.namespace, pod))
    pregunta = HttpStatusFromPod(caso_k8s.namespace, CLIENTE, f"http://{podip}/")
    caso_k8s.http = actor_k8s.asks_for(pregunta)
    caso_k8s.comandos.append(pregunta.command)


@when("les aplico kubectl apply --dry-run=server y yamllint")
def chequeo_estatico(actor_k8s, caso_k8s, rutas_k8s):
    kubectl = actor_k8s.ability_to(UseKubectl)
    yamllint_cfg = str(rutas_k8s.fork / ".yamllint.yml")
    resultados = []
    for archivo in sorted(caso_k8s.contexto.glob("*.yaml")):
        dry = ServerDryRun(archivo, namespace="default")
        actor_k8s.attempts_to(dry)
        yl = kubectl.run_raw("yamllint", "-c", yamllint_cfg, str(archivo))
        resultados.append((archivo.name, dry.result.returncode, yl.returncode))
    caso_k8s.resultados_estaticos = resultados
    caso_k8s.comandos.append("kubectl apply --dry-run=server -f <archivo>; yamllint -c .yamllint.yml <archivo> (x5)")


@then("el API server rechaza el manifiesto")
def api_rechaza(caso_k8s):
    rc = caso_k8s.resultado_apply.returncode
    caso_k8s.comprobar("", "NO CUMPLE (exit != 0)", f"exit={rc}", rc != 0)


@then(parsers.parse('el Pod "{pod}" no llega a Running'))
def pod_no_llega_running(actor_k8s, caso_k8s, pod):
    pregunta = PodPhase(caso_k8s.namespace, pod)
    fase = actor_k8s.asks_for(pregunta)
    caso_k8s.comprobar(pregunta.command, "NO CUMPLE (phase != Running)", f"phase={fase}", fase != "Running")


@then(parsers.parse('el Pod "{pod}" queda Running sin reinicios con "{var}" en "{esperado}"'))
def pod_running_sin_reinicios_con_variable(caso_k8s, pod, var, esperado):
    cumple = caso_k8s.fase == "Running" and caso_k8s.reinicios in ("0", "") and caso_k8s.valor == esperado
    caso_k8s.comprobar("", f"CUMPLE (Running, 0 restarts, {var}={esperado})",
                       f"phase={caso_k8s.fase} restarts={caso_k8s.reinicios} {var}={caso_k8s.valor!r}", cumple)


@then(parsers.parse('el Pod "{pod}" es aceptado y queda Running sin reinicios'))
def pod_aceptado_y_running(caso_k8s, pod):
    rc = caso_k8s.resultado_apply.returncode
    cumple = rc == 0 and caso_k8s.fase == "Running" and caso_k8s.reinicios in ("0", "")
    caso_k8s.comprobar("", "CUMPLE (apply aceptado, Running, 0 restarts)",
                       f"exit={rc} phase={caso_k8s.fase} restarts={caso_k8s.reinicios}", cumple)


@then(parsers.parse('el Pod "{pod}" queda Running sin reinicios, responde 200 y "{archivo}" contiene "{texto}"'))
def pod_running_http_y_contenido(caso_k8s, pod, archivo, texto):
    contiene = texto in caso_k8s.contenido
    cumple = (caso_k8s.fase == "Running" and caso_k8s.reinicios in ("0", "") and caso_k8s.http == "200" and contiene)
    caso_k8s.comprobar("", f"CUMPLE (Running, 0 restarts, curl 200, {archivo} contiene {texto!r})",
                       f"phase={caso_k8s.fase} restarts={caso_k8s.reinicios} http={caso_k8s.http} "
                       f"contiene_texto={contiene}", cumple)


@then(parsers.parse('el PVC "{pvc}" llega a Bound'))
def pvc_bound(actor_k8s, caso_k8s, pvc):
    pregunta = PvcPhase(caso_k8s.namespace, pvc)
    fase = actor_k8s.asks_for(pregunta)
    caso_k8s.comprobar(pregunta.command, "CUMPLE (Bound)", f"phase={fase!r}", fase == "Bound")


@then(parsers.parse('el PVC "{pvc}" no llega a Bound'))
def pvc_no_bound(actor_k8s, caso_k8s, pvc):
    pregunta = PvcPhase(caso_k8s.namespace, pvc)
    fase = actor_k8s.asks_for(pregunta)
    caso_k8s.comprobar(pregunta.command, "NO CUMPLE (phase != Bound)", f"phase={fase!r}", fase != "Bound")


@then("los 5 pasan ambos chequeos")
def estaticos_pasan(caso_k8s):
    obtenido = " ".join(f"{n}(dry={d},yl={y})" for n, d, y in caso_k8s.resultados_estaticos)
    cumple = len(caso_k8s.resultados_estaticos) == 5 and all(d == 0 and y == 0
                                                             for _, d, y in caso_k8s.resultados_estaticos)
    caso_k8s.comprobar("", "exit 0 en todos (5 archivos)", obtenido, cumple)
