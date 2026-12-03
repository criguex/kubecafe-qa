"""Pasos en español de la semana 05: cada frase del Gherkin es una tarea o una pregunta del actor sobre el clúster."""
from __future__ import annotations

from pytest_bdd import given, parsers, then, when

from screenplay import (ApplyManifest, CanI, CreateNamespace, HttpStatusFromPod, JsonPath, PodIP, PodReady,
                        PodRestartCount, RunClientPod, ServerDryRun, UseKubectl, WaitSeconds)
from screenplay.k8s_extra_semana_05 import MutateLineAt

REQUISITOS = {
    "01": "REQ-01: el Pod debe quedar Ready y SIN reinicios sostenidos; livenessProbe debe apuntar a una ruta que nginx responda con 200",
    "02": "REQ-02: el Pod debe quedar Running y SIN OOMKilled; limits.memory debe ser suficiente (>=32Mi) para el proceso (~24Mi)",
    "03": "REQ-03: el Pod debe quedar Running/Ready con runAsNonRoot:true y responder HTTP 200 en su containerPort",
    "04": "REQ-04: el ServiceAccount auditor-reto-04 debe poder 'get' y 'list' pods en el namespace default",
}
REQ_ESTATICOS = "yamllint -c .yamllint.yml no debe reportar errores en los 4 archivos de criguex/semana-05"
CLIENTE = "kcqa-client"
AS_USER_RETO04 = "system:serviceaccount:default:auditor-reto-04"


@given("el fork del curso con los retos de la semana 05")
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


# Reto 04 (RBAC) vive en el namespace 'default' fijo del propio archivo: no se crea ni se
# borra namespace, solo los objetos (ServiceAccount/Role/RoleBinding), igual que el arnés.

@given(parsers.parse('el reto "{reto}" tal como viene en el curso, en el namespace default'))
def reto_original_default(caso_k8s, rutas_k8s, reto):
    archivo = rutas_k8s.original / f"{reto}.yaml"
    caso_k8s.preparar(reto, "negativa", archivo, REQUISITOS[reto[:2]])
    caso_k8s.namespace = "default"


@given(parsers.parse('el reto "{reto}" con mi solución, en el namespace default'))
def reto_corregido_default(caso_k8s, rutas_k8s, reto):
    archivo = rutas_k8s.corregido / f"{reto}.yaml"
    caso_k8s.preparar(reto, "positiva", archivo, REQUISITOS[reto[:2]])
    caso_k8s.namespace = "default"


@given("los objetos RBAC del reto 04 recién limpiados")
def rbac_limpio(actor_k8s):
    kubectl = actor_k8s.ability_to(UseKubectl)
    kubectl.run("delete", "role", "auditor-pods-role", "-n", "default", "--ignore-not-found=true", "--wait=true",
               "--timeout=30s")
    kubectl.run("delete", "rolebinding", "auditor-pods-binding", "-n", "default", "--ignore-not-found=true",
               "--wait=true", "--timeout=30s")
    kubectl.run("delete", "serviceaccount", "auditor-reto-04", "-n", "default", "--ignore-not-found=true",
               "--wait=true", "--timeout=30s")


@given("las soluciones corregidas de la semana 05")
def soluciones_corregidas(caso_k8s, rutas_k8s):
    caso_k8s.preparar("estaticos", "yamllint", rutas_k8s.corregido, REQ_ESTATICOS)


@given(parsers.parse('le reintroduzco el defecto "{nombre}" en líneas exactas del manifiesto:'))
def reintroducir_defecto_en_lineas(actor_k8s, caso_k8s, nombre, datatable):
    caso_k8s.volver_mutante(nombre)
    for linea, antes, despues in datatable[1:]:
        actor_k8s.attempts_to(MutateLineAt(caso_k8s.contexto, int(linea), antes, despues))
        caso_k8s.comandos.append(f"mutate_line_at {caso_k8s.contexto.name} linea {linea}: {antes!r} -> {despues!r}")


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


@when(parsers.parse('mido el Pod "{pod}"'))
def medir_pod(actor_k8s, caso_k8s, pod):
    caso_k8s.reinicios = actor_k8s.asks_for(PodRestartCount(caso_k8s.namespace, pod))
    caso_k8s.listo = actor_k8s.asks_for(PodReady(caso_k8s.namespace, pod))
    caso_k8s.comandos.append(f"kubectl get pod {pod} -n {caso_k8s.namespace} -o jsonpath (ready+restartCount)")


@when(parsers.parse('mido si el Pod "{pod}" está Ready'))
def medir_ready(actor_k8s, caso_k8s, pod):
    pregunta = PodReady(caso_k8s.namespace, pod)
    caso_k8s.listo = actor_k8s.asks_for(pregunta)
    caso_k8s.comandos.append(pregunta.command)


@when(parsers.parse('pregunto la razón de terminación del Pod "{pod}"'))
def preguntar_razon_terminacion(actor_k8s, caso_k8s, pod):
    # Igual que el arnés bash: primero lastState.terminated.reason (ya reinició) y si no hay
    # nada, state.terminated.reason (sigue terminado, aún no reinició).
    ns = caso_k8s.namespace
    ultima = JsonPath("pod", pod, ".status.containerStatuses[0].lastState.terminated.reason", namespace=ns)
    actual = JsonPath("pod", pod, ".status.containerStatuses[0].state.terminated.reason", namespace=ns)
    razon = actor_k8s.asks_for(ultima) or actor_k8s.asks_for(actual) or "ninguno"
    caso_k8s.razon = razon
    caso_k8s.comandos += [ultima.command, actual.command]


@when("le aplico un dry-run server al manifiesto corregido")
def dry_run_corregido(actor_k8s, caso_k8s):
    tarea = ServerDryRun(caso_k8s.contexto, namespace=caso_k8s.namespace)
    actor_k8s.attempts_to(tarea)
    caso_k8s.resultado_dry_run = tarea.result
    caso_k8s.comandos.append(tarea.command)


@when(parsers.parse('arranco un Pod cliente curl y pido http://<podIP-de-"{pod}">:{puerto:d}/'))
def curl_a_podip_puerto(actor_k8s, caso_k8s, pod, puerto):
    actor_k8s.attempts_to(RunClientPod(caso_k8s.namespace, CLIENTE))
    podip = actor_k8s.asks_for(PodIP(caso_k8s.namespace, pod))
    pregunta = HttpStatusFromPod(caso_k8s.namespace, CLIENTE, f"http://{podip}:{puerto}/")
    caso_k8s.http = actor_k8s.asks_for(pregunta)
    caso_k8s.comandos.append(pregunta.command)


@when("les aplico yamllint al directorio completo")
def yamllint_directorio(actor_k8s, caso_k8s, rutas_k8s):
    kubectl = actor_k8s.ability_to(UseKubectl)
    yamllint_cfg = str(rutas_k8s.fork / ".yamllint.yml")
    resultado = kubectl.run_raw("yamllint", "-c", yamllint_cfg, str(caso_k8s.contexto))
    caso_k8s.resultado_yamllint = resultado
    caso_k8s.comandos.append(f"yamllint -c .yamllint.yml {caso_k8s.contexto.name}/")


@then(parsers.parse('el Pod "{pod}" queda Ready sin reinicios'))
def pod_ready_sin_reinicios(caso_k8s, pod):
    cumple = caso_k8s.listo == "true" and caso_k8s.reinicios in ("0", "")
    caso_k8s.comprobar("", "CUMPLE (Ready=true, restartCount=0)",
                       f"ready={caso_k8s.listo} restarts={caso_k8s.reinicios}", cumple)


@then(parsers.parse('el Pod "{pod}" no queda Ready sin reinicios'))
def pod_no_ready_sin_reinicios(caso_k8s, pod):
    cumple = not (caso_k8s.listo == "true" and caso_k8s.reinicios in ("0", ""))
    caso_k8s.comprobar("", "NO CUMPLE (ready != true o restartCount != 0)",
                       f"ready={caso_k8s.listo} restarts={caso_k8s.reinicios}", cumple)


@then(parsers.parse('el Pod "{pod}" queda estable sin OOMKilled'))
def pod_estable_sin_oom(caso_k8s, pod):
    cumple = caso_k8s.reinicios == "0" and caso_k8s.razon != "OOMKilled"
    caso_k8s.comprobar("", "CUMPLE (restartCount=0, sin OOMKilled)",
                       f"restarts={caso_k8s.reinicios} razon={caso_k8s.razon}", cumple)


@then(parsers.parse('el Pod "{pod}" no queda estable sin OOMKilled'))
def pod_no_estable_sin_oom(caso_k8s, pod):
    cumple = not (caso_k8s.reinicios == "0" and caso_k8s.razon != "OOMKilled")
    caso_k8s.comprobar("", "NO CUMPLE (restartCount != 0 o razon=OOMKilled)",
                       f"restarts={caso_k8s.reinicios} razon={caso_k8s.razon}", cumple)


@then(parsers.parse('el Pod "{pod}" no está Ready'))
def pod_no_ready(caso_k8s, pod):
    caso_k8s.comprobar("", "NO CUMPLE (ready != true)", f"ready={caso_k8s.listo!r}", caso_k8s.listo != "true")


@then(parsers.parse('el Pod "{pod}" está Ready y responde 200'))
def pod_ready_y_200(caso_k8s, pod):
    cumple = caso_k8s.listo == "true" and caso_k8s.http == "200"
    caso_k8s.comprobar("", "CUMPLE (Ready=true y HTTP/1.1 200)", f"ready={caso_k8s.listo} http={caso_k8s.http}",
                       cumple)


@then("el dry-run server no tiene errores")
def dry_run_sin_errores(caso_k8s):
    rc = caso_k8s.resultado_dry_run.returncode
    caso_k8s.comprobar(caso_k8s.comandos[-1] if caso_k8s.comandos else "", "exit 0", f"exit={rc}", rc == 0)


@then("yamllint no reporta errores")
def yamllint_sin_errores(caso_k8s):
    rc = caso_k8s.resultado_yamllint.returncode
    caso_k8s.comprobar(caso_k8s.comandos[-1] if caso_k8s.comandos else "", "exit 0", f"exit={rc}", rc == 0)


@then(parsers.parse('el ServiceAccount no puede "{verbo}" pods en "{ns}"'))
def sa_no_puede(actor_k8s, caso_k8s, verbo, ns):
    pregunta = CanI(verbo, "pods", ns, AS_USER_RETO04)
    resultado = actor_k8s.asks_for(pregunta)
    caso_k8s.comprobar(pregunta.command, "no", resultado, resultado == "no")


@then(parsers.parse('el ServiceAccount puede "{verbo1}" y "{verbo2}" pods en "{ns}"'))
def sa_puede_dos(actor_k8s, caso_k8s, verbo1, verbo2, ns):
    p1 = CanI(verbo1, "pods", ns, AS_USER_RETO04)
    p2 = CanI(verbo2, "pods", ns, AS_USER_RETO04)
    r1 = actor_k8s.asks_for(p1)
    r2 = actor_k8s.asks_for(p2)
    cumple = r1 == "yes" and r2 == "yes"
    caso_k8s.comprobar(f"{p1.command}; {p2.command}", "yes / yes", f"{verbo1}={r1} {verbo2}={r2}", cumple)
