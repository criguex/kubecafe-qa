# language: es
@semana_05
Característica: Semana 05, Operación, Límites y Seguridad: cada reto se prueba tres veces
  Una prueba solo sirve si falla cuando debe. Por eso cada reto corre tres casos con la misma
  pregunta: el manifiesto roto del curso tiene que fallar (negativa), mi solución tiene que
  pasar (positiva) y una copia de mi solución con el defecto puesto de nuevo tiene que volver
  a fallar (mutante). Si el mutante pasa, la prueba está ciega.

  Antecedentes:
    Dado el fork del curso con los retos de la semana 05

  @positiva
  Escenario: Chequeo estático: las 4 soluciones corregidas pasan yamllint
    Dado las soluciones corregidas de la semana 05
    Cuando les aplico yamllint al directorio completo
    Entonces yamllint no reporta errores

  # Reto 01: la livenessProbe apunta a /ruta-inexistente-999 (404); nginx nunca se ve Healthy
  # y el Pod entra en reinicios sostenidos. Se corrige a path: /.

  @negativa
  Escenario: Reto 01 negativa: la ruta rota de la liveness probe deja el Pod inestable
    Dado el reto "01-liveness-probe-ruta-rota" tal como viene en el curso
    Cuando aplico el manifiesto
    Y espero 20 segundos
    Y mido el Pod "reto-01-probe"
    Entonces el Pod "reto-01-probe" no queda Ready sin reinicios

  @positiva
  Escenario: Reto 01 positiva: con la ruta corregida el Pod queda Ready y estable
    Dado el reto "01-liveness-probe-ruta-rota" con mi solución
    Cuando aplico el manifiesto
    Y espero 20 segundos
    Y mido el Pod "reto-01-probe"
    Entonces el Pod "reto-01-probe" queda Ready sin reinicios
    Cuando le aplico un dry-run server al manifiesto corregido
    Entonces el dry-run server no tiene errores

  @mutante
  Escenario: Reto 01 mutante: revertir la ruta de la liveness probe lo vuelve a romper
    Dado el reto "01-liveness-probe-ruta-rota" con mi solución
    Y le reintroduzco el defecto "path" en líneas exactas del manifiesto:
      | linea | antes | despues |
      | 24 | path: / | path: /ruta-inexistente-999 |
    Cuando aplico el manifiesto
    Y espero 20 segundos
    Y mido el Pod "reto-01-probe"
    Entonces el Pod "reto-01-probe" no queda Ready sin reinicios

  # Reto 02: limits.memory: 8Mi es insuficiente para un proceso de ~24Mi -> OOMKilled. Se
  # corrige a 32Mi (en requests Y limits: requests no puede superar limits).

  @negativa
  Escenario: Reto 02 negativa: el límite de memoria bajo termina en OOMKilled
    Dado el reto "02-pod-oomkilled-limite-bajo" tal como viene en el curso
    Cuando aplico el manifiesto
    Y espero 20 segundos
    Y mido el Pod "reto-02-oom"
    Y pregunto la razón de terminación del Pod "reto-02-oom"
    Entonces el Pod "reto-02-oom" no queda estable sin OOMKilled

  @positiva
  Escenario: Reto 02 positiva: con 32Mi el Pod queda estable sin OOMKilled
    Dado el reto "02-pod-oomkilled-limite-bajo" con mi solución
    Cuando aplico el manifiesto
    Y espero 35 segundos
    Y mido el Pod "reto-02-oom"
    Y pregunto la razón de terminación del Pod "reto-02-oom"
    Entonces el Pod "reto-02-oom" queda estable sin OOMKilled
    Cuando le aplico un dry-run server al manifiesto corregido
    Entonces el dry-run server no tiene errores

  @mutante
  Escenario: Reto 02 mutante: revertir el límite de memoria a 8Mi lo vuelve a OOMKillear
    Dado el reto "02-pod-oomkilled-limite-bajo" con mi solución
    Y le reintroduzco el defecto "memoria" en líneas exactas del manifiesto:
      | linea | antes | despues |
      | 22 | memory: "32Mi" | memory: "8Mi" |
      | 32 | memory: "32Mi" | memory: "8Mi" |
    Cuando aplico el manifiesto
    Y espero 20 segundos
    Y mido el Pod "reto-02-oom"
    Y pregunto la razón de terminación del Pod "reto-02-oom"
    Entonces el Pod "reto-02-oom" no queda estable sin OOMKilled

  # Reto 03: nginx:alpine corre como root, bloqueado por runAsNonRoot:true
  # (CreateContainerConfigError). Se corrige con nginxinc/nginx-unprivileged:alpine (puerto 8080).

  @negativa
  Escenario: Reto 03 negativa: la imagen root bloqueada por runAsNonRoot nunca llega a Ready
    Dado el reto "03-security-context-root-bloqueado" tal como viene en el curso
    Cuando aplico el manifiesto
    Y espero 15 segundos
    Y mido si el Pod "reto-03-nonroot" está Ready
    Entonces el Pod "reto-03-nonroot" no está Ready

  @positiva
  Escenario: Reto 03 positiva: con la imagen sin privilegios el Pod queda Ready y responde 200
    Dado el reto "03-security-context-root-bloqueado" con mi solución
    Cuando aplico el manifiesto
    Y espero 15 segundos
    Y mido si el Pod "reto-03-nonroot" está Ready
    Y arranco un Pod cliente curl y pido http://<podIP-de-"reto-03-nonroot">:8080/
    Entonces el Pod "reto-03-nonroot" está Ready y responde 200
    Cuando le aplico un dry-run server al manifiesto corregido
    Entonces el dry-run server no tiene errores

  @mutante
  Escenario: Reto 03 mutante: revertir la imagen a nginx:alpine lo vuelve a bloquear
    Dado el reto "03-security-context-root-bloqueado" con mi solución
    Y le reintroduzco el defecto "imagen" en líneas exactas del manifiesto:
      | linea | antes | despues |
      | 21 | image: nginxinc/nginx-unprivileged:alpine | image: nginx:alpine |
    Cuando aplico el manifiesto
    Y espero 15 segundos
    Y mido si el Pod "reto-03-nonroot" está Ready
    Entonces el Pod "reto-03-nonroot" no está Ready

  # Reto 04: RBAC en el namespace 'default' (fijo en el propio archivo del reto, no se crea
  # ni se borra namespace). El Role original da permiso sobre configmaps/create en vez de
  # pods/get,list.

  @negativa
  Escenario: Reto 04 negativa: el Role sobre configmaps no deja listar pods
    Dado los objetos RBAC del reto 04 recién limpiados
    Y el reto "04-rbac-permisos-insuficientes" tal como viene en el curso, en el namespace default
    Cuando aplico el manifiesto
    Y espero 3 segundos
    Entonces el ServiceAccount no puede "list" pods en "default"

  @positiva
  Escenario: Reto 04 positiva: con el Role sobre pods el ServiceAccount puede get y list
    Dado el reto "04-rbac-permisos-insuficientes" con mi solución, en el namespace default
    Cuando aplico el manifiesto
    Y espero 3 segundos
    Entonces el ServiceAccount puede "list" y "get" pods en "default"
    Cuando le aplico un dry-run server al manifiesto corregido
    Entonces el dry-run server no tiene errores

  @mutante
  Escenario: Reto 04 mutante: revertir el Role a configmaps/create lo vuelve a bloquear
    Dado el reto "04-rbac-permisos-insuficientes" con mi solución, en el namespace default
    Y le reintroduzco el defecto "rbac" en líneas exactas del manifiesto:
      | linea | antes | despues |
      | 24 | resources: ["pods"] | resources: ["configmaps"] |
      | 25 | verbs: ["get", "list"] | verbs: ["create"] |
    Cuando aplico el manifiesto
    Y espero 3 segundos
    Entonces el ServiceAccount no puede "list" pods en "default"
