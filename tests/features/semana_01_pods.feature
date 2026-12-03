# language: es
@semana_01
Característica: Semana 01, Arquitectura de Kubernetes y Pods: cada reto se prueba tres veces
  Una prueba solo sirve si falla cuando debe. Por eso cada reto corre tres casos con la misma
  pregunta: el manifiesto roto del curso tiene que fallar (negativa), mi solución tiene que
  pasar (positiva) y una copia de mi solución con el defecto puesto de nuevo tiene que volver
  a fallar (mutante). Si el mutante pasa, la prueba está ciega.

  Antecedentes:
    Dado el fork del curso con los retos de la semana 01

  @positiva
  Escenario: Chequeo estático: los 4 YAML corregidos pasan dry-run server y yamllint
    Dado los manifiestos corregidos de la semana 01
    Cuando les aplico kubectl apply --dry-run=server y yamllint
    Entonces los 4 pasan ambos chequeos

  # Reto 01: imagen fantasma (nginx:version-fantasma-999) + containerPort fuera de rango
  # (80809, el rango válido es 1-65535); el API server rechaza el segundo de inmediato.

  @negativa
  Escenario: Reto 01 negativa: imagen fantasma y puerto fuera de rango no llegan a Running
    Dado el reto "01-pod-con-errores" tal como viene en el curso
    Cuando aplico el manifiesto
    Y espero 3 segundos
    Entonces el Pod "reto-01-imagen" no llega a Running

  @positiva
  Escenario: Reto 01 positiva: con la imagen y el puerto corregidos queda Running estable
    Dado el reto "01-pod-con-errores" con mi solución
    Cuando aplico el manifiesto
    Y espero 10 segundos
    Y mido el Pod "reto-01-imagen"
    Y espero 20 segundos
    Y mido el Pod "reto-01-imagen"
    Entonces las dos mediciones quedan Running con 0 reinicios

  @mutante
  Escenario: Reto 01 mutante-imagen: revertir a la imagen fantasma lo vuelve a romper
    Dado el reto "01-pod-con-errores" con mi solución
    Y le reintroduzco el defecto "imagen" en el manifiesto:
      | antes | despues |
      | image: nginx:alpine | image: nginx:version-fantasma-999 |
    Cuando aplico el manifiesto
    Y espero 10 segundos
    Entonces el Pod "reto-01-imagen" no llega a Running

  @mutante
  Escenario: Reto 01 mutante-puerto: revertir el containerPort fuera de rango lo vuelve a romper
    Dado el reto "01-pod-con-errores" con mi solución
    Y le reintroduzco el defecto "puerto" en el manifiesto:
      | antes | despues |
      | - containerPort: 80 | - containerPort: 80809 |
    Cuando aplico el manifiesto
    Entonces el Pod "reto-01-imagen" no llega a Running

  # Reto 02: typo "echho" en el comando -> CrashLoopBackOff.

  @negativa
  Escenario: Reto 02 negativa: el typo "echho" entra en CrashLoopBackOff
    Dado el reto "02-pod-crashloop" tal como viene en el curso
    Cuando aplico el manifiesto
    Y espero 10 segundos
    Entonces el Pod "reto-02-crash" no se mantiene estable

  @positiva
  Escenario: Reto 02 positiva: con "echo" corregido el Pod queda Running estable
    Dado el reto "02-pod-crashloop" con mi solución
    Cuando aplico el manifiesto
    Y espero 5 segundos
    Y mido el Pod "reto-02-crash"
    Y espero 20 segundos
    Y mido el Pod "reto-02-crash"
    Entonces las dos mediciones quedan Running con 0 reinicios

  @mutante
  Escenario: Reto 02 mutante: revertir "echo" a "echho" lo vuelve a romper
    Dado el reto "02-pod-crashloop" con mi solución
    Y le reintroduzco el defecto "echo" en el manifiesto:
      | antes | despues |
      | command: ["sh", "-c", "echo '¡Hola Cloud Native Medellín!' && sleep 3600"] | command: ["sh", "-c", "echho '¡Hola Cloud Native Medellín!' && sleep 3600"] |
    Cuando aplico el manifiesto
    Y espero 10 segundos
    Entonces el Pod "reto-02-crash" vuelve a reiniciar

  # Reto 03: memory 500Gi / cpu 64 (recursos imposibles para los 2 workers) -> Pending para siempre.

  @negativa
  Escenario: Reto 03 negativa: pedir 500Gi de memoria y 64 CPU deja el Pod Pending para siempre
    Dado el reto "03-pod-pendiente-infinito" tal como viene en el curso
    Cuando aplico el manifiesto
    Y espero 8 segundos
    Entonces el Pod "reto-03-exigente" no llega a Running

  @positiva
  Escenario: Reto 03 positiva: con recursos realistas el Pod queda Running estable
    Dado el reto "03-pod-pendiente-infinito" con mi solución
    Cuando aplico el manifiesto
    Y espero 10 segundos
    Y mido el Pod "reto-03-exigente"
    Y espero 20 segundos
    Y mido el Pod "reto-03-exigente"
    Entonces las dos mediciones quedan Running

  @mutante
  Escenario: Reto 03 mutante-memory: revertir memory a 500Gi lo vuelve a romper
    Dado el reto "03-pod-pendiente-infinito" con mi solución
    Y le reintroduzco el defecto "memory" en el manifiesto:
      | antes | despues |
      | memory: "128Mi" | memory: "500Gi" |
    Cuando aplico el manifiesto
    Y espero 8 segundos
    Entonces el Pod "reto-03-exigente" no llega a Running

  @mutante
  Escenario: Reto 03 mutante-cpu: revertir cpu a 64 lo vuelve a romper
    Dado el reto "03-pod-pendiente-infinito" con mi solución
    Y le reintroduzco el defecto "cpu" en el manifiesto:
      | antes | despues |
      | cpu: "250m" | cpu: "64" |
    Cuando aplico el manifiesto
    Y espero 8 segundos
    Entonces el Pod "reto-03-exigente" no llega a Running

  # Reto 04: apiVersion: v2, campo "imaeg" y campo "port" (en vez de containerPort); el API
  # server rechaza el manifiesto de inmediato en los tres casos.

  @negativa
  Escenario: Reto 04 negativa: apiVersion, imaeg y port rotos hacen que el API server rechace el manifiesto
    Dado el reto "04-pod-yaml-molesto" tal como viene en el curso
    Cuando aplico el manifiesto
    Entonces el API server rechaza el manifiesto

  @positiva
  Escenario: Reto 04 positiva: con el YAML corregido el API server acepta el manifiesto y el Pod queda Running
    Dado el reto "04-pod-yaml-molesto" con mi solución
    Cuando aplico el manifiesto
    Y espero 10 segundos
    Y mido el Pod "reto-04-sintaxis"
    Y espero 20 segundos
    Y mido el Pod "reto-04-sintaxis"
    Entonces las dos mediciones quedan Running

  @mutante
  Escenario: Reto 04 mutante-apiversion: revertir apiVersion a v2 lo vuelve a romper
    Dado el reto "04-pod-yaml-molesto" con mi solución
    Y le reintroduzco el defecto "apiversion" en el manifiesto:
      | antes | despues |
      | apiVersion: v1 | apiVersion: v2 |
    Cuando aplico el manifiesto
    Entonces el API server rechaza el manifiesto

  @mutante
  Escenario: Reto 04 mutante-imaeg: revertir "image" a "imaeg" lo vuelve a romper
    Dado el reto "04-pod-yaml-molesto" con mi solución
    Y le reintroduzco el defecto "imaeg" en el manifiesto:
      | antes | despues |
      | image: nginx:alpine | imaeg: nginx:alpine |
    Cuando aplico el manifiesto
    Entonces el API server rechaza el manifiesto

  @mutante
  Escenario: Reto 04 mutante-port: revertir "containerPort" a "port" lo vuelve a romper
    Dado el reto "04-pod-yaml-molesto" con mi solución
    Y le reintroduzco el defecto "port" en el manifiesto:
      | antes | despues |
      | - containerPort: 80 | - port: 80 |
    Cuando aplico el manifiesto
    Entonces el API server rechaza el manifiesto
