# language: es
# Arnes de Gherkin (pytest-bdd) para Semana 05 - Operación, Límites y Seguridad
# Mapeo directo de ~/k8s/kubecafe-qa/qa/semana-05/run.sh
# 4 retos × 3 casos (negativa, positiva, mutante) = 12 escenarios

@semana_05 @health_security @e2e
Característica: Semana 05 - Operación, Límites y Seguridad (4 retos)

  Antecedentes:
    Dado que el clúster Kind "kubecafe" está disponible
    Y que el contexto actual es "kind-kubecafe"
    Y que los namespaces de prueba están limpios
    Y que no hay Pods con prefijo "reto-" corriendo

  # ============================================================
  # RETO 01: liveness-probe-ruta-rota (probe apunta a ruta que devuelve 404)
  # ============================================================

  @reto_01 @negativa
  Escenario: Reto 01 - Negativa: Pod en CrashLoopBackOff (probe falla en ruta inválida)
    # REQ-01: livenessProbe.httpGet.path debe ser una ruta válida que devuelva 200
    Dado que tengo el manifesto original del reto "01-liveness-probe-ruta-rota" en "$FORK_BASE"
    Y que ejecuto "kubectl apply -f $FORK_BASE/01-liveness-probe-ruta-rota.yaml"
    Y espero 10 segundos
    Cuando ejecuto "kubectl get pod reto-01-probe -o jsonpath={.status.containerStatuses[0].restartCount}"
    Entonces el resultado debe ser mayor que "0"
    Y ejecuto "kubectl describe pod reto-01-probe"
    Y el resultado debe contener "Liveness probe failed"
    Y registro el resultado como negativa para "01-liveness-probe-ruta-rota" con estado "PASA"
    Finalmente limpio "kubectl delete pod reto-01-probe --ignore-not-found"

  @reto_01 @positiva
  Escenario: Reto 01 - Positiva: Pod llega a Running (probe apunta a ruta válida)
    # REQ-01: livenessProbe.httpGet.path = / (ruta que nginx sirve con 200)
    Dado que tengo el manifesto corregido del reto "01-liveness-probe-ruta-rota" en "$FIX_BASE"
    Y que ejecuto "kubectl apply -f $FIX_BASE/01-liveness-probe-ruta-rota.yaml"
    Y espero 12 segundos
    Cuando ejecuto "kubectl get pod reto-01-probe -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Running"
    Y ejecuto "kubectl get pod reto-01-probe -o jsonpath={.status.containerStatuses[0].restartCount}"
    Y el resultado debe ser "0"
    Y registro el resultado como positiva para "01-liveness-probe-ruta-rota" con estado "PASA"
    Finalmente limpio "kubectl delete pod reto-01-probe --ignore-not-found"

  @reto_01 @mutante
  Escenario: Reto 01 - Mutante: Revertir path a ruta inválida (mutante debe morir)
    # REQ-01: mutante debe entrar en CrashLoopBackOff igual que el original
    Dado que tengo el manifesto corregido del reto "01-liveness-probe-ruta-rota" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/01-liveness-probe-ruta-rota"
    Y que reemplazo en el manifiesto temporal: 'path: /' con 'path: /ruta-inexistente-999'
    Y que ejecuto "kubectl apply -f $MUT_SCRATCH/01-liveness-probe-ruta-rota/01-liveness-probe-ruta-rota.yaml"
    Y espero 10 segundos
    Cuando ejecuto "kubectl get pod reto-01-probe -o jsonpath={.status.containerStatuses[0].restartCount}"
    Entonces el resultado debe ser mayor que "0"
    Y registro el resultado como mutante para "01-liveness-probe-ruta-rota" con estado "PASA"
    Finalmente limpio "kubectl delete pod reto-01-probe --ignore-not-found"

  # ============================================================
  # RETO 02: pod-oomkilled-limite-bajo (limite de memoria insuficiente)
  # ============================================================

  @reto_02 @negativa
  Escenario: Reto 02 - Negativa: Pod muere por OOMKilled (límite de memoria muy bajo)
    # REQ-02: limits.memory debe ser suficiente para el proceso
    Dado que tengo el manifesto original del reto "02-pod-oomkilled-limite-bajo" en "$FORK_BASE"
    Y que ejecuto "kubectl apply -f $FORK_BASE/02-pod-oomkilled-limite-bajo.yaml"
    Y espero 10 segundos
    Cuando ejecuto "kubectl get pod reto-02-oom -o jsonpath={.status.containerStatuses[0].state.terminated.reason}"
    Entonces el resultado debe ser "OOMKilled"
    Y ejecuto "kubectl get pod reto-02-oom -o jsonpath={.status.containerStatuses[0].state.terminated.exitCode}"
    Y el resultado debe ser "137"
    Y registro el resultado como negativa para "02-pod-oomkilled-limite-bajo" con estado "PASA"
    Finalmente limpio "kubectl delete pod reto-02-oom --ignore-not-found"

  @reto_02 @positiva
  Escenario: Reto 02 - Positiva: Pod llega a Running (límite de memoria suficiente)
    # REQ-02: limits.memory = 32Mi (suficiente para Python + datos)
    Dado que tengo el manifesto corregido del reto "02-pod-oomkilled-limite-bajo" en "$FIX_BASE"
    Y que ejecuto "kubectl apply -f $FIX_BASE/02-pod-oomkilled-limite-bajo.yaml"
    Y espero 12 segundos
    Cuando ejecuto "kubectl get pod reto-02-oom -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Running"
    Y ejecuto "kubectl get pod reto-02-oom -o jsonpath={.status.containerStatuses[0].restartCount}"
    Y el resultado debe ser "0"
    Y registro el resultado como positiva para "02-pod-oomkilled-limite-bajo" con estado "PASA"
    Finalmente limpio "kubectl delete pod reto-02-oom --ignore-not-found"

  @reto_02 @mutante
  Escenario: Reto 02 - Mutante: Revertir memoria a 8Mi (mutante debe morir)
    # REQ-02: mutante debe entrar en OOMKilled igual que el original
    Dado que tengo el manifesto corregido del reto "02-pod-oomkilled-limite-bajo" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/02-pod-oomkilled-limite-bajo"
    Y que reemplazo en el manifiesto temporal: 'memory: "32Mi"' con 'memory: "8Mi"'
    Y que ejecuto "kubectl apply -f $MUT_SCRATCH/02-pod-oomkilled-limite-bajo/02-pod-oomkilled-limite-bajo.yaml"
    Y espero 10 segundos
    Cuando ejecuto "kubectl get pod reto-02-oom -o jsonpath={.status.containerStatuses[0].state.terminated.reason}"
    Entonces el resultado debe ser "OOMKilled"
    Y registro el resultado como mutante para "02-pod-oomkilled-limite-bajo" con estado "PASA"
    Finalmente limpio "kubectl delete pod reto-02-oom --ignore-not-found"

  # ============================================================
  # RETO 03: security-context-root-bloqueado (runAsNonRoot=true pero imagen corre como root)
  # ============================================================

  @reto_03 @negativa
  Escenario: Reto 03 - Negativa: Pod en CreateContainerConfigError (runAsNonRoot=true pero imagen es root)
    # REQ-03: securityContext.runAsNonRoot exige que la imagen no arranje como UID 0
    Dado que tengo el manifesto original del reto "03-security-context-root-bloqueado" en "$FORK_BASE"
    Y que ejecuto "kubectl apply -f $FORK_BASE/03-security-context-root-bloqueado.yaml"
    Y espero 8 segundos
    Cuando ejecuto "kubectl get pod reto-03-nonroot -o jsonpath={.status.containerStatuses[0].state.waiting.reason}"
    Entonces el resultado debe ser "CreateContainerConfigError"
    Y ejecuto "kubectl describe pod reto-03-nonroot"
    Y el resultado debe contener "runAsNonRoot"
    Y registro el resultado como negativa para "03-security-context-root-bloqueado" con estado "PASA"
    Finalmente limpio "kubectl delete pod reto-03-nonroot --ignore-not-found"

  @reto_03 @positiva
  Escenario: Reto 03 - Positiva: Pod llega a Running (imagen sin privilegios + puerto ajustado)
    # REQ-03: usar nginxinc/nginx-unprivileged:alpine (corre como UID 101, puerto 8080)
    Dado que tengo el manifesto corregido del reto "03-security-context-root-bloqueado" en "$FIX_BASE"
    Y que ejecuto "kubectl apply -f $FIX_BASE/03-security-context-root-bloqueado.yaml"
    Y espero 12 segundos
    Cuando ejecuto "kubectl get pod reto-03-nonroot -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Running"
    Y ejecuto "kubectl get pod reto-03-nonroot -o jsonpath={.status.containerStatuses[0].restartCount}"
    Y el resultado debe ser "0"
    Y registro el resultado como positiva para "03-security-context-root-bloqueado" con estado "PASA"
    Finalmente limpio "kubectl delete pod reto-03-nonroot --ignore-not-found"

  @reto_03 @mutante
  Escenario: Reto 03 - Mutante: Revertir a imagen oficial de nginx (mutante debe morir)
    # REQ-03: mutante debe quedarse en CreateContainerConfigError
    Dado que tengo el manifesto corregido del reto "03-security-context-root-bloqueado" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/03-security-context-root-bloqueado"
    Y que reemplazo en el manifiesto temporal: 'image: nginxinc/nginx-unprivileged:alpine' con 'image: nginx:alpine'
    Y que ejecuto "kubectl apply -f $MUT_SCRATCH/03-security-context-root-bloqueado/03-security-context-root-bloqueado.yaml"
    Y espero 8 segundos
    Cuando ejecuto "kubectl get pod reto-03-nonroot -o jsonpath={.status.containerStatuses[0].state.waiting.reason}"
    Entonces el resultado debe ser "CreateContainerConfigError"
    Y registro el resultado como mutante para "03-security-context-root-bloqueado" con estado "PASA"
    Finalmente limpio "kubectl delete pod reto-03-nonroot --ignore-not-found"

  # ============================================================
  # RETO 04: rbac-permisos-insuficientes (Role con permisos equivocados)
  # ============================================================

  @reto_04 @negativa
  Escenario: Reto 04 - Negativa: ServiceAccount no puede listar Pods (Role con permisos equivocados)
    # REQ-04: Role debe permitir list pods, no create configmaps
    Dado que tengo el manifesto original del reto "04-rbac-permisos-insuficientes" en "$FORK_BASE"
    Y que ejecuto "kubectl apply -f $FORK_BASE/04-rbac-permisos-insuficientes.yaml"
    Y espero 5 segundos
    Cuando ejecuto "kubectl auth can-i list pods --as=system:serviceaccount:default:auditor-reto-04 -n default"
    Entonces el exit code debe ser diferente de "0"
    Y el resultado debe contener "no"
    Y registro el resultado como negativa para "04-rbac-permisos-insuficientes" con estado "PASA"
    Finalmente limpio "kubectl delete role auditor-pods-role --ignore-not-found && kubectl delete rolebinding auditor-pods-rb --ignore-not-found && kubectl delete sa auditor-reto-04 --ignore-not-found"

  @reto_04 @positiva
  Escenario: Reto 04 - Positiva: ServiceAccount puede listar Pods (Role con permisos correctos)
    # REQ-04: Role debe tener resources=["pods"] y verbs=["get","list"]
    Dado que tengo el manifesto corregido del reto "04-rbac-permisos-insuficientes" en "$FIX_BASE"
    Y que ejecuto "kubectl apply -f $FIX_BASE/04-rbac-permisos-insuficientes.yaml"
    Y espero 5 segundos
    Cuando ejecuto "kubectl auth can-i list pods --as=system:serviceaccount:default:auditor-reto-04 -n default"
    Entonces el exit code debe ser "0"
    Y el resultado debe contener "yes"
    Y registro el resultado como positiva para "04-rbac-permisos-insuficientes" con estado "PASA"
    Finalmente limpio "kubectl delete role auditor-pods-role --ignore-not-found && kubectl delete rolebinding auditor-pods-rb --ignore-not-found && kubectl delete sa auditor-reto-04 --ignore-not-found"

  @reto_04 @mutante
  Escenario: Reto 04 - Mutante: Revertir verbs a ["create"] (mutante debe morir)
    # REQ-04: mutante debe quedarse sin permiso de list pods
    Dado que tengo el manifesto corregido del reto "04-rbac-permisos-insuficientes" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/04-rbac-permisos-insuficientes"
    Y que reemplazo en el manifiesto temporal: 'verbs: ["get", "list"]' con 'verbs: ["create"]'
    Y que ejecuto "kubectl apply -f $MUT_SCRATCH/04-rbac-permisos-insuficientes/04-rbac-permisos-insuficientes.yaml"
    Y espero 5 segundos
    Cuando ejecuto "kubectl auth can-i list pods --as=system:serviceaccount:default:auditor-reto-04 -n default"
    Entonces el exit code debe ser diferente de "0"
    Y el resultado debe contener "no"
    Y registro el resultado como mutante para "04-rbac-permisos-insuficientes" con estado "PASA"
    Finalmente limpio "kubectl delete role auditor-pods-role --ignore-not-found && kubectl delete rolebinding auditor-pods-rb --ignore-not-found && kubectl delete sa auditor-reto-04 --ignore-not-found"
