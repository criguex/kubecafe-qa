"""Pasos en español del Proyecto Final (KubeCafé Express): cada frase es una tarea o una pregunta del actor sobre el
clúster, con el chart real del curso instalado por Helm y las tres imágenes de la app cargadas en Kind."""
from __future__ import annotations

import json
import re

import pytest
from pytest_bdd import given, parsers, then, when

from screenplay import (Actor, DeploymentReadyReplicas, HelmTest, PodIP, PvcPhase, UseHelm, UseKubectl)
from screenplay.k8s_extra_proyecto_final import (RELEASE, BaristaClaims, CreatePlainNamespace,
                                                 CreateRestrictedNamespace, DeletePodAndWait, HelmInstallWait,
                                                 HttpFromPod, Orders, ReintroducirDefecto, ReleasePodUsers,
                                                 ScaleDeployment, StartPod, TcpConnects, TryPrivilegedPod,
                                                 WaitListening, WaitOrdersDone)

REQUISITOS = {
    "01": "REQ-01: helm test debe pasar sobre el Release (Caja lista, base conectada, Mostrador con inspección non_root); sin Caja debe fallar y sin allow-caja-to-db la Caja no llega a Ready",
    "02": "REQ-02: en hora pico, con los Baristas escalados de 1 a 3, cada pedido lo prepara un solo Barista (FOR UPDATE SKIP LOCKED) y ninguno se duplica",
    "03": "REQ-03: borrar bodega-db-0 no pierde pedidos: el StatefulSet recrea el Pod y re-adjunta el mismo PVC",
    "04": "REQ-04: Zero Trust: un Pod intruso no llega a PostgreSQL :5432 (timeout) y, desde otro namespace, no alcanza un Pod sin política propia (default-deny-all)",
    "05": "REQ-05: el Mostrador responde 403 a /api/internal/claim; el resto de /api/ sigue funcionando",
    "06": "REQ-06: Pod Security Standards restricted rechaza un Pod privilegiado y ningún Pod del Release corre como UID 0",
}
CLIENTE = "cliente"
CURL = "curlimages/curl:8.10.1"
ETIQUETAS_TEST = f"app=kubecafe-test,release={RELEASE}"
ESCUCHA_8080 = ("httpd", "-f", "-p", "8080", "-h", "/tmp")


@pytest.fixture
def actor_k8s() -> Actor:
    return Actor("Cristian").who_can(UseKubectl(timeout=240), UseHelm(timeout=420))


def _etiquetas(texto: str) -> dict:
    return dict(par.split("=", 1) for par in texto.split(","))


@given("el chart del Proyecto Final del curso y sus imágenes cargadas en el clúster")
def chart_del_curso(rutas_k8s):
    chart = rutas_k8s.fork / "proyecto-final" / "chart" / "kubecafe-express"
    assert (chart / "Chart.yaml").is_file(), f"no encuentro el chart en {chart}; exporta FORK"


@given(parsers.parse('el Proyecto Final "{reto}" en un namespace con PSS restricted'))
def proyecto_restringido(actor_k8s, caso_k8s, rutas_k8s, request, reto):
    chart = rutas_k8s.fork / "proyecto-final" / "chart" / "kubecafe-express"
    marcas = {m.name for m in request.node.iter_markers()}
    tipo = next((t for t in ("negativa", "positiva", "mutante") if t in marcas), "positiva")
    caso_k8s.slug = re.sub(r"[^a-z0-9]+", "-", request.node.name.removeprefix("test_").split("_", 3)[-1].lower())[:20].strip("-")
    caso_k8s.preparar(reto, f"{tipo}-{caso_k8s.slug}" if tipo != "mutante" else f"positiva-{caso_k8s.slug}", chart,
                      REQUISITOS[reto[:2]])
    actor_k8s.attempts_to(CreateRestrictedNamespace(caso_k8s.namespace))
    caso_k8s.namespace_creado = True


@given(parsers.parse('le reintroduzco al chart el defecto "{defecto}"'))
def reintroducir_defecto(actor_k8s, caso_k8s, defecto):
    caso_k8s.volver_mutante(f"{defecto}-{caso_k8s.slug}")
    actor_k8s.attempts_to(ReintroducirDefecto(caso_k8s.contexto, defecto))
    caso_k8s.comandos.append(f"defecto {defecto} sobre una copia del chart")


@when(parsers.parse('creo un namespace externo sin políticas con el Pod "{pod}"'))
def namespace_externo(actor_k8s, caso_k8s, request, pod):
    caso_k8s.externo = f"{caso_k8s.namespace}-ext"[:63]
    actor_k8s.attempts_to(CreatePlainNamespace(caso_k8s.externo))
    request.addfinalizer(lambda: actor_k8s.ability_to(UseKubectl).run(
        "delete", "ns", caso_k8s.externo, "--ignore-not-found=true", "--wait=false"))
    actor_k8s.attempts_to(StartPod(caso_k8s.externo, pod, {"app": "externo"}))


@when(parsers.parse("lo instalo con helm esperando hasta {segundos:d} segundos"))
def instalar(actor_k8s, caso_k8s, segundos):
    tarea = HelmInstallWait(caso_k8s.contexto, caso_k8s.namespace, segundos)
    actor_k8s.attempts_to(tarea)
    caso_k8s.instalacion = tarea.result
    caso_k8s.comandos.append(tarea.command)


@when("corro helm test")
def correr_helm_test(actor_k8s, caso_k8s):
    tarea = HelmTest(RELEASE, caso_k8s.namespace)
    actor_k8s.attempts_to(tarea)
    caso_k8s.helm_test = tarea.result
    caso_k8s.comandos.append(tarea.command)


@when(parsers.parse('levanto el Pod "{pod}" con la imagen "{imagen}" y las etiquetas "{etiquetas}"'))
def levantar_pod(actor_k8s, caso_k8s, pod, imagen, etiquetas):
    actor_k8s.attempts_to(StartPod(caso_k8s.namespace, pod, _etiquetas(etiquetas), imagen))
    caso_k8s.comandos.append(f"kubectl run {pod} --image={imagen} --labels={etiquetas} (PSS restricted)")


@when(parsers.parse('levanto el Pod "{pod}" que escucha en el puerto 8080 con las etiquetas "{etiquetas}"'))
def levantar_oyente(actor_k8s, caso_k8s, pod, etiquetas):
    actor_k8s.attempts_to(StartPod(caso_k8s.namespace, pod, _etiquetas(etiquetas), command=ESCUCHA_8080))
    espera = WaitListening(caso_k8s.namespace, pod, 8080)
    actor_k8s.attempts_to(espera)
    caso_k8s.comandos.append(f"kubectl run {pod} httpd -p 8080 --labels={etiquetas}")
    assert espera.listening, f"el Pod {pod} nunca llegó a escuchar en el 8080"


@when("escalo la Caja a 0 réplicas")
def caja_a_cero(actor_k8s, caso_k8s):
    actor_k8s.attempts_to(ScaleDeployment(caso_k8s.namespace, "kubecafe-caja", 0))
    caso_k8s.comandos.append("kubectl scale deployment/kubecafe-caja --replicas=0")


@when(parsers.parse("pulso Hora Pico {veces:d} veces desde el Pod \"{pod}\""))
def hora_pico(actor_k8s, caso_k8s, veces, pod):
    codigos = [actor_k8s.asks_for(HttpFromPod(caso_k8s.namespace, pod, "http://kubecafe-mostrador/api/rush",
                                              "POST", "{}"))[0] for _ in range(veces)]
    caso_k8s.rush = codigos
    caso_k8s.comandos.append(f"curl -X POST http://kubecafe-mostrador/api/rush x{veces}")
    assert codigos == ["201"] * veces, f"Hora Pico no respondió 201 siempre: {codigos}"


@when(parsers.parse('escalo los Baristas de 1 a {n:d} y espero a que terminen los {total:d} pedidos desde "{pod}"'))
def escalar_baristas(actor_k8s, caso_k8s, n, total, pod):
    actor_k8s.attempts_to(ScaleDeployment(caso_k8s.namespace, "kubecafe-barista", n))
    espera = WaitOrdersDone(caso_k8s.namespace, pod, total)
    actor_k8s.attempts_to(espera)
    caso_k8s.pedidos = espera.orders
    caso_k8s.comandos.append(f"kubectl scale deployment/kubecafe-barista --replicas={n}; GET /api/orders hasta {total} 'listo'")


@when(parsers.parse('hago un pedido a nombre de "{cliente}" desde el Pod "{pod}"'))
def hacer_pedido(actor_k8s, caso_k8s, cliente, pod):
    cuerpo = json.dumps({"customer": cliente, "drink": "Tinto"})
    codigo, _ = actor_k8s.asks_for(HttpFromPod(caso_k8s.namespace, pod, "http://kubecafe-mostrador/api/orders",
                                               "POST", cuerpo))
    caso_k8s.codigo_pedido = codigo
    caso_k8s.comandos.append("curl -X POST http://kubecafe-mostrador/api/orders")
    assert codigo == "201", f"el pedido no se creó: HTTP {codigo}"


@when(parsers.parse('borro el Pod "{nombre}" y espero a que vuelva'))
def borrar_y_esperar(actor_k8s, caso_k8s, nombre):
    actor_k8s.attempts_to(DeletePodAndWait(caso_k8s.namespace, nombre))
    caso_k8s.comandos.append(f"kubectl delete pod {nombre}; kubectl wait --for=condition=Ready pod/{nombre}")


@when(parsers.parse('intento conectarme desde "{pod}" a "{destino}" por TCP'))
def conectar(actor_k8s, caso_k8s, pod, destino):
    host, puerto = destino.rsplit(":", 1)
    pregunta = TcpConnects(caso_k8s.namespace, pod, host, int(puerto))
    caso_k8s.conecta = actor_k8s.asks_for(pregunta)
    caso_k8s.comandos.append(pregunta.command)


@when(parsers.parse('intento conectarme desde el namespace externo con "{pod}" al Pod "{victima}"'))
def conectar_desde_externo(actor_k8s, caso_k8s, pod, victima):
    ip = actor_k8s.asks_for(PodIP(caso_k8s.namespace, victima))
    pregunta = TcpConnects(caso_k8s.externo, pod, ip, 8080)
    caso_k8s.conecta = actor_k8s.asks_for(pregunta)
    caso_k8s.comandos.append(f"kubectl exec -n <externo> {pod} -- nc -zv -w 4 <IP de {victima}> 8080")


@when(parsers.parse('llamo con POST a "{url}" desde el Pod "{pod}"'))
def llamar_post(actor_k8s, caso_k8s, url, pod):
    pregunta = HttpFromPod(caso_k8s.namespace, pod, url, "POST", "{}")
    caso_k8s.codigo, _ = actor_k8s.asks_for(pregunta)
    caso_k8s.comandos.append(pregunta.command)


@when("intento crear un Pod privilegiado y root")
def pod_privilegiado(actor_k8s, caso_k8s):
    tarea = TryPrivilegedPod(caso_k8s.namespace)
    actor_k8s.attempts_to(tarea)
    caso_k8s.privilegiado = tarea.result
    caso_k8s.comandos.append("kubectl run pod-inseguro --overrides=privileged+runAsUser:0")


@then("la instalación termina bien")
def instalacion_ok(caso_k8s):
    rc = caso_k8s.instalacion.returncode
    caso_k8s.comprobar("", "CUMPLE (helm install --wait: todo el Release Ready)", f"exit={rc}", rc == 0)


@then("la instalación no llega a Ready")
def instalacion_no_ready(caso_k8s):
    rc = caso_k8s.instalacion.returncode
    caso_k8s.comprobar("", "NO CUMPLE (helm install --wait vence el plazo)", f"exit={rc}", rc != 0)


@then("la Caja no tiene réplicas listas")
def caja_sin_listas(actor_k8s, caso_k8s):
    pregunta = DeploymentReadyReplicas(caso_k8s.namespace, "kubecafe-caja")
    listas = actor_k8s.asks_for(pregunta)
    caso_k8s.comprobar(pregunta.command, "NO CUMPLE (Caja sin réplicas Ready)", f"readyReplicas={listas!r}",
                       listas in ("", "0"))


@then("helm test termina bien")
def helm_test_ok(caso_k8s):
    rc = caso_k8s.helm_test.returncode
    caso_k8s.comprobar("", "CUMPLE (helm test Phase: Succeeded)", f"exit={rc}", rc == 0)


@then("helm test falla")
def helm_test_falla(caso_k8s):
    rc = caso_k8s.helm_test.returncode
    caso_k8s.comprobar("", "NO CUMPLE (helm test Phase: Failed)", f"exit={rc}", rc != 0)


@then(parsers.parse("los {total:d} pedidos quedan listos y cada uno lo prepara un solo Barista"))
def pedidos_sin_duplicar(actor_k8s, caso_k8s, total):
    pedidos = caso_k8s.pedidos
    ids = [p["id"] for p in pedidos]
    listos = sum(p["status"] == "listo" for p in pedidos)
    reclamos = actor_k8s.asks_for(BaristaClaims(caso_k8s.namespace))
    duplicados = sorted({i for i in reclamos if reclamos.count(i) > 1})
    cumple = len(ids) == total and len(set(ids)) == total and listos == total \
        and sorted(reclamos) == sorted(ids) and not duplicados
    caso_k8s.comprobar("kubectl logs -l app=kubecafe-barista", f"CUMPLE ({total} pedidos listos, cada id preparado 1 vez)",
                       f"pedidos={len(ids)} listos={listos} reclamos={len(reclamos)} duplicados={duplicados}", cumple)


@then(parsers.parse("lo prepararon al menos {minimo:d} Baristas distintos"))
def baristas_distintos(caso_k8s, minimo):
    baristas = {p["barista_pod"] for p in caso_k8s.pedidos}
    caso_k8s.comprobar("", f"CUMPLE (>= {minimo} Pods barista distintos)", f"baristas={len(baristas)}",
                       len(baristas) >= minimo)


@then(parsers.parse('el pedido de "{cliente}" sigue en el tablero'))
def pedido_sigue(actor_k8s, caso_k8s, cliente):
    pedidos = actor_k8s.asks_for(Orders(caso_k8s.namespace, CLIENTE, intentos=12))
    esta = any(p["customer"] == cliente for p in pedidos)
    caso_k8s.comprobar("curl http://kubecafe-mostrador/api/orders", "CUMPLE (el pedido sobrevive al borrado del Pod)",
                       f"pedidos={len(pedidos)} esta={esta}", esta)


@then(parsers.parse('el pedido de "{cliente}" ya no está en el tablero'))
def pedido_perdido(actor_k8s, caso_k8s, cliente):
    pedidos = actor_k8s.asks_for(Orders(caso_k8s.namespace, CLIENTE, intentos=12))
    esta = any(p["customer"] == cliente for p in pedidos)
    caso_k8s.comprobar("curl http://kubecafe-mostrador/api/orders", "NO CUMPLE (el pedido se perdió con el Pod)",
                       f"pedidos={len(pedidos)} esta={esta}", not esta)


@then(parsers.parse('el PVC "{pvc}" está {fase}'))
def pvc_en_fase(actor_k8s, caso_k8s, pvc, fase):
    pregunta = PvcPhase(caso_k8s.namespace, pvc)
    real = actor_k8s.asks_for(pregunta)
    caso_k8s.comprobar(pregunta.command, f"fase {fase}", f"fase={real}", real == fase)


@then(parsers.parse('no existe el PVC "{pvc}"'))
def pvc_no_existe(actor_k8s, caso_k8s, pvc):
    pregunta = PvcPhase(caso_k8s.namespace, pvc)
    real = actor_k8s.asks_for(pregunta)
    caso_k8s.comprobar(pregunta.command, "NO CUMPLE (sin PVC)", f"fase={real}", real == "sin-pvc")


@then("la conexión TCP expira sin abrirse")
def conexion_bloqueada(caso_k8s):
    caso_k8s.comprobar("", "CUMPLE (bloqueada por NetworkPolicy: nc -w 4 sin conectar)", f"conecta={caso_k8s.conecta}",
                       caso_k8s.conecta is False)


@then("la conexión TCP se abre")
def conexion_abierta(caso_k8s):
    caso_k8s.comprobar("", "la conexión TCP se abre", f"conecta={caso_k8s.conecta}", caso_k8s.conecta is True)


@then(parsers.parse("el Mostrador responde HTTP {codigo}"))
def mostrador_responde(caso_k8s, codigo):
    caso_k8s.comprobar("", f"HTTP {codigo}", f"HTTP {caso_k8s.codigo}", caso_k8s.codigo == codigo)


@then("el API Server lo rechaza por Pod Security")
def rechazado_por_pss(caso_k8s):
    r = caso_k8s.privilegiado
    cumple = r.returncode != 0 and "violates PodSecurity" in r.stderr
    caso_k8s.comprobar("", "CUMPLE (Forbidden: violates PodSecurity restricted)",
                       f"exit={r.returncode} violates_PodSecurity={'violates PodSecurity' in r.stderr}", cumple)


@then("ningún Pod del Release corre con UID 0")
def sin_uid_cero(actor_k8s, caso_k8s):
    usuarios = actor_k8s.asks_for(ReleasePodUsers(caso_k8s.namespace))
    en_cero = [pod for pod, uid in usuarios if uid == "0"]
    caso_k8s.comprobar("kubectl get pods -l release=kubecafe -o jsonpath=runAsUser", "CUMPLE (ningún Pod con runAsUser 0)",
                       f"pods={len(usuarios)} con_uid_0={en_cero}", bool(usuarios) and not en_cero)
