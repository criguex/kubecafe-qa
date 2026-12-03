# language: es
# Arnes de Gherkin (pytest-bdd) para Semana 01 - Arquitectura de Kubernetes y Pods
# Mapeo directo de ~/k8s/kubecafe-qa/qa/semana-01/run.sh
# 4 retos × 3 casos (negativa, positiva, mutante) = 12 escenarios

@semana_01 @pods @e2e
Característica: Semana 01 - Arquitectura de Kubernetes y Pods (4 retos)

  Antecedentes:
    Dado que el clúster Kind "kubecafe" está disponible
    Y que el contexto actual es "kind-kubecafe"
    Y que los namespaces de prueba están limpios
    Y que no hay Pods con prefijo "reto-01-" corriendo

  # ============================================================
  # RETO 01: pod-con-errores (puerto inválido + imagen fantasma)
  # ============================================================

  @reto_01 @negativa
  Escenario: Reto 01 - Negativa: Pod original rechazado (puerto 80809 inválido)
    # REQ-01: el puerto debe estar en rango 1-65535
    Dado que tengo el manifesto original del reto "01-pod-con-errores" en "$FORK_BASE"
    Cuando intento aplicar el manifiesto con "kubectl apply --dry-run=server"
    Entonces el API server rechaza con "must be between 1 and 65535"
    Y registro el resultado como negativa para "01-pod-con-errores" con estado "PASA"

  @reto_01 @positiva
  Escenario: Reto 01 - Positiva: Pod corregido llega a Running (puerto 80 + imagen valida)
    # REQ-01: puerto 80 y imagen nginx:alpine
    Dado que tengo el manifesto corregido del reto "01-pod-con-errores" en "$FIX_BASE"
    Y que ejecuto "kubectl apply -f $FIX_BASE/01-pod-con-errores.yaml"
    Y espero 10 segundos
    Cuando ejecuto "kubectl get pod reto-01-imagen -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Running"
    Y ejecuto "kubectl get pod reto-01-imagen -o jsonpath={.status.containerStatuses[0].restartCount}"
    Y el resultado debe ser "0"
    Y registro el resultado como positiva para "01-pod-con-errores" con estado "PASA"
    Finalmente limpio "kubectl delete pod reto-01-imagen --ignore-not-found"

  @reto_01 @mutante
  Escenario: Reto 01 - Mutante 1A: Revertir puerto a 80809 (mutante debe morir)
    # REQ-01: mutante debe fallar igual que el original
    Dado que tengo el manifesto corregido del reto "01-pod-con-errores" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/01-pod-con-errores"
    Y que reemplazo en el manifiesto temporal: 'containerPort: 80' con 'containerPort: 80809'
    Cuando intento aplicar el manifiesto mutante con "kubectl apply --dry-run=server"
    Entonces el API server rechaza con "must be between 1 and 65535"
    Y registro el resultado como mutante para "01-pod-con-errores" con estado "PASA"

  @reto_01 @mutante
  Escenario: Reto 01 - Mutante 1B: Revertir imagen a fantasma (mutante debe morir)
    # REQ-01: segunda línea de defensa: imagen debe existir
    Dado que tengo el manifesto corregido del reto "01-pod-con-errores" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/01-pod-con-errores-img"
    Y que reemplazo en el manifiesto temporal: 'image: nginx:alpine' con 'image: nginx:version-fantasma-999'
    Y que ejecuto "kubectl apply -f $MUT_SCRATCH/01-pod-con-errores-img/01-pod-con-errores.yaml"
    Y espero 8 segundos
    Cuando ejecuto "kubectl describe pod reto-01-imagen"
    Entonces el resultado debe contener "ImagePullBackOff"
    Y ejecuto "kubectl delete pod reto-01-imagen --ignore-not-found"
    Y registro el resultado como mutante para "01-pod-con-errores" con estado "PASA"

  # ============================================================
  # RETO 02: pod-crashloop (typo en comando: echho)
  # ============================================================

  @reto_02 @negativa
  Escenario: Reto 02 - Negativa: Pod original en CrashLoopBackOff (typo echho)
    # REQ-02: comando debe ejecutarse sin errores
    Dado que tengo el manifesto original del reto "02-pod-crashloop" en "$FORK_BASE"
    Y que ejecuto "kubectl apply -f $FORK_BASE/02-pod-crashloop.yaml"
    Y espero 8 segundos
    Cuando ejecuto "kubectl get pod reto-02-crash -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Failed"
    Y ejecuto "kubectl logs reto-02-crash"
    Y el resultado debe contener "echho: not found"
    Y registro el resultado como negativa para "02-pod-crashloop" con estado "PASA"
    Finalmente limpio "kubectl delete pod reto-02-crash --ignore-not-found"

  @reto_02 @positiva
  Escenario: Reto 02 - Positiva: Pod corregido llega a Running (comando echo correcto)
    # REQ-02: comando debe ser echo, sin typo
    Dado que tengo el manifesto corregido del reto "02-pod-crashloop" en "$FIX_BASE"
    Y que ejecuto "kubectl apply -f $FIX_BASE/02-pod-crashloop.yaml"
    Y espero 10 segundos
    Cuando ejecuto "kubectl get pod reto-02-crash -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Running"
    Y ejecuto "kubectl get pod reto-02-crash -o jsonpath={.status.containerStatuses[0].restartCount}"
    Y el resultado debe ser "0"
    Y registro el resultado como positiva para "02-pod-crashloop" con estado "PASA"
    Finalmente limpio "kubectl delete pod reto-02-crash --ignore-not-found"

  @reto_02 @mutante
  Escenario: Reto 02 - Mutante: Reintroducir typo echho (mutante debe morir)
    # REQ-02: mutante debe fallar igual que el original
    Dado que tengo el manifesto corregido del reto "02-pod-crashloop" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/02-pod-crashloop"
    Y que reemplazo en el manifiesto temporal: 'echo' con 'echho'
    Y que ejecuto "kubectl apply -f $MUT_SCRATCH/02-pod-crashloop/02-pod-crashloop.yaml"
    Y espero 8 segundos
    Cuando ejecuto "kubectl logs reto-02-crash"
    Entonces el resultado debe contener "echho: not found"
    Y registro el resultado como mutante para "02-pod-crashloop" con estado "PASA"
    Finalmente limpio "kubectl delete pod reto-02-crash --ignore-not-found"

  # ============================================================
  # RETO 03: pod-pendiente-infinito (recursos imposibles)
  # ============================================================

  @reto_03 @negativa
  Escenario: Reto 03 - Negativa: Pod original en Pending (cpu/memoria imposibles)
    # REQ-03: recursos solicitados deben caber en un nodo real
    Dado que tengo el manifesto original del reto "03-pod-pendiente-infinito" en "$FORK_BASE"
    Y que ejecuto "kubectl apply -f $FORK_BASE/03-pod-pendiente-infinito.yaml"
    Y espero 8 segundos
    Cuando ejecuto "kubectl get pod reto-03-exigente -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Pending"
    Y ejecuto "kubectl describe pod reto-03-exigente"
    Y el resultado debe contener "Insufficient cpu"
    Y registro el resultado como negativa para "03-pod-pendiente-infinito" con estado "PASA"
    Finalmente limpio "kubectl delete pod reto-03-exigente --ignore-not-found"

  @reto_03 @positiva
  Escenario: Reto 03 - Positiva: Pod corregido llega a Running (recursos realistas)
    # REQ-03: cpu: 250m / memory: 128Mi
    Dado que tengo el manifesto corregido del reto "03-pod-pendiente-infinito" en "$FIX_BASE"
    Y que ejecuto "kubectl apply -f $FIX_BASE/03-pod-pendiente-infinito.yaml"
    Y espero 12 segundos
    Cuando ejecuto "kubectl get pod reto-03-exigente -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Running"
    Y ejecuto "kubectl get pod reto-03-exigente -o jsonpath={.status.containerStatuses[0].restartCount}"
    Y el resultado debe ser "0"
    Y registro el resultado como positiva para "03-pod-pendiente-infinito" con estado "PASA"
    Finalmente limpio "kubectl delete pod reto-03-exigente --ignore-not-found"

  @reto_03 @mutante
  Escenario: Reto 03 - Mutante 3A: Revertir cpu a 64 (mutante debe morir)
    # REQ-03: mutante debe quedarse en Pending igual que el original
    Dado que tengo el manifesto corregido del reto "03-pod-pendiente-infinito" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/03-pod-pendiente-infinito"
    Y que reemplazo en el manifiesto temporal: 'cpu: "250m"' con 'cpu: "64"'
    Y que ejecuto "kubectl apply -f $MUT_SCRATCH/03-pod-pendiente-infinito/03-pod-pendiente-infinito.yaml"
    Y espero 8 segundos
    Cuando ejecuto "kubectl get pod reto-03-exigente -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Pending"
    Y registro el resultado como mutante para "03-pod-pendiente-infinito" con estado "PASA"
    Finalmente limpio "kubectl delete pod reto-03-exigente --ignore-not-found"

  @reto_03 @mutante
  Escenario: Reto 03 - Mutante 3B: Revertir memoria a 500Gi (mutante debe morir)
    # REQ-03: mutante debe quedarse en Pending igual que el original
    Dado que tengo el manifesto corregido del reto "03-pod-pendiente-infinito" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/03-pod-pendiente-infinito-mem"
    Y que reemplazo en el manifiesto temporal: 'memory: "128Mi"' con 'memory: "500Gi"'
    Y que ejecuto "kubectl apply -f $MUT_SCRATCH/03-pod-pendiente-infinito-mem/03-pod-pendiente-infinito.yaml"
    Y espero 8 segundos
    Cuando ejecuto "kubectl get pod reto-03-exigente -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Pending"
    Y registro el resultado como mutante para "03-pod-pendiente-infinito" con estado "PASA"
    Finalmente limpio "kubectl delete pod reto-03-exigente --ignore-not-found"

  # ============================================================
  # RETO 04: pod-yaml-molesto (apiVersion + imaeg + port)
  # ============================================================

  @reto_04 @negativa
  Escenario: Reto 04 - Negativa: Pod original rechazado (apiVersion v2 inválida)
    # REQ-04: apiVersion debe ser v1
    Dado que tengo el manifesto original del reto "04-pod-yaml-molesto" en "$FORK_BASE"
    Cuando intento aplicar el manifiesto con "kubectl apply --dry-run=server"
    Entonces el API server rechaza con "no matches for kind \"Pod\" in version \"v2\""
    Y registro el resultado como negativa para "04-pod-yaml-molesto" con estado "PASA"

  @reto_04 @positiva
  Escenario: Reto 04 - Positiva: Pod corregido llega a Running (todos los campos válidos)
    # REQ-04: apiVersion v1 + image + containerPort
    Dado que tengo el manifesto corregido del reto "04-pod-yaml-molesto" en "$FIX_BASE"
    Y que ejecuto "kubectl apply -f $FIX_BASE/04-pod-yaml-molesto.yaml"
    Y espero 10 segundos
    Cuando ejecuto "kubectl get pod reto-04-nginx -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Running"
    Y ejecuto "kubectl get pod reto-04-nginx -o jsonpath={.status.containerStatuses[0].restartCount}"
    Y el resultado debe ser "0"
    Y registro el resultado como positiva para "04-pod-yaml-molesto" con estado "PASA"
    Finalmente limpio "kubectl delete pod reto-04-nginx --ignore-not-found"

  @reto_04 @mutante
  Escenario: Reto 04 - Mutante 4A: Revertir apiVersion a v2 (mutante debe morir)
    # REQ-04: mutante debe rechazarse igual que el original
    Dado que tengo el manifesto corregido del reto "04-pod-yaml-molesto" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/04-pod-yaml-molesto-api"
    Y que reemplazo en el manifiesto temporal: 'apiVersion: v1' con 'apiVersion: v2'
    Cuando intento aplicar el manifiesto mutante con "kubectl apply --dry-run=server"
    Entonces el API server rechaza con "no matches for kind"
    Y registro el resultado como mutante para "04-pod-yaml-molesto" con estado "PASA"

  @reto_04 @mutante
  Escenario: Reto 04 - Mutante 4B: Revertir image a imaeg (mutante debe morir)
    # REQ-04: mutante debe rechazarse por unknown field
    Dado que tengo el manifesto corregido del reto "04-pod-yaml-molesto" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/04-pod-yaml-molesto-img"
    Y que reemplazo en el manifiesto temporal: 'image: nginx:alpine' con 'imaeg: nginx:alpine'
    Cuando intento aplicar el manifiesto mutante con "kubectl apply --dry-run=server"
    Entonces el API server rechaza con "unknown field"
    Y registro el resultado como mutante para "04-pod-yaml-molesto" con estado "PASA"

  @reto_04 @mutante
  Escenario: Reto 04 - Mutante 4C: Revertir containerPort a port (mutante debe morir)
    # REQ-04: mutante debe rechazarse por unknown field
    Dado que tengo el manifesto corregido del reto "04-pod-yaml-molesto" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/04-pod-yaml-molesto-port"
    Y que reemplazo en el manifiesto temporal: 'containerPort: 80' con 'port: 80'
    Cuando intento aplicar el manifiesto mutante con "kubectl apply --dry-run=server"
    Entonces el API server rechaza con "unknown field"
    Y registro el resultado como mutante para "04-pod-yaml-molesto" con estado "PASA"
