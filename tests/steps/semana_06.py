"""Pasos en español de la semana 06 (Helm): cada frase del Gherkin es una tarea o una pregunta
del actor sobre el clúster. A diferencia de las demás semanas, "el contexto" de cada caso es un
directorio de chart completo, no un único archivo YAML."""
from __future__ import annotations

from pytest_bdd import given, parsers, then, when

from screenplay import (CreateNamespace, DeploymentReadyReplicas, EndpointsSubsets, HelmInstall, HelmLint,
                        HelmRollback, HelmTemplate, HelmTest, HelmUpgrade, HttpStatusFromPod, MutateManifest,
                        PodPhase, RunClientPod, ServerDryRun, UseHelm, UseKubectl, WaitSeconds)
from screenplay.k8s_extra_semana_06 import AnyBadImageReason, MutateManifestRaw, WaitPodStateBySelector

REQUISITOS = {
    "01": "REQ-01: Chart.yaml debe usar apiVersion v2 (requisito para 'type: application') y version en SemVer; helm lint debe aprobar el chart",
    "02": "REQ-02: el Deployment debe leer la imagen desde .Values.image.tag (clave real de values.yaml); helm template/install deben completarse sin error de template",
    "03": "REQ-03: el bloque resources debe inyectarse con 'toYaml ... | nindent 12' para producir YAML valido",
    "04": "REQ-04: el Service debe tener Endpoints no vacios y responder 200 via curl interno (selector y targetPort alineados con el Deployment/Nginx)",
    "05": "REQ-05: 'helm test' debe terminar en Phase: Succeeded contra el Service real del Release",
    "06": "REQ-06: flujo CLI install/upgrade/history/rollback; un 'upgrade' con tag inexistente debe fallar (ErrImagePull/ImagePullBackOff) y 'rollback' debe recuperar el Release",
}
CLIENTE = "kcqa-client"


@given("el fork del curso con los retos de la semana 06")
def fork_con_retos(rutas_k8s):
    assert rutas_k8s.original.is_dir(), f"no encuentro los retos originales en {rutas_k8s.original}; exporta FORK"
    assert rutas_k8s.corregido.is_dir(), f"no encuentro las soluciones en {rutas_k8s.corregido}; exporta FORK"


@given(parsers.parse('el chart "{reto}" tal como viene en el curso'))
def chart_original(actor_k8s, caso_k8s, rutas_k8s, reto):
    archivo = rutas_k8s.original / reto
    caso_k8s.preparar(reto, "negativa", archivo, REQUISITOS[reto[:2]])
    actor_k8s.attempts_to(CreateNamespace(caso_k8s.namespace))
    caso_k8s.namespace_creado = True


@given(parsers.parse('el chart "{reto}" con mi solución'))
def chart_corregido(actor_k8s, caso_k8s, rutas_k8s, reto):
    archivo = rutas_k8s.corregido / reto
    caso_k8s.preparar(reto, "positiva", archivo, REQUISITOS[reto[:2]])
    actor_k8s.attempts_to(CreateNamespace(caso_k8s.namespace))
    caso_k8s.namespace_creado = True


@given(parsers.parse('el chart "{reto}" corregido (solo para chequeo estático)'))
def chart_corregido_sin_namespace(caso_k8s, rutas_k8s, reto):
    archivo = rutas_k8s.corregido / reto
    caso_k8s.preparar(reto, "estaticos", archivo, REQUISITOS[reto[:2]])


@given(parsers.parse('le reintroduzco el defecto en "{archivo}":'))
def reintroducir_defecto(actor_k8s, caso_k8s, archivo, datatable):
    caso_k8s.volver_mutante()
    for antes, despues in datatable[1:]:
        actor_k8s.attempts_to(MutateManifest(caso_k8s.contexto / archivo, antes, despues))
        caso_k8s.comandos.append(f"mutate_line.py {archivo} {antes!r} -> {despues!r}")


@given(parsers.parse('le reintroduzco el defecto en "{archivo}" sin línea de comentario:'))
def reintroducir_defecto_sin_comentario(actor_k8s, caso_k8s, archivo, datatable):
    caso_k8s.volver_mutante()
    for antes, despues in datatable[1:]:
        actor_k8s.attempts_to(MutateManifestRaw(caso_k8s.contexto / archivo, antes, despues))
        caso_k8s.comandos.append(f"mutate_raw (sin comentario) {archivo} {antes!r} -> {despues!r}")


@when(parsers.parse("espero {segundos:d} segundos"))
def esperar(actor_k8s, caso_k8s, segundos):
    actor_k8s.attempts_to(WaitSeconds(segundos))
    caso_k8s.comandos.append(f"sleep {segundos}")


@when("le aplico helm lint")
def helm_lint_step(actor_k8s, caso_k8s):
    tarea = HelmLint(caso_k8s.contexto)
    actor_k8s.attempts_to(tarea)
    caso_k8s.resultado_lint = tarea.result
    caso_k8s.comandos.append(tarea.command)


@when("intento instalarlo con helm")
def intentar_instalar(actor_k8s, caso_k8s):
    tarea = HelmInstall(caso_k8s.namespace, caso_k8s.contexto, caso_k8s.namespace)
    actor_k8s.attempts_to(tarea)
    caso_k8s.resultado_install = tarea.result
    caso_k8s.comandos.append(tarea.command)


@when(parsers.parse('lo instalo con helm y espero el Pod con la etiqueta "{selector}"'))
def instalar_y_esperar(actor_k8s, caso_k8s, selector):
    tarea = HelmInstall(caso_k8s.namespace, caso_k8s.contexto, caso_k8s.namespace)
    actor_k8s.attempts_to(tarea)
    caso_k8s.resultado_install = tarea.result
    caso_k8s.selector = selector
    espera = WaitPodStateBySelector(caso_k8s.namespace, selector, 10)
    actor_k8s.attempts_to(espera)
    caso_k8s.espera = espera
    caso_k8s.comandos += [tarea.command, espera.command]


@when(parsers.parse('espero el Pod con la etiqueta "{selector}"'))
def esperar_pod_selector(actor_k8s, caso_k8s, selector):
    caso_k8s.selector = selector
    espera = WaitPodStateBySelector(caso_k8s.namespace, selector, 10)
    actor_k8s.attempts_to(espera)
    caso_k8s.espera = espera
    caso_k8s.comandos.append(espera.command)


@when("le aplico helm template y yamllint al resultado")
def template_y_yamllint(actor_k8s, caso_k8s):
    tarea = HelmTemplate("x", caso_k8s.contexto)
    actor_k8s.attempts_to(tarea)
    rendered = caso_k8s.tmp / "rendered.yaml"
    rendered.write_text(tarea.result.stdout, encoding="utf-8")
    yl = actor_k8s.ability_to(UseKubectl).run_raw("yamllint", "-d",
                                                  "{extends: relaxed, rules: {line-length: disable}}", str(rendered))
    # yamllint solo valida SINTAXIS YAML: un bloque "resources:limits:\n  cpu:..." con
    # "requests:" como hermano mal ubicado (lo que deja la falta de nindent, sin nindent
    # pero con el recorte "{{-" de por medio) es YAML sintácticamente válido aunque la
    # clave no sea la que el esquema de Kubernetes espera; por eso se suma dry-run=server
    # (que SÍ valida contra el esquema real) para no depender solo de yamllint/helm
    # template, verificado en vivo contra helm 4.3.2 + yamllint 1.38.0.
    dry = ServerDryRun(rendered, namespace="default") if tarea.result.returncode == 0 else None
    if dry is not None:
        actor_k8s.attempts_to(dry)
    caso_k8s.resultado_template = tarea.result
    caso_k8s.resultado_yamllint = yl
    caso_k8s.resultado_dry_run = dry.result if dry is not None else None
    caso_k8s.comandos += [tarea.command, f"yamllint -d {{extends: relaxed, ...}} {rendered.name}"]
    if dry is not None:
        caso_k8s.comandos.append(dry.command)


@when("le aplico helm lint, helm template, yamllint y kubectl apply --dry-run=server")
def estaticos_combinados(actor_k8s, caso_k8s):
    lint = HelmLint(caso_k8s.contexto)
    actor_k8s.attempts_to(lint)
    tpl = HelmTemplate("kcqa-s06", caso_k8s.contexto)
    actor_k8s.attempts_to(tpl)
    rendered = caso_k8s.tmp / "rendered.yaml"
    rendered.write_text(tpl.result.stdout, encoding="utf-8")
    yl = actor_k8s.ability_to(UseKubectl).run_raw("yamllint", "-d",
                                                  "{extends: relaxed, rules: {line-length: disable}}", str(rendered))
    dry = ServerDryRun(rendered, namespace="default")
    actor_k8s.attempts_to(dry)
    caso_k8s.resultados_estaticos_helm = (lint.result.returncode, tpl.result.returncode, yl.returncode,
                                          dry.result.returncode)
    caso_k8s.comandos += [lint.command, tpl.command, f"yamllint -d {{...}} {rendered.name}", dry.command]


@when(parsers.parse('pregunto los Endpoints del Service "{sufijo}"'))
def preguntar_endpoints(actor_k8s, caso_k8s, sufijo):
    nombre = f"{caso_k8s.namespace}-{sufijo}"
    pregunta = EndpointsSubsets(caso_k8s.namespace, nombre)
    caso_k8s.endpoints = actor_k8s.asks_for(pregunta)
    caso_k8s.comandos.append(pregunta.command)


@when(parsers.parse('arranco un Pod cliente curl y le pido al Service "{sufijo}" en el puerto {puerto:d}'))
def curl_al_service(actor_k8s, caso_k8s, sufijo, puerto):
    actor_k8s.attempts_to(RunClientPod(caso_k8s.namespace, CLIENTE))
    nombre = f"{caso_k8s.namespace}-{sufijo}"
    pregunta = HttpStatusFromPod(caso_k8s.namespace, CLIENTE, f"http://{nombre}:{puerto}")
    caso_k8s.http = actor_k8s.asks_for(pregunta)
    caso_k8s.comandos.append(pregunta.command)


@when("le corro helm test")
def helm_test_step(actor_k8s, caso_k8s):
    tarea = HelmTest(caso_k8s.namespace, caso_k8s.namespace)
    actor_k8s.attempts_to(tarea)
    caso_k8s.resultado_helm_test = tarea.result
    pregunta = PodPhase(caso_k8s.namespace, f"{caso_k8s.namespace}-test-connection")
    caso_k8s.fase_test = actor_k8s.asks_for(pregunta)
    caso_k8s.comandos += [tarea.command, pregunta.command]


@when(parsers.parse('actualizo el release con helm upgrade usando "{archivo_values}" tal como viene en el curso'))
def upgrade_con_values_original(actor_k8s, caso_k8s, rutas_k8s, archivo_values):
    valores = rutas_k8s.original / caso_k8s.reto / archivo_values
    tarea = HelmUpgrade(caso_k8s.namespace, caso_k8s.contexto, caso_k8s.namespace, values_files=(str(valores),))
    actor_k8s.attempts_to(tarea)
    caso_k8s.comandos.append(tarea.command)


@when(parsers.parse('actualizo el release con helm upgrade usando "{archivo_values}" con mi solución'))
def upgrade_con_values_fix(actor_k8s, caso_k8s, rutas_k8s, archivo_values):
    valores = rutas_k8s.corregido / caso_k8s.reto / archivo_values
    tarea = HelmUpgrade(caso_k8s.namespace, caso_k8s.contexto, caso_k8s.namespace, values_files=(str(valores),))
    actor_k8s.attempts_to(tarea)
    caso_k8s.comandos.append(tarea.command)


@when(parsers.parse('actualizo el release con helm upgrade usando "{archivo_values}" ya mutado'))
def upgrade_con_values_mutado(actor_k8s, caso_k8s, archivo_values):
    valores = caso_k8s.contexto / archivo_values
    tarea = HelmUpgrade(caso_k8s.namespace, caso_k8s.contexto, caso_k8s.namespace, values_files=(str(valores),))
    actor_k8s.attempts_to(tarea)
    caso_k8s.comandos.append(tarea.command)


@when("reviso el historial del release")
def revisar_historial(actor_k8s, caso_k8s):
    cmd = actor_k8s.ability_to(UseHelm).run("history", "-n", caso_k8s.namespace, caso_k8s.namespace)
    caso_k8s.historial = cmd.stdout
    caso_k8s.comandos.append(f"helm history -n {caso_k8s.namespace} {caso_k8s.namespace}")


@when(parsers.parse("deshago el release a la revisión {n:d}"))
def deshacer_release(actor_k8s, caso_k8s, n):
    tarea = HelmRollback(caso_k8s.namespace, n, caso_k8s.namespace)
    actor_k8s.attempts_to(tarea)
    caso_k8s.comandos.append(tarea.command)


@then("helm lint lo aprueba")
def lint_aprueba(caso_k8s):
    rc = caso_k8s.resultado_lint.returncode
    caso_k8s.comprobar("", "CUMPLE (helm lint sin errores)", f"exit={rc}", rc == 0)


@then("helm lint lo rechaza")
def lint_rechaza(caso_k8s):
    rc = caso_k8s.resultado_lint.returncode
    caso_k8s.comprobar("", "NO CUMPLE (helm lint debe rechazar el chart)", f"exit={rc}", rc != 0)


@then("la instalación falla")
def instalacion_falla(caso_k8s):
    rc = caso_k8s.resultado_install.returncode
    caso_k8s.comprobar("", "NO CUMPLE (INSTALLATION FAILED)", f"exit={rc}", rc != 0)


@then("el Pod queda Running/Ready sin reinicios")
def pod_running_ready(caso_k8s):
    e = caso_k8s.espera
    cumple = e.listo == "true" and e.reinicios in ("0", "")
    caso_k8s.comprobar("", "CUMPLE (Running, Ready, 0 restarts)",
                       f"phase={e.fase} ready={e.listo} restarts={e.reinicios}", cumple)


@then(parsers.parse('el Pod queda Running/Ready sin reinicios con la imagen "{imagen}"'))
def pod_running_ready_con_imagen(actor_k8s, caso_k8s, imagen):
    e = caso_k8s.espera
    img_real = actor_k8s.ability_to(UseKubectl).run("get", "pods", "-n", caso_k8s.namespace, "-l", caso_k8s.selector,
                                                     "-o",
                                                     "jsonpath={.items[0].spec.containers[0].image}").stdout.strip()
    cumple = e.listo == "true" and e.reinicios in ("0", "") and img_real == imagen
    caso_k8s.comprobar("", f"CUMPLE (Running/Ready, 0 restarts, imagen={imagen})",
                       f"ready={e.listo} restarts={e.reinicios} imagen={img_real!r}", cumple)


@then(parsers.parse('el Pod queda Running/Ready sin reinicios y con resources.requests.cpu en "{esperado}"'))
def pod_running_ready_con_cpu(actor_k8s, caso_k8s, esperado):
    e = caso_k8s.espera
    cpu = actor_k8s.ability_to(UseKubectl).run(
        "get", "pods", "-n", caso_k8s.namespace, "-l", caso_k8s.selector, "-o",
        "jsonpath={.items[0].spec.containers[0].resources.requests.cpu}").stdout.strip()
    cumple = e.listo == "true" and e.reinicios in ("0", "") and cpu == esperado
    caso_k8s.comprobar("", f"CUMPLE (Ready, requests.cpu={esperado})",
                       f"ready={e.listo} restarts={e.reinicios} cpu={cpu!r}", cumple)


@then("helm template o yamllint lo rechazan")
def template_o_yamllint_rechazan(caso_k8s):
    tpl_rc = caso_k8s.resultado_template.returncode
    yl_rc = caso_k8s.resultado_yamllint.returncode
    dry_rc = caso_k8s.resultado_dry_run.returncode if caso_k8s.resultado_dry_run else None
    cumple = tpl_rc != 0 or yl_rc != 0 or (dry_rc is not None and dry_rc != 0)
    caso_k8s.comprobar("", "CUMPLE (helm template, yamllint o dry-run=server detectan el YAML invalido)",
                       f"template_rc={tpl_rc} yamllint_rc={yl_rc} dryrun_rc={dry_rc}", cumple)


@then("helm template y yamllint lo aprueban")
def template_y_yamllint_aprueban(caso_k8s):
    tpl_rc = caso_k8s.resultado_template.returncode
    yl_rc = caso_k8s.resultado_yamllint.returncode
    dry_rc = caso_k8s.resultado_dry_run.returncode if caso_k8s.resultado_dry_run else None
    cumple = tpl_rc == 0 and yl_rc == 0 and dry_rc == 0
    caso_k8s.comprobar("", "CUMPLE (YAML valido)", f"template_rc={tpl_rc} yamllint_rc={yl_rc} dryrun_rc={dry_rc}",
                       cumple)


@then("los 4 chequeos estáticos pasan")
def estaticos_helm_pasan(caso_k8s):
    lint_rc, tpl_rc, yl_rc, dry_rc = caso_k8s.resultados_estaticos_helm
    cumple = lint_rc == 0 and tpl_rc == 0 and yl_rc == 0 and dry_rc == 0
    caso_k8s.comprobar("", "exit 0 en los 4",
                       f"lint_rc={lint_rc} template_rc={tpl_rc} yamllint_rc={yl_rc} dryrun_rc={dry_rc}", cumple)


@then("los Endpoints están vacíos")
def endpoints_vacios(caso_k8s):
    caso_k8s.comprobar("", "NO CUMPLE (Endpoints vacios)", f"subsets={caso_k8s.endpoints!r}",
                       caso_k8s.endpoints == "")


@then("los Endpoints no están vacíos y el Service responde")
def endpoints_no_vacios_y_responde(caso_k8s):
    cumple = caso_k8s.endpoints != "" and caso_k8s.http == "200"
    caso_k8s.comprobar("", "CUMPLE (Endpoints no vacios, curl 200)",
                       f"endpoints_no_vacio={caso_k8s.endpoints != ''} http={caso_k8s.http}", cumple)


@then(parsers.parse("helm test termina en Phase: {fase}"))
def helm_test_termina_en(caso_k8s, fase):
    rc = caso_k8s.resultado_helm_test.returncode
    if fase == "Succeeded":
        cumple = rc == 0 and caso_k8s.fase_test == "Succeeded"
        esperado = "CUMPLE (helm test OK, Phase: Succeeded)"
    else:
        cumple = rc != 0
        esperado = "NO CUMPLE (helm test falla, Phase: Failed)"
    caso_k8s.comprobar("", esperado, f"exit={rc} phase={caso_k8s.fase_test}", cumple)


@then(parsers.parse("el historial tiene al menos {n:d} revisiones"))
def historial_tiene_revisiones(caso_k8s, n):
    filas = [linea for linea in caso_k8s.historial.splitlines() if linea[:1].isdigit()]
    caso_k8s.comprobar("", f">= {n} revisiones", f"revisiones={len(filas)}", len(filas) >= n)


@then(parsers.parse('algún Pod con la etiqueta "{selector}" tiene ErrImagePull o ImagePullBackOff'))
def algun_pod_bad_image(actor_k8s, caso_k8s, selector):
    pregunta = AnyBadImageReason(caso_k8s.namespace, selector)
    razon = actor_k8s.asks_for(pregunta)
    caso_k8s.comprobar(pregunta.command, "CUMPLE (ErrImagePull/ImagePullBackOff por el tag inexistente)",
                       f"razon={razon!r}", razon != "")


@then(parsers.parse('el Deployment "{sufijo}" queda con {n:d} réplicas listas'))
def deployment_con_replicas(actor_k8s, caso_k8s, sufijo, n):
    nombre = f"{caso_k8s.namespace}-{sufijo}"
    pregunta = DeploymentReadyReplicas(caso_k8s.namespace, nombre)
    ready = actor_k8s.asks_for(pregunta)
    caso_k8s.comprobar(pregunta.command, f"CUMPLE (readyReplicas={n})", f"readyReplicas={ready!r}", ready == str(n))
