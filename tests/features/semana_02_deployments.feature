# language: es
# Arnes de Gherkin (pytest-bdd) para Semana 02 - Deployments, ReplicaSets y Autorreparacion
# Mapeo directo de ~/k8s/kubecafe-qa/qa/semana-02/run.sh
# 4 retos × 3 casos (negativa, positiva, mutante) = 12 escenarios

@semana_02 @deployments @e2e
Característica: Semana 02 - Deployments, ReplicaSets y Autorreparacion (4 retos)

  Antecedentes:
    Dado que el clúster Kind "kubecafe" está disponible
    Y que el contexto actual es "kind-kubecafe"
    Y que los namespaces de prueba están limpios
    Y que no hay Deployments con prefijo "reto-" corriendo

  # ============================================================
  # RETO 01: deployment-selector-roto (selector no coincide con labels)
  # ============================================================

  @reto_01 @negativa
  Escenario: Reto 01 - Negativa: Deployment original rechazado (selector no coincide)
    # REQ-01: spec.selector.matchLabels debe coincidir con spec.template.metadata.labels
    Dado que tengo el manifesto original del reto "01-deployment-selector-roto" en "$FORK_BASE"
    Cuando intento aplicar el manifiesto con "kubectl apply"
    Entonces el API server rechaza
    Y registro el resultado como negativa para "01-deployment-selector-roto" con estado "PASA"

  @reto_01 @positiva
  Escenario: Reto 01 - Positiva: Deployment corregido llega a 3/3 Ready (selector coincide)
    # REQ-01: spec.selector.matchLabels.app = spec.template.metadata.labels.app
    Dado que tengo el manifesto corregido del reto "01-deployment-selector-roto" en "$FIX_BASE"
    Y que ejecuto "kubectl apply -f $FIX_BASE/01-deployment-selector-roto.yaml"
    Y espero 15 segundos
    Cuando ejecuto "kubectl rollout status deployment/reto-01-deploy --timeout=60s"
    Entonces el exit code debe ser "0"
    Y ejecuto "kubectl get deployment reto-01-deploy -o jsonpath={.status.readyReplicas}"
    Y el resultado debe ser "3"
    Y registro el resultado como positiva para "01-deployment-selector-roto" con estado "PASA"
    Finalmente limpio "kubectl delete deployment reto-01-deploy --ignore-not-found"

  @reto_01 @mutante
  Escenario: Reto 01 - Mutante: Revertir etiqueta de Pod a incorrecta (mutante debe morir)
    # REQ-01: mutante debe rechazarse igual que el original
    Dado que tengo el manifesto corregido del reto "01-deployment-selector-roto" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/01-deployment-selector-roto"
    Y que reemplazo en el manifiesto temporal: 'app: kubecafe-web' con 'app: etiqueta-equivocada-web'
    Cuando intento aplicar el manifiesto mutante con "kubectl apply"
    Entonces el API server rechaza
    Y registro el resultado como mutante para "01-deployment-selector-roto" con estado "PASA"

  # ============================================================
  # RETO 02: deployment-imagen-caida-rollback (actualizar sin tumbar sanas)
  # ============================================================

  @reto_02 @negativa
  Escenario: Reto 02 - Negativa: Deployment original con imagen fantasma (0/3 Ready)
    # REQ-02: imagen debe existir en Docker Hub
    Dado que tengo el manifesto original del reto "02-deployment-imagen-caida-rollback" en "$FORK_BASE"
    Y que ejecuto "kubectl apply -f $FORK_BASE/02-deployment-imagen-caida-rollback.yaml"
    Y espero 10 segundos
    Cuando ejecuto "kubectl get deployment reto-02-imagen -o jsonpath={.status.readyReplicas}"
    Entonces el resultado debe estar vacío o ser "0"
    Y ejecuto "kubectl get pods"
    Y el resultado debe contener "ImagePullBackOff"
    Y registro el resultado como negativa para "02-deployment-imagen-caida-rollback" con estado "PASA"
    Finalmente limpio "kubectl delete deployment reto-02-imagen --ignore-not-found"

  @reto_02 @positiva
  Escenario: Reto 02 - Positiva: Deployment corregido llega a 3/3 Ready (imagen válida)
    # REQ-02: imagen nginx:alpine
    Dado que tengo el manifesto corregido del reto "02-deployment-imagen-caida-rollback" en "$FIX_BASE"
    Y que ejecuto "kubectl apply -f $FIX_BASE/02-deployment-imagen-caida-rollback.yaml"
    Y espero 15 segundos
    Cuando ejecuto "kubectl rollout status deployment/reto-02-imagen --timeout=60s"
    Entonces el exit code debe ser "0"
    Y ejecuto "kubectl get deployment reto-02-imagen -o jsonpath={.status.readyReplicas}"
    Y el resultado debe ser "3"
    Y registro el resultado como positiva para "02-deployment-imagen-caida-rollback" con estado "PASA"
    Finalmente limpio "kubectl delete deployment reto-02-imagen --ignore-not-found"

  @reto_02 @mutante
  Escenario: Reto 02 - Mutante: Revertir imagen a fantasma (mutante debe morir)
    # REQ-02: mutante debe quedarse en fallo de imagen (0/3)
    Dado que tengo el manifesto corregido del reto "02-deployment-imagen-caida-rollback" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/02-deployment-imagen-caida-rollback"
    Y que reemplazo en el manifiesto temporal: 'image: nginx:alpine' con 'image: nginx:version-fantasma-prod-999'
    Y que ejecuto "kubectl apply -f $MUT_SCRATCH/02-deployment-imagen-caida-rollback/02-deployment-imagen-caida-rollback.yaml"
    Y espero 10 segundos
    Cuando ejecuto "kubectl rollout status deployment/reto-02-imagen --timeout=15s"
    Entonces el exit code debe ser diferente de "0"
    Y registro el resultado como mutante para "02-deployment-imagen-caida-rollback" con estado "PASA"
    Finalmente limpio "kubectl delete deployment reto-02-imagen --ignore-not-found"

  # ============================================================
  # RETO 03: deployment-estrategia-invalida (strategy mal anidada)
  # ============================================================

  @reto_03 @negativa
  Escenario: Reto 03 - Negativa: Deployment original rechazado (strategy mal anidada)
    # REQ-03: spec.strategy.type es un enum válido
    Dado que tengo el manifesto original del reto "03-deployment-estrategia-invalida" en "$FORK_BASE"
    Cuando intento aplicar el manifiesto con "kubectl apply --dry-run=server"
    Entonces el API server rechaza
    Y registro el resultado como negativa para "03-deployment-estrategia-invalida" con estado "PASA"

  @reto_03 @positiva
  Escenario: Reto 03 - Positiva: Deployment corregido llega a 2/2 Ready (strategy válida)
    # REQ-03: spec.strategy.type = RollingUpdate (enum válido)
    Dado que tengo el manifesto corregido del reto "03-deployment-estrategia-invalida" en "$FIX_BASE"
    Y que ejecuto "kubectl apply -f $FIX_BASE/03-deployment-estrategia-invalida.yaml"
    Y espero 15 segundos
    Cuando ejecuto "kubectl rollout status deployment/reto-03-estrategia --timeout=60s"
    Entonces el exit code debe ser "0"
    Y ejecuto "kubectl get deployment reto-03-estrategia -o jsonpath={.status.readyReplicas}"
    Y el resultado debe ser "2"
    Y ejecuto "kubectl get deployment reto-03-estrategia -o jsonpath={.spec.strategy.type}"
    Y el resultado debe ser "RollingUpdate"
    Y registro el resultado como positiva para "03-deployment-estrategia-invalida" con estado "PASA"
    Finalmente limpio "kubectl delete deployment reto-03-estrategia --ignore-not-found"

  @reto_03 @mutante
  Escenario: Reto 03 - Mutante: Revertir strategy a enum inválido (mutante debe morir)
    # REQ-03: mutante debe rechazarse igual que el original
    Dado que tengo el manifesto corregido del reto "03-deployment-estrategia-invalida" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/03-deployment-estrategia-invalida"
    Y que reemplazo en el manifiesto temporal: 'type: RollingUpdate' con 'type: Rollingupdates'
    Cuando intento aplicar el manifiesto mutante con "kubectl apply --dry-run=server"
    Entonces el API server rechaza
    Y registro el resultado como mutante para "03-deployment-estrategia-invalida" con estado "PASA"

  # ============================================================
  # RETO 04: deployment-yaml-identacion (apiVersion + indentacion)
  # ============================================================

  @reto_04 @negativa
  Escenario: Reto 04 - Negativa: Deployment original rechazado (apiVersion o indentacion invalida)
    # REQ-04: apiVersion debe ser apps/v1
    Dado que tengo el manifesto original del reto "04-deployment-yaml-identacion" en "$FORK_BASE"
    Cuando intento aplicar el manifiesto con "kubectl apply --dry-run=server"
    Entonces el API server rechaza
    Y registro el resultado como negativa para "04-deployment-yaml-identacion" con estado "PASA"

  @reto_04 @positiva
  Escenario: Reto 04 - Positiva: Deployment corregido llega a 2/2 Ready (apiVersion y YAML válidos)
    # REQ-04: apiVersion apps/v1 + indentacion correcta
    Dado que tengo el manifesto corregido del reto "04-deployment-yaml-identacion" en "$FIX_BASE"
    Y que ejecuto "kubectl apply -f $FIX_BASE/04-deployment-yaml-identacion.yaml"
    Y espero 15 segundos
    Cuando ejecuto "kubectl rollout status deployment/reto-04-yaml --timeout=60s"
    Entonces el exit code debe ser "0"
    Y ejecuto "kubectl get deployment reto-04-yaml -o jsonpath={.status.readyReplicas}"
    Y el resultado debe ser "2"
    Y registro el resultado como positiva para "04-deployment-yaml-identacion" con estado "PASA"
    Finalmente limpio "kubectl delete deployment reto-04-yaml --ignore-not-found"

  @reto_04 @mutante
  Escenario: Reto 04 - Mutante: Revertir apiVersion a v1 (mutante debe morir)
    # REQ-04: mutante debe rechazarse igual que el original
    Dado que tengo el manifesto corregido del reto "04-deployment-yaml-identacion" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/04-deployment-yaml-identacion"
    Y que reemplazo en el manifiesto temporal: 'apiVersion: apps/v1' con 'apiVersion: v1'
    Cuando intento aplicar el manifiesto mutante con "kubectl apply --dry-run=server"
    Entonces el API server rechaza
    Y registro el resultado como mutante para "04-deployment-yaml-identacion" con estado "PASA"
