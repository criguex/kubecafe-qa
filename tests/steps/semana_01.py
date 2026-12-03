"""Pasos en español de la semana 01: cada frase del Gherkin es una tarea o una pregunta del actor sobre el clúster."""
from __future__ import annotations

from pytest_bdd import given, parsers, then, when

from screenplay import (ApplyManifest, CreateNamespace, MutateManifest, PodPhase, PodRestartCount, ServerDryRun,
                        UseKubectl, WaitSeconds)

REQUISITOS = {
    "01": "REQ-01: el Pod reto-01-imagen debe llegar a Running y mantenerse estable (sin reinicios) con imagen valida y puerto en rango 1-65535",
    "02": "REQ-02: el Pod reto-02-crash debe llegar a Running y mantenerse estable (0 reinicios) por al menos 20s",
    "03": "REQ-03: el Pod reto-03-exigente debe ser programado (Scheduled) y llegar a Running con recursos realistas para los 2 workers",
    "04": "REQ-04: kubectl apply debe aceptar el manifiesto y el Pod reto-04-sintaxis debe llegar a Running",
}
REQ_ESTATICOS = "Los 4 YAML corregidos deben pasar kubectl apply --dry-run=server y yamllint -c .yamllint.yml"


@given("el fork del curso con los retos de la semana 01")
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


@given("los manifiestos corregidos de la semana 01")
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


@when(parsers.parse('mido el Pod "{pod}"'))
def medir_pod(actor_k8s, caso_k8s, pod):
    fase = actor_k8s.asks_for(PodPhase(caso_k8s.namespace, pod))
    reinicios = actor_k8s.asks_for(PodRestartCount(caso_k8s.namespace, pod))
    caso_k8s.mediciones.append((fase, reinicios))
    caso_k8s.comandos.append(f"kubectl get pod {pod} -n {caso_k8s.namespace} -o jsonpath (phase+restartCount)")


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


@then(parsers.parse('el Pod "{pod}" no llega a Running'))
def pod_no_llega_running(actor_k8s, caso_k8s, pod):
    pregunta = PodPhase(caso_k8s.namespace, pod)
    fase = actor_k8s.asks_for(pregunta)
    caso_k8s.comprobar(pregunta.command, "NO CUMPLE (phase != Running)", f"phase={fase}", fase != "Running")


@then(parsers.parse('el Pod "{pod}" no se mantiene estable'))
def pod_no_estable(actor_k8s, caso_k8s, pod):
    pregunta_fase = PodPhase(caso_k8s.namespace, pod)
    fase = actor_k8s.asks_for(pregunta_fase)
    reinicios = actor_k8s.asks_for(PodRestartCount(caso_k8s.namespace, pod))
    r = int(reinicios) if reinicios.isdigit() else 0
    caso_k8s.comprobar(pregunta_fase.command, "NO CUMPLE (reinicios>0 o phase != Running)",
                       f"phase={fase} restarts={reinicios}", r > 0 or fase != "Running")


@then(parsers.parse('el Pod "{pod}" vuelve a reiniciar'))
def pod_reinicia(actor_k8s, caso_k8s, pod):
    pregunta = PodRestartCount(caso_k8s.namespace, pod)
    reinicios = actor_k8s.asks_for(pregunta)
    r = int(reinicios) if reinicios.isdigit() else 0
    caso_k8s.comprobar(pregunta.command, "NO CUMPLE (reinicios>0)", f"restarts={reinicios}", r > 0)


@then("el API server rechaza el manifiesto")
def api_rechaza(caso_k8s):
    rc = caso_k8s.resultado_apply.returncode
    caso_k8s.comprobar("", "NO CUMPLE (exit != 0)", f"exit={rc}", rc != 0)


def cumple_mediciones_estables(mediciones: list[tuple[str, str]]) -> bool:
    """La aserción de la positiva (retos 01 y 02): Running y 0 reinicios en ambas mediciones."""
    return all(f == "Running" and r in ("0", "") for f, r in mediciones)


@then("las dos mediciones quedan Running con 0 reinicios")
def dos_mediciones_estables(caso_k8s):
    assert len(caso_k8s.mediciones) == 2, f"se esperaban 2 mediciones, hay {len(caso_k8s.mediciones)}"
    obtenido = " ".join(f"({f}/{r})" for f, r in caso_k8s.mediciones)
    caso_k8s.comprobar("", "CUMPLE (Running, 0 reinicios, en ambas mediciones)", obtenido,
                       cumple_mediciones_estables(caso_k8s.mediciones))


def cumple_mediciones_running(mediciones: list[tuple[str, str]]) -> bool:
    """La aserción de la positiva (retos 03 y 04): Running en ambas mediciones (sin exigir reinicios)."""
    return all(f == "Running" for f, _ in mediciones)


@then("las dos mediciones quedan Running")
def dos_mediciones_running(caso_k8s):
    assert len(caso_k8s.mediciones) == 2, f"se esperaban 2 mediciones, hay {len(caso_k8s.mediciones)}"
    obtenido = " ".join(f"({f}/{r})" for f, r in caso_k8s.mediciones)
    caso_k8s.comprobar("", "CUMPLE (Running en ambas mediciones)", obtenido,
                       cumple_mediciones_running(caso_k8s.mediciones))


@then("los 4 pasan ambos chequeos")
def estaticos_pasan(caso_k8s):
    obtenido = " ".join(f"{n}(dry={d},yl={y})" for n, d, y in caso_k8s.resultados_estaticos)
    cumple = len(caso_k8s.resultados_estaticos) == 4 and all(d == 0 and y == 0
                                                             for _, d, y in caso_k8s.resultados_estaticos)
    caso_k8s.comprobar("", "exit 0 en todos (4 archivos)", obtenido, cumple)
