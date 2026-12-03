# language: es
@semana_00
Característica: Semana 00, Docker: cada reto se prueba tres veces
  Una prueba solo sirve si falla cuando debe. Por eso cada reto corre tres casos con la
  misma pregunta: el archivo roto del curso tiene que fallar (negativa), mi solución tiene
  que pasar (positiva) y una copia de mi solución con el defecto puesto de nuevo tiene que
  volver a fallar (mutante). Si el mutante pasa, la prueba está ciega.

  Antecedentes:
    Dado el fork del curso con los retos de la semana 00

  # Reto 01: Nginx tiene que quedarse en primer plano, porque es el PID 1 del contenedor.

  @negativa
  Escenario: Reto 01 negativa: el original se apaga solo
    Dado el reto "01-dockerfile-roto" tal como viene en el curso
    Cuando construyo la imagen
    Y arranco el contenedor con el puerto 18101 hacia el 80
    Y espero 3 segundos
    Entonces el contenedor ya no está corriendo

  @positiva
  Escenario: Reto 01 positiva: con daemon off sigue vivo
    Dado el reto "01-dockerfile-roto" con mi solución
    Cuando construyo la imagen
    Y arranco el contenedor con el puerto 18101 hacia el 80
    Y espero 3 segundos
    Entonces el contenedor sigue corriendo
    Y la app responde con el código HTTP 200
    Y la página contiene "lograste mantener con vida el contenedor"

  @mutante
  Escenario: Reto 01 mutante: sin daemon off se vuelve a apagar
    Dado el reto "01-dockerfile-roto" con mi solución
    Y le reintroduzco el defecto en "Dockerfile":
      | antes                              | despues       |
      | CMD ["nginx", "-g", "daemon off;"] | CMD ["nginx"] |
    Cuando construyo la imagen
    Y arranco el contenedor con el puerto 18101 hacia el 80
    Y espero 3 segundos
    Entonces el contenedor ya no está corriendo

  # Reto 02: la app necesita APP_SECRET_TOKEN; sin ella termina con sys.exit(1).

  @negativa
  Escenario: Reto 02 negativa: sin el token la app no responde
    Dado el reto "02-variable-entorno-faltante" tal como viene en el curso
    Cuando construyo la imagen
    Y arranco el contenedor con el puerto 18102 hacia el 8080
    Y espero 2 segundos
    Entonces la app no responde por HTTP

  @positiva
  Escenario: Reto 02 positiva: con el ENV por defecto responde 200
    Dado el reto "02-variable-entorno-faltante" con mi solución
    Cuando construyo la imagen
    Y arranco el contenedor con el puerto 18102 hacia el 8080
    Y espero 2 segundos
    Entonces la app responde con el código HTTP 200

  @mutante
  Escenario: Reto 02 mutante: con el ENV comentado no responde
    Dado el reto "02-variable-entorno-faltante" con mi solución
    Y le reintroduzco el defecto en "Dockerfile":
      | antes                                        | despues                                        |
      | ENV APP_SECRET_TOKEN="token-local-dev-12345" | # ENV APP_SECRET_TOKEN="token-local-dev-12345" |
    Cuando construyo la imagen
    Y arranco el contenedor con el puerto 18102 hacia el 8080
    Y espero 2 segundos
    Entonces la app no responde por HTTP

  # Reto 03: el proceso no puede correr como root (id -u distinto de 0).

  @negativa
  Escenario: Reto 03 negativa: el original corre como root
    Dado el reto "03-contenedor-como-root" tal como viene en el curso
    Cuando construyo la imagen
    Y pregunto con qué usuario corre el contenedor
    Entonces el usuario es root

  @positiva
  Escenario: Reto 03 positiva: con USER appuser no es root y la app lo confirma
    Dado el reto "03-contenedor-como-root" con mi solución
    Cuando construyo la imagen
    Y pregunto con qué usuario corre el contenedor
    Y arranco el contenedor con el puerto 18103 hacia el 8080
    Y espero 2 segundos
    Entonces el usuario no es root
    Y la página contiene "EXCELENTE: El contenedor corre con un usuario sin privilegios"

  @mutante
  Escenario: Reto 03 mutante: sin USER vuelve a ser root
    Dado el reto "03-contenedor-como-root" con mi solución
    Y le reintroduzco el defecto en "Dockerfile":
      | antes        | despues        |
      | USER appuser | # USER appuser |
    Cuando construyo la imagen
    Y pregunto con qué usuario corre el contenedor
    Entonces el usuario es root

  # Reto 04: el archivo .env con secretos no puede quedar dentro de la imagen.
  # El arreglo tiene dos capas (.dockerignore y COPY explícito); el mutante rompe las dos.

  @negativa
  Escenario: Reto 04 negativa: el original trae el .env adentro
    Dado el reto "04-dockerignore-y-archivos-secretos" tal como viene en el curso
    Cuando construyo la imagen
    Y intento leer ".env" dentro del contenedor
    Entonces el archivo se puede leer

  @positiva
  Escenario: Reto 04 positiva: la imagen corregida no trae el .env pero sí app.py
    Dado el reto "04-dockerignore-y-archivos-secretos" con mi solución
    Cuando construyo la imagen
    Y intento leer ".env" dentro del contenedor
    Entonces el archivo no existe dentro de la imagen
    Y el archivo "app.py" sí está dentro de la imagen

  @mutante
  Escenario: Reto 04 mutante: sin .dockerignore vuelve la fuga
    Dado el reto "04-dockerignore-y-archivos-secretos" con mi solución
    Y le borro el archivo ".dockerignore"
    Y le reintroduzco el defecto en "Dockerfile":
      | antes                                  | despues                           |
      | COPY --chown=appuser:appgroup app.py . | COPY --chown=appuser:appgroup . . |
    Cuando construyo la imagen
    Y intento leer ".env" dentro del contenedor
    Entonces el archivo se puede leer

  # Reto 05: la app tiene que escuchar en 0.0.0.0:8080 para recibir el tráfico de -p.

  @negativa
  Escenario: Reto 05 negativa: escucha solo por dentro y no contesta
    Dado el reto "05-puerto-y-host-desalineado" tal como viene en el curso
    Cuando construyo la imagen
    Y arranco el contenedor con el puerto 18105 hacia el 8080
    Y espero 2 segundos
    Entonces la app no responde por HTTP

  @positiva
  Escenario: Reto 05 positiva: escuchando hacia afuera responde 200
    Dado el reto "05-puerto-y-host-desalineado" con mi solución
    Cuando construyo la imagen
    Y arranco el contenedor con el puerto 18105 hacia el 8080
    Y espero 2 segundos
    Entonces la app responde con el código HTTP 200

  @mutante
  Escenario: Reto 05 mutante: con HOST de loopback no contesta
    Dado el reto "05-puerto-y-host-desalineado" con mi solución
    Y le reintroduzco el defecto en "app.py":
      | antes            | despues            |
      | HOST = "0.0.0.0" | HOST = "127.0.0.1" |
    Cuando construyo la imagen
    Y arranco el contenedor con el puerto 18105 hacia el 8080
    Y espero 2 segundos
    Entonces la app no responde por HTTP
