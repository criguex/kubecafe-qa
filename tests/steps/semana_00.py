"""Pasos en español de la semana 00: cada frase del Gherkin es una tarea o una pregunta del actor."""
from __future__ import annotations

from pytest_bdd import given, parsers, then, when

from screenplay import (BuildImage, ContainerRunning, FileReadable, HttpBody, HttpStatus, Mutate, RunContainer,
                        UserId, Wait)


@given("el fork del curso con los retos de la semana 00")
def fork_con_retos(rutas):
    assert rutas.original.is_dir(), f"no encuentro los retos originales en {rutas.original}; exporta FORK"
    assert rutas.corregido.is_dir(), f"no encuentro las soluciones en {rutas.corregido}; exporta FORK"


@given(parsers.parse('el reto "{reto}" tal como viene en el curso'))
def reto_original(caso, rutas, reto):
    caso.preparar(reto, "negativa", rutas.original / reto, f"$FORK/semana-00-fundamentos-docker/2.reto-roto/{reto}")


@given(parsers.parse('el reto "{reto}" con mi solución'))
def reto_corregido(caso, rutas, reto):
    caso.preparar(reto, "positiva", rutas.corregido / reto,
                  f"$FORK/aportes-comunidad/soluciones-retos/criguex/semana-00/{reto}")


@given(parsers.parse('le reintroduzco el defecto en "{archivo}":'))
def reintroducir_defecto(actor, caso, archivo, datatable):
    caso.volver_mutante()
    for antes, despues in datatable[1:]:
        actor.attempts_to(Mutate(caso.contexto / archivo, antes, despues))
        caso.comandos.append(f"mutate_line.py {archivo} '{antes}' -> '{despues}'")


@given(parsers.parse('le borro el archivo "{archivo}"'))
def borrar_archivo(actor, caso, archivo):
    caso.volver_mutante()
    actor.attempts_to(Mutate.remove(caso.contexto / archivo))
    caso.comandos.append(f"rm {archivo}")


@when("construyo la imagen")
def construir_imagen(actor, caso):
    actor.attempts_to(BuildImage(caso.imagen, caso.contexto))


@when(parsers.parse("arranco el contenedor con el puerto {host:d} hacia el {interno:d}"))
def arrancar_contenedor(actor, caso, host, interno):
    tarea = RunContainer(caso.contenedor, caso.imagen, host, interno)
    caso.puerto, caso.arrancado = host, True
    actor.attempts_to(tarea)
    caso.comandos.append(tarea.command)


@when(parsers.parse("espero {segundos:d} segundos"))
def esperar(actor, caso, segundos):
    actor.attempts_to(Wait(segundos))
    caso.comandos.append(f"sleep {segundos}")


@when("pregunto con qué usuario corre el contenedor")
def preguntar_usuario(actor, caso):
    pregunta = UserId(caso.imagen)
    caso.respuesta = actor.asks_for(pregunta)
    caso.comandos.append(pregunta.command)


@when(parsers.parse('intento leer "{ruta}" dentro del contenedor'))
def leer_archivo(actor, caso, ruta):
    pregunta = FileReadable(caso.imagen, ruta)
    caso.respuesta = actor.asks_for(pregunta)
    caso.comandos.append(pregunta.command)


@then("el contenedor ya no está corriendo")
def contenedor_apagado(actor, caso):
    pregunta = ContainerRunning(caso.contenedor)
    corriendo = actor.asks_for(pregunta)
    caso.comprobar(pregunta.command, "Running=false", f"Running={corriendo}", corriendo == "false")


def cumple_contenedor_vivo(corriendo: str) -> bool:
    """La aserción de la positiva (reto 01): el contenedor debe seguir corriendo."""
    return corriendo == "true"


@then("el contenedor sigue corriendo")
def contenedor_vivo(actor, caso):
    pregunta = ContainerRunning(caso.contenedor)
    corriendo = actor.asks_for(pregunta)
    caso.comprobar(pregunta.command, "Running=true", f"Running={corriendo}", cumple_contenedor_vivo(corriendo))


@then("la app no responde por HTTP")
def app_no_responde(actor, caso):
    pregunta = HttpStatus(f"http://localhost:{caso.puerto}")
    codigo = actor.asks_for(pregunta)
    caso.comprobar(pregunta.command, "http=000 (sin respuesta)", f"http={codigo}", codigo == "000")


def cumple_http(codigo: str, esperado: str) -> bool:
    """La aserción de la positiva (retos 02 y 05): el código HTTP debe ser el esperado (200)."""
    return codigo == esperado


@then(parsers.parse("la app responde con el código HTTP {esperado}"))
def app_responde(actor, caso, esperado):
    pregunta = HttpStatus(f"http://localhost:{caso.puerto}")
    codigo = actor.asks_for(pregunta)
    caso.comprobar(pregunta.command, f"http={esperado}", f"http={codigo}", cumple_http(codigo, esperado))


def cumple_pagina_contiene(cuerpo: str, texto: str) -> bool:
    """La aserción de las positivas 01 y 03: la app sirve su propia página, no la de otro proceso."""
    return texto in cuerpo


@then(parsers.parse('la página contiene "{texto}"'))
def pagina_contiene(actor, caso, texto):
    pregunta = HttpBody(f"http://localhost:{caso.puerto}")
    cuerpo = actor.asks_for(pregunta)
    caso.comprobar(pregunta.command, f"cuerpo con «{texto}»", f"cuerpo={cuerpo.strip()[:120]!r}",
                   cumple_pagina_contiene(cuerpo, texto))


@then("el usuario es root")
def usuario_root(caso):
    uid = caso.respuesta
    caso.comprobar("", "uid=0 (root)", f"uid={uid}", uid == "0")


def cumple_usuario_no_root(uid: str) -> bool:
    """La aserción de la positiva (reto 03): el uid no puede ser vacío ni 0 (root)."""
    return uid not in ("", "0")


@then("el usuario no es root")
def usuario_sin_privilegios(caso):
    uid = caso.respuesta
    caso.comprobar("", "uid distinto de 0", f"uid={uid}", cumple_usuario_no_root(uid))


@then("el archivo se puede leer")
def archivo_presente(caso):
    salida = caso.respuesta
    caso.comprobar("", "exit=0 (el .env está en la imagen)", f"exit={salida}", salida == 0)


def cumple_archivo_ausente(salida: int) -> bool:
    """La aserción de la positiva (reto 04): el .env no debe estar en la imagen (exit != 0)."""
    return salida != 0


@then("el archivo no existe dentro de la imagen")
def archivo_ausente(caso):
    salida = caso.respuesta
    caso.comprobar("", "exit distinto de 0 (no hay .env)", f"exit={salida}", cumple_archivo_ausente(salida))


def cumple_archivo_presente(salida: int) -> bool:
    """La aserción de la positiva (reto 04): el COPY explícito sí deja app.py en la imagen (exit 0)."""
    return salida == 0


@then(parsers.parse('el archivo "{ruta}" sí está dentro de la imagen'))
def archivo_copiado(actor, caso, ruta):
    pregunta = FileReadable(caso.imagen, ruta)
    salida = actor.asks_for(pregunta)
    caso.comprobar(pregunta.command, f"exit=0 ({ruta} está en la imagen)", f"exit={salida}",
                   cumple_archivo_presente(salida))
