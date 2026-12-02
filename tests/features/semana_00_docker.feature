# language: es
# Arnes de Gherkin (pytest-bdd) para Semana 00 - Docker Fundamentos
# Mapeo directo de ~/k8s/kubecafe-qa/qa/semana-00/run.sh
# 5 retos × 3 casos (negativa, positiva, mutante) = 15 escenarios

@semana_00 @docker @e2e
Característica: Semana 00 - Fundamentos Docker (5 retos)

  Antecedentes:
    Dado que el fork se encuentra en la ruta "$FORK"
    Y que la imagen base "nginx:alpine" está disponible localmente
    Y que la imagen base "python:3.12-alpine" está disponible localmente
    Y que el directorio de evidencias está limpio
    Y que no hay contenedores con prefijo "kcqa-" corriendo

  # ============================================================
  # RETO 01: dockerfile-roto (PID1 / foreground)
  # ============================================================

  @reto_01 @negativa
  Escenario: Reto 01 - Negativa: Contenedor original se apaga solo (CMD sin daemon off)
    # REQ-01: el proceso principal (PID 1) debe correr Nginx en PRIMER PLANO
    Dado que tengo el Dockerfile original del reto "01-dockerfile-roto" en "$ORIG_BASE"
    Y que ejecuto "docker build -t kcqa-01-orig $ORIG_BASE/01-dockerfile-roto"
    Cuando ejecuto "docker run -d -p 18001:80 --name kcqa-01-orig-run kcqa-01-orig"
    Y espero 3 segundos
    Entonces ejecuto "docker inspect -f {{.State.Running}} kcqa-01-orig-run"
    Y el resultado debe ser "false"
    Y registro el resultado como negativa para "01-dockerfile-roto" con estado "PASA"
    Finalmente limpio "docker rm -f kcqa-01-orig-run"

  @reto_01 @positiva
  Escenario: Reto 01 - Positiva: Contenedor corregido permanece corriendo (CMD con daemon off)
    # REQ-01: el proceso principal (PID 1) debe correr Nginx en PRIMER PLANO
    Dado que tengo el Dockerfile corregido del reto "01-dockerfile-roto" en "$FIX_BASE"
    Y que ejecuto "docker build -t kcqa-01-fix $FIX_BASE/01-dockerfile-roto"
    Cuando ejecuto "docker run -d -p 18001:80 --name kcqa-01-fix-run kcqa-01-fix"
    Y espero 3 segundos
    Entonces ejecuto "docker inspect -f {{.State.Running}} kcqa-01-fix-run"
    Y el resultado debe ser "true"
    Y ejecuto "curl -s -o /dev/null -w %{http_code} --max-time 3 http://localhost:18001"
    Y el código HTTP debe ser "200"
    Y registro el resultado como positiva para "01-dockerfile-roto" con estado "PASA"
    Finalmente limpio "docker rm -f kcqa-01-fix-run"

  @reto_01 @mutante
  Escenario: Reto 01 - Mutante: Revertir CMD a ["nginx"] (mutante debe morir)
    # REQ-01: mutante debe fallar igual que el original
    Dado que tengo el Dockerfile corregido del reto "01-dockerfile-roto" en "$FIX_BASE"
    Y que creo una copia temporal del Dockerfile en "$MUT_SCRATCH/01-dockerfile-roto"
    Y que reemplazo en el Dockerfile temporal: 'CMD ["nginx", "-g", "daemon off;"]' con 'CMD ["nginx"]'
    Cuando ejecuto "docker build -t kcqa-01-mut $MUT_SCRATCH/01-dockerfile-roto"
    Y ejecuto "docker run -d -p 18001:80 --name kcqa-01-mut-run kcqa-01-mut"
    Y espero 3 segundos
    Entonces ejecuto "docker inspect -f {{.State.Running}} kcqa-01-mut-run"
    Y el resultado debe ser "false"
    Y registro el resultado como mutante para "01-dockerfile-roto" con estado "PASA"
    Finalmente limpio "docker rm -f kcqa-01-mut-run"

  # ============================================================
  # RETO 02: variable-entorno-faltante (ENV + curl 200)
  # ============================================================

  @reto_02 @negativa
  Escenario: Reto 02 - Negativa: App original falla por falta de APP_SECRET_TOKEN
    # REQ-02: APP_SECRET_TOKEN debe estar disponible (ENV o -e)
    Dado que tengo el Dockerfile original del reto "02-variable-entorno-faltante" en "$ORIG_BASE"
    Y que ejecuto "docker build -t kcqa-02-orig $ORIG_BASE/02-variable-entorno-faltante"
    Cuando ejecuto "docker run -d -p 18002:8080 --name kcqa-02-orig-run kcqa-02-orig"
    Y espero 2 segundos
    Entonces ejecuto "curl -s -o /dev/null -w %{http_code} --max-time 3 http://localhost:18002"
    Y el código HTTP debe ser diferente de "200"
    Y ejecuto "docker logs kcqa-02-orig-run"
    Y el log debe contener "APP_SECRET_TOKEN"
    Y registro el resultado como negativa para "02-variable-entorno-faltante" con estado "PASA"
    Finalmente limpio "docker rm -f kcqa-02-orig-run"

  @reto_02 @positiva
  Escenario: Reto 02 - Positiva: App corregida responde 200 (ENV por defecto)
    # REQ-02: APP_SECRET_TOKEN debe estar disponible como valor por defecto en Dockerfile
    Dado que tengo el Dockerfile corregido del reto "02-variable-entorno-faltante" en "$FIX_BASE"
    Y que ejecuto "docker build -t kcqa-02-fix $FIX_BASE/02-variable-entorno-faltante"
    Cuando ejecuto "docker run -d -p 18002:8080 --name kcqa-02-fix-run kcqa-02-fix"
    Y espero 2 segundos
    Entonces ejecuto "curl -s -o /dev/null -w %{http_code} --max-time 3 http://localhost:18002"
    Y el código HTTP debe ser "200"
    Y registro el resultado como positiva para "02-variable-entorno-faltante" con estado "PASA"
    Finalmente limpio "docker rm -f kcqa-02-fix-run"

  @reto_02 @mutante
  Escenario: Reto 02 - Mutante: Comentar ENV APP_SECRET_TOKEN (mutante debe morir)
    # REQ-02: mutante debe fallar igual que el original
    Dado que tengo el Dockerfile corregido del reto "02-variable-entorno-faltante" en "$FIX_BASE"
    Y que creo una copia temporal del Dockerfile en "$MUT_SCRATCH/02-variable-entorno-faltante"
    Y que reemplazo en el Dockerfile temporal: 'ENV APP_SECRET_TOKEN="token-local-dev-12345"' con '# ENV APP_SECRET_TOKEN="token-local-dev-12345"'
    Cuando ejecuto "docker build -t kcqa-02-mut $MUT_SCRATCH/02-variable-entorno-faltante"
    Y ejecuto "docker run -d -p 18002:8080 --name kcqa-02-mut-run kcqa-02-mut"
    Y espero 2 segundos
    Entonces ejecuto "curl -s -o /dev/null -w %{http_code} --max-time 3 http://localhost:18002"
    Y el código HTTP debe ser diferente de "200"
    Y registro el resultado como mutante para "02-variable-entorno-faltante" con estado "PASA"
    Finalmente limpio "docker rm -f kcqa-02-mut-run"

  # ============================================================
  # RETO 03: contenedor-como-root (id -u != 0)
  # ============================================================

  @reto_03 @negativa
  Escenario: Reto 03 - Negativa: Contenedor original corre como root (uid=0)
    # REQ-03: el proceso debe ejecutarse con un usuario sin privilegios (uid != 0)
    Dado que tengo el Dockerfile original del reto "03-contenedor-como-root" en "$ORIG_BASE"
    Y que ejecuto "docker build -t kcqa-03-orig $ORIG_BASE/03-contenedor-como-root"
    Cuando ejecuto "docker run --rm kcqa-03-orig id -u"
    Entonces el resultado debe ser "0"
    Y registro el resultado como negativa para "03-contenedor-como-root" con estado "PASA"

  @reto_03 @positiva
  Escenario: Reto 03 - Positiva: Contenedor corregido corre como appuser (uid=10001)
    # REQ-03: el proceso debe ejecutarse como usuario sin privilegios (uid != 0)
    Dado que tengo el Dockerfile corregido del reto "03-contenedor-como-root" en "$FIX_BASE"
    Y que ejecuto "docker build -t kcqa-03-fix $FIX_BASE/03-contenedor-como-root"
    Cuando ejecuto "docker run --rm kcqa-03-fix id -u"
    Entonces el resultado debe ser "10001"
    Y ejecuto "docker run -d -p 18003:8080 --name kcqa-03-fix-run kcqa-03-fix"
    Y espero 2 segundos
    Y ejecuto "curl -s -o /dev/null -w %{http_code} --max-time 3 http://localhost:18003"
    Y el código HTTP debe ser "200"
    Y registro el resultado como positiva para "03-contenedor-como-root" con estado "PASA"
    Finalmente limpio "docker rm -f kcqa-03-fix-run"

  @reto_03 @mutante
  Escenario: Reto 03 - Mutante: Quitar "USER appuser" (mutante debe morir)
    # REQ-03: mutante debe volver a uid=0
    Dado que tengo el Dockerfile corregido del reto "03-contenedor-como-root" en "$FIX_BASE"
    Y que creo una copia temporal del Dockerfile en "$MUT_SCRATCH/03-contenedor-como-root"
    Y que reemplazo en el Dockerfile temporal: 'USER appuser' con '# USER appuser'
    Cuando ejecuto "docker build -t kcqa-03-mut $MUT_SCRATCH/03-contenedor-como-root"
    Y ejecuto "docker run --rm kcqa-03-mut id -u"
    Entonces el resultado debe ser "0"
    Y registro el resultado como mutante para "03-contenedor-como-root" con estado "PASA"

  # ============================================================
  # RETO 04: dockerignore-y-archivos-secretos (.env ausente)
  # ============================================================

  @reto_04 @negativa
  Escenario: Reto 04 - Negativa: .env presente en imagen original (fuga de secretos)
    # REQ-04: la imagen NO debe contener .env en sus capas
    Dado que tengo el Dockerfile original del reto "04-dockerignore-y-archivos-secretos" en "$ORIG_BASE"
    Y que ejecuto "docker build -t kcqa-04-orig $ORIG_BASE/04-dockerignore-y-archivos-secretos"
    Cuando ejecuto "docker run --rm kcqa-04-orig cat .env"
    Entonces el exit code debe ser "0"
    Y el resultado debe contener "DATABASE_URL"
    Y registro el resultado como negativa para "04-dockerignore-y-archivos-secretos" con estado "PASA"

  @reto_04 @positiva
  Escenario: Reto 04 - Positiva: .env ausente en imagen corregida (.dockerignore + COPY app.py)
    # REQ-04: la imagen DEBE excluir .env
    Dado que tengo el Dockerfile corregido del reto "04-dockerignore-y-archivos-secretos" en "$FIX_BASE"
    Y que el archivo ".dockerignore" existe en "$FIX_BASE/04-dockerignore-y-archivos-secretos"
    Y que ejecuto "docker build -t kcqa-04-fix $FIX_BASE/04-dockerignore-y-archivos-secretos"
    Cuando ejecuto "docker run --rm kcqa-04-fix cat .env"
    Entonces el exit code debe ser diferente de "0"
    Y el resultado debe contener "No such file"
    Y registro el resultado como positiva para "04-dockerignore-y-archivos-secretos" con estado "PASA"

  @reto_04 @mutante
  Escenario: Reto 04 - Mutante: Quitar .dockerignore + revertir COPY . . (mutante debe morir)
    # REQ-04: mutante debe volver a exponer .env
    Dado que tengo el Dockerfile corregido del reto "04-dockerignore-y-archivos-secretos" en "$FIX_BASE"
    Y que creo una copia temporal del Dockerfile en "$MUT_SCRATCH/04-dockerignore-y-archivos-secretos"
    Y que copio el directorio "$FIX_BASE/04-dockerignore-y-archivos-secretos" a "$MUT_SCRATCH/04-dockerignore-y-archivos-secretos"
    Y que elimino ".dockerignore" en "$MUT_SCRATCH/04-dockerignore-y-archivos-secretos"
    Y que reemplazo en el Dockerfile temporal: 'COPY --chown=appuser:appgroup app.py .' con 'COPY --chown=appuser:appgroup . .'
    Cuando ejecuto "docker build -t kcqa-04-mut $MUT_SCRATCH/04-dockerignore-y-archivos-secretos"
    Y ejecuto "docker run --rm kcqa-04-mut cat .env"
    Entonces el exit code debe ser "0"
    Y el resultado debe contener "DATABASE_URL"
    Y registro el resultado como mutante para "04-dockerignore-y-archivos-secretos" con estado "PASA"

  # ============================================================
  # RETO 05: puerto-y-host-desalineado (curl 200 en el puerto publicado)
  # ============================================================

  @reto_05 @negativa
  Escenario: Reto 05 - Negativa: Contenedor original no responde (HOST=127.0.0.1 rechaza trafico externo)
    # REQ-05: app debe escuchar en 0.0.0.0:8080
    Dado que tengo el Dockerfile original del reto "05-puerto-y-host-desalineado" en "$ORIG_BASE"
    Y que ejecuto "docker build -t kcqa-05-orig $ORIG_BASE/05-puerto-y-host-desalineado"
    Cuando ejecuto "docker run -d -p 18005:8080 --name kcqa-05-orig-run kcqa-05-orig"
    Y espero 2 segundos
    Entonces ejecuto "curl -s -o /dev/null -w %{http_code} --max-time 3 http://localhost:18005"
    Y el código HTTP debe ser diferente de "200"
    Y registro el resultado como negativa para "05-puerto-y-host-desalineado" con estado "PASA"
    Finalmente limpio "docker rm -f kcqa-05-orig-run"

  @reto_05 @positiva
  Escenario: Reto 05 - Positiva: Contenedor corregido responde 200 (HOST=0.0.0.0, PORT=8080)
    # REQ-05: app debe escuchar en 0.0.0.0:8080
    Dado que tengo el Dockerfile corregido del reto "05-puerto-y-host-desalineado" en "$FIX_BASE"
    Y que ejecuto "docker build -t kcqa-05-fix $FIX_BASE/05-puerto-y-host-desalineado"
    Cuando ejecuto "docker run -d -p 18005:8080 --name kcqa-05-fix-run kcqa-05-fix"
    Y espero 2 segundos
    Entonces ejecuto "curl -s -o /dev/null -w %{http_code} --max-time 3 http://localhost:18005"
    Y el código HTTP debe ser "200"
    Y registro el resultado como positiva para "05-puerto-y-host-desalineado" con estado "PASA"
    Finalmente limpio "docker rm -f kcqa-05-fix-run"

  @reto_05 @mutante
  Escenario: Reto 05 - Mutante: Revertir HOST a 127.0.0.1 (mutante debe morir)
    # REQ-05: mutante debe volver a fallar
    Dado que tengo el Dockerfile corregido del reto "05-puerto-y-host-desalineado" en "$FIX_BASE"
    Y que creo una copia temporal en "$MUT_SCRATCH/05-puerto-y-host-desalineado"
    Y que copio el directorio "$FIX_BASE/05-puerto-y-host-desalineado" a "$MUT_SCRATCH/05-puerto-y-host-desalineado"
    Y que reemplazo en el archivo "app.py" temporal: 'HOST = "0.0.0.0"' con 'HOST = "127.0.0.1"'
    Cuando ejecuto "docker build -t kcqa-05-mut $MUT_SCRATCH/05-puerto-y-host-desalineado"
    Y ejecuto "docker run -d -p 18005:8080 --name kcqa-05-mut-run kcqa-05-mut"
    Y espero 2 segundos
    Entonces ejecuto "curl -s -o /dev/null -w %{http_code} --max-time 3 http://localhost:18005"
    Y el código HTTP debe ser diferente de "200"
    Y registro el resultado como mutante para "05-puerto-y-host-desalineado" con estado "PASA"
    Finalmente limpio "docker rm -f kcqa-05-mut-run"
