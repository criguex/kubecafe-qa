"""Pasos en español de la semana 02: cada frase del Gherkin es una tarea o una pregunta del actor sobre el clúster."""
from __future__ import annotations

from pytest_bdd import given, parsers, then, when

from screenplay import (ApplyManifest, CreateNamespace, DeploymentReadyReplicas, JsonPath, MutateManifest,
                        ServerDryRun, UseKubectl, WaitSeconds)
from screenplay.k8s_extra_semana_02 import PodsRunningCount, RolloutStatus, RolloutUndo, SetImage

REQUISITOS = {
    "01": "REQ-01: el Deployment reto-01-selector debe aplicarse y llegar a 3/3 Ready con selector y template.labels coincidentes",
    "02": "REQ-02: el Deployment reto-02-imagen debe llegar a 3/3 Ready con una imagen valida, y un rollback debe poder recuperar esa version buena sin perder disponibilidad",
    "03": "REQ-03: el Deployment reto-03-estrategia debe aplicarse con una estrategia RollingUpdate valida (type + rollingUpdate.maxSurge/maxUnavailable) y completar un rolling update real",
    "04": "REQ-04: kubectl apply debe aceptar el manifiesto y el Deployment reto-04-estructura debe llegar a 2/2 Ready",
}
REQ_ESTATICOS = "Los 4 YAML corregidos deben pasar kubectl apply --dry-run=server y yamllint -c .yamllint.yml"


@given("el fork del curso con los retos de la semana 02")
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


@given("los manifiestos corregidos de la semana 02")
def manifiestos_corregidos(caso_k8s, rutas_k8s):
    caso_k8s.preparar("estaticos", "dry-run+yamllint", rutas_k8s.corregido, REQ_ESTATICOS)


@given(parsers.parse('le reintroduzco el defecto "{nombre}" en el manifiesto:'))
def reintroducir_defecto(actor_k8s, caso_k8s, nombre, datatable):
    caso_k8s.volver_mutante(nombre)
    for antes, despues in datatable[1:]:
        actor_k8s.attempts_to(MutateManifest(caso_k8s.contexto, antes, despues))
        caso_k8s.comandos.append(f"mutate_line.py {caso_k8s.contexto.name} {antes!r} -> {despues!r}")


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


@when(parsers.parse('espero el rollout de "{nombre}" con tiempo límite {timeout:d} segundos'))
def esperar_rollout(actor_k8s, caso_k8s, nombre, timeout):
    tarea = RolloutStatus(caso_k8s.namespace, nombre, timeout)
    actor_k8s.attempts_to(tarea)
    caso_k8s.resultado_rollout = tarea.result
    caso_k8s.comandos.append(tarea.command)


@when(parsers.parse('actualizo la imagen de "{nombre}" en el contenedor "{contenedor}" a "{imagen}"'))
def actualizar_imagen(actor_k8s, caso_k8s, nombre, contenedor, imagen):
    tarea = SetImage(caso_k8s.namespace, nombre, contenedor, imagen)
    actor_k8s.attempts_to(tarea)
    caso_k8s.comandos.append(tarea.command)


@when(parsers.parse('deshago el rollout de "{nombre}"'))
def deshacer_rollout(actor_k8s, caso_k8s, nombre):
    tarea = RolloutUndo(caso_k8s.namespace, nombre)
    actor_k8s.attempts_to(tarea)
    caso_k8s.comandos.append(tarea.command)


@when(parsers.parse('mido el rollout inicial y la estrategia del Deployment "{nombre}"'))
def medir_rollout_y_estrategia(actor_k8s, caso_k8s, nombre):
    rollout = RolloutStatus(caso_k8s.namespace, nombre, 60)
    actor_k8s.attempts_to(rollout)
    caso_k8s.rc1 = rollout.result.returncode
    caso_k8s.ready1 = actor_k8s.asks_for(DeploymentReadyReplicas(caso_k8s.namespace, nombre))
    estrategia = JsonPath("deploy", nombre, ".spec.strategy", namespace=caso_k8s.namespace)
    caso_k8s.strategy_json = actor_k8s.asks_for(estrategia)
    caso_k8s.strategy_ok = ('"type":"RollingUpdate"' in caso_k8s.strategy_json
                           and '"maxSurge":1' in caso_k8s.strategy_json
                           and '"maxUnavailable":0' in caso_k8s.strategy_json)
    caso_k8s.comandos.append(rollout.command)
    caso_k8s.comandos.append(estrategia.command)


@when(parsers.parse('aplico un rolling update real a "{nombre}" cambiando el contenedor "{contenedor}" a "{imagen}"'))
def rolling_update_real(actor_k8s, caso_k8s, nombre, contenedor, imagen):
    set_img = SetImage(caso_k8s.namespace, nombre, contenedor, imagen)
    actor_k8s.attempts_to(set_img)
    rollout = RolloutStatus(caso_k8s.namespace, nombre, 60)
    actor_k8s.attempts_to(rollout)
    caso_k8s.rc2 = rollout.result.returncode
    caso_k8s.ready2 = actor_k8s.asks_for(DeploymentReadyReplicas(caso_k8s.namespace, nombre))
    caso_k8s.comandos.append(set_img.command)
    caso_k8s.comandos.append(rollout.command)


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
    caso_k8s.comandos.append("kubectl apply --dry-run=server -f <archivo>; yamllint -c .yamllint.yml <archivo> (x4)")


@then("el API server rechaza el manifiesto")
def api_rechaza(caso_k8s):
    rc = caso_k8s.resultado_apply.returncode
    caso_k8s.comprobar("", "NO CUMPLE (exit != 0)", f"exit={rc}", rc != 0)


@then(parsers.parse('el Deployment "{nombre}" queda {n:d}/{n:d} Ready'))
def deployment_queda_ready(actor_k8s, caso_k8s, nombre, n):
    pregunta = DeploymentReadyReplicas(caso_k8s.namespace, nombre)
    ready = actor_k8s.asks_for(pregunta)
    rc = caso_k8s.resultado_rollout.returncode
    cumple = rc == 0 and ready == str(n)
    caso_k8s.comprobar(pregunta.command, f"CUMPLE (rollout completo, {n}/{n} Ready)",
                       f"rollout_rc={rc} ready={ready}", cumple)


@then(parsers.parse('el Deployment "{nombre}" no llega a {n:d}/{n:d} Ready'))
def deployment_no_llega_ready(actor_k8s, caso_k8s, nombre, n):
    pregunta = DeploymentReadyReplicas(caso_k8s.namespace, nombre)
    ready = actor_k8s.asks_for(pregunta)
    caso_k8s.comprobar(pregunta.command, f"NO CUMPLE (ready != {n})", f"ready={ready!r}", ready != str(n))


@then(parsers.parse('el rollout de "{nombre}" no completa'))
def rollout_no_completa(caso_k8s, nombre):
    rc = caso_k8s.resultado_rollout.returncode
    caso_k8s.comprobar("", "CUMPLE (el rollout NO completa: timeout, atascado por la imagen rota)", f"exit={rc}",
                       rc != 0)


@then(parsers.parse('siguen corriendo al menos {n:d} Pods con la etiqueta "{selector}"'))
def pods_corriendo_al_menos(actor_k8s, caso_k8s, n, selector):
    pregunta = PodsRunningCount(caso_k8s.namespace, selector)
    corriendo = actor_k8s.asks_for(pregunta)
    caso_k8s.comprobar(pregunta.command,
                       f"CUMPLE (las {n} replicas sanas de la revision anterior siguen Running mientras entra la revision rota)",
                       f"running={corriendo}", corriendo >= n)


@then(parsers.parse('el Deployment "{nombre}" quedó {n:d}/{n:d} Ready con estrategia RollingUpdate '
                    'maxSurge=1/maxUnavailable=0, y el rolling update posterior también completó'))
def estrategia_corregida_y_rolling_update(caso_k8s, nombre, n):
    cumple = (caso_k8s.rc1 == 0 and caso_k8s.ready1 == str(n) and caso_k8s.strategy_ok
             and caso_k8s.rc2 == 0 and caso_k8s.ready2 == str(n))
    obtenido = (f"rollout1_rc={caso_k8s.rc1} ready1={caso_k8s.ready1} strategy_ok={caso_k8s.strategy_ok} "
               f"rollout2_rc={caso_k8s.rc2} ready2={caso_k8s.ready2}")
    caso_k8s.comprobar("", f"CUMPLE ({n}/{n} Ready, strategy=RollingUpdate maxSurge=1/maxUnavailable=0, "
                          "y el rolling update posterior completa)", obtenido, cumple)


@then("los 4 pasan ambos chequeos")
def estaticos_pasan(caso_k8s):
    obtenido = " ".join(f"{n}(dry={d},yl={y})" for n, d, y in caso_k8s.resultados_estaticos)
    cumple = len(caso_k8s.resultados_estaticos) == 4 and all(d == 0 and y == 0
                                                             for _, d, y in caso_k8s.resultados_estaticos)
    caso_k8s.comprobar("", "exit 0 en todos (4 archivos)", obtenido, cumple)
