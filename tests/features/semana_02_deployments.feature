# language: es
@semana_02
Característica: Semana 02, Deployments, Réplicas y Autorreparación: cada reto se prueba tres veces
  Una prueba solo sirve si falla cuando debe. Por eso cada reto corre tres casos con la misma
  pregunta: el manifiesto roto del curso tiene que fallar (negativa), mi solución tiene que
  pasar (positiva) y una copia de mi solución con el defecto puesto de nuevo tiene que volver
  a fallar (mutante). Si el mutante pasa, la prueba está ciega. El reto 02 además corre el
  flujo completo de rollback pedido por el curso: desplegar la versión buena, actualizar en
  caliente a una imagen rota, comprobar que el rollout queda atascado sin tumbar las réplicas
  sanas, y deshacer con "rollout undo".

  Antecedentes:
    Dado el fork del curso con los retos de la semana 02

  @positiva
  Escenario: Chequeo estático: los 4 YAML corregidos pasan dry-run server y yamllint
    Dado los manifiestos corregidos de la semana 02
    Cuando les aplico kubectl apply --dry-run=server y yamllint
    Entonces los 4 pasan ambos chequeos

  # Reto 01: el selector del Deployment no coincide con las labels del template; el API
  # server rechaza el Deployment de inmediato (selector inmutable y obligatorio).

  @negativa
  Escenario: Reto 01 negativa: selector y template.labels que no coinciden rechazan el Deployment
    Dado el reto "01-deployment-selector-roto" tal como viene en el curso
    Cuando aplico el manifiesto
    Entonces el API server rechaza el manifiesto

  @positiva
  Escenario: Reto 01 positiva: con el selector corregido llega a 3/3 Ready
    Dado el reto "01-deployment-selector-roto" con mi solución
    Cuando aplico el manifiesto
    Y espero el rollout de "reto-01-selector" con tiempo límite 60 segundos
    Entonces el Deployment "reto-01-selector" queda 3/3 Ready

  @mutante
  Escenario: Reto 01 mutante: revertir la etiqueta del template lo vuelve a romper
    Dado el reto "01-deployment-selector-roto" con mi solución
    Y le reintroduzco el defecto "selector" en el manifiesto:
      | antes | despues |
      | app: cafeteriamovil-api | app: etiqueta-equivocada-web |
    Cuando aplico el manifiesto
    Entonces el API server rechaza el manifiesto

  # Reto 02: imagen inexistente (ImagePullBackOff); además corre el flujo completo de
  # rollback pedido explícitamente por el curso, en el mismo namespace que la solución.

  @negativa
  Escenario: Reto 02 negativa: la imagen fantasma nunca llega a 3/3 Ready
    Dado el reto "02-deployment-imagen-caida-rollback" tal como viene en el curso
    Cuando aplico el manifiesto
    Y espero 15 segundos
    Entonces el Deployment "reto-02-imagen" no llega a 3/3 Ready

  @positiva
  Escenario: Reto 02 positiva + flujo de rollback completo: aplica 3/3, actualiza a una imagen rota sin tumbar las sanas, el rollout queda atascado, y "rollout undo" recupera 3/3
    Dado el reto "02-deployment-imagen-caida-rollback" con mi solución
    Cuando aplico el manifiesto
    Y espero el rollout de "reto-02-imagen" con tiempo límite 60 segundos
    Entonces el Deployment "reto-02-imagen" queda 3/3 Ready
    Cuando actualizo la imagen de "reto-02-imagen" en el contenedor "app" a "nginx:version-fantasma-prod-999"
    Y espero 6 segundos
    Entonces siguen corriendo al menos 3 Pods con la etiqueta "app=tienda-online"
    Cuando espero el rollout de "reto-02-imagen" con tiempo límite 15 segundos
    Entonces el rollout de "reto-02-imagen" no completa
    Cuando deshago el rollout de "reto-02-imagen"
    Y espero el rollout de "reto-02-imagen" con tiempo límite 60 segundos
    Entonces el Deployment "reto-02-imagen" queda 3/3 Ready

  @mutante
  Escenario: Reto 02 mutante: revertir la imagen a la versión fantasma vuelve a atascar el rollout
    Dado el reto "02-deployment-imagen-caida-rollback" con mi solución
    Y le reintroduzco el defecto "imagen" en el manifiesto:
      | antes | despues |
      | image: nginx:alpine | image: nginx:version-fantasma-prod-999 |
    Cuando aplico el manifiesto
    Y espero el rollout de "reto-02-imagen" con tiempo límite 15 segundos
    Entonces el rollout de "reto-02-imagen" no completa

  # Reto 03: strategy.type/rollingUpdate mal anidados; el API server rechaza el Deployment.

  @negativa
  Escenario: Reto 03 negativa: la estrategia mal anidada rechaza el Deployment
    Dado el reto "03-deployment-estrategia-invalida" tal como viene en el curso
    Cuando aplico el manifiesto
    Entonces el API server rechaza el manifiesto

  @positiva
  Escenario: Reto 03 positiva: con la estrategia corregida llega a 2/2 Ready y un rolling update real también completa
    Dado el reto "03-deployment-estrategia-invalida" con mi solución
    Cuando aplico el manifiesto
    Y mido el rollout inicial y la estrategia del Deployment "reto-03-estrategia"
    Y aplico un rolling update real a "reto-03-estrategia" cambiando el contenedor "catalogo-svc" a "nginx:1.27-alpine"
    Entonces el Deployment "reto-03-estrategia" quedó 2/2 Ready con estrategia RollingUpdate maxSurge=1/maxUnavailable=0, y el rolling update posterior también completó

  @mutante
  Escenario: Reto 03 mutante: revertir el valor de "type" lo vuelve a romper
    Dado el reto "03-deployment-estrategia-invalida" con mi solución
    Y le reintroduzco el defecto "type" en el manifiesto:
      | antes | despues |
      | type: RollingUpdate | type: Rollingupdates |
    Cuando aplico el manifiesto
    Entonces el API server rechaza el manifiesto

  # Reto 04: apiVersion e identación inválidos; el API server rechaza el manifiesto.

  @negativa
  Escenario: Reto 04 negativa: apiVersion e identación inválidos rechazan el manifiesto
    Dado el reto "04-deployment-yaml-identacion" tal como viene en el curso
    Cuando aplico el manifiesto
    Entonces el API server rechaza el manifiesto

  @positiva
  Escenario: Reto 04 positiva: con el YAML corregido llega a 2/2 Ready
    Dado el reto "04-deployment-yaml-identacion" con mi solución
    Cuando aplico el manifiesto
    Y espero el rollout de "reto-04-estructura" con tiempo límite 60 segundos
    Entonces el Deployment "reto-04-estructura" queda 2/2 Ready

  @mutante
  Escenario: Reto 04 mutante: revertir apiVersion lo vuelve a romper
    Dado el reto "04-deployment-yaml-identacion" con mi solución
    Y le reintroduzco el defecto "apiversion" en el manifiesto:
      | antes | despues |
      | apiVersion: apps/v1 | apiVersion: v1 |
    Cuando aplico el manifiesto
    Entonces el API server rechaza el manifiesto
