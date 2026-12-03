# language: es
# Arnes de Gherkin (pytest-bdd) para Semana 06 - Helm Charts
# Mapeo directo de ~/k8s/kubecafe-qa/qa/semana-06/run.sh
# 6 retos × 3 casos (negativa, positiva, mutante) = 18 escenarios

@semana_06 @helm @e2e
Característica: Semana 06 - Helm Charts (6 retos)

  Antecedentes:
    Dado que el clúster Kind "kubecafe" está disponible
    Y que el contexto actual es "kind-kubecafe"
    Y que helm está instalado
    Y que los namespaces de prueba están limpios
    Y que no hay releases de Helm con prefijo "reto-" instaladas

  # ============================================================
  # RETO 01: chart-metadata-roto (Chart.yaml con apiVersion/version inválidos)
  # ============================================================

  @reto_01 @negativa
  Escenario: Reto 01 - Negativa: helm lint falla (metadatos del Chart inválidos)
    # REQ-01: Chart.yaml debe tener apiVersion y version válidas
    Dado que tengo el chart original del reto "01-chart-metadata-roto" en "$FORK_BASE"
    Cuando ejecuto "helm lint $FORK_BASE/01-chart-metadata-roto"
    Entonces el exit code debe ser diferente de "0"
    Y el resultado debe contener "error"
    Y registro el resultado como negativa para "01-chart-metadata-roto" con estado "PASA"

  @reto_01 @positiva
  Escenario: Reto 01 - Positiva: helm lint pasa (Chart.yaml correcto)
    # REQ-01: apiVersion: v2 + version en formato SemVer (x.y.z)
    Dado que tengo el chart corregido del reto "01-chart-metadata-roto" en "$FIX_BASE"
    Cuando ejecuto "helm lint $FIX_BASE/01-chart-metadata-roto"
    Entonces el exit code debe ser "0"
    Y registro el resultado como positiva para "01-chart-metadata-roto" con estado "PASA"

  @reto_01 @mutante
  Escenario: Reto 01 - Mutante: Revertir apiVersion a v1 (mutante debe morir)
    # REQ-01: mutante debe fallar en helm lint
    Dado que tengo el chart corregido del reto "01-chart-metadata-roto" en "$FIX_BASE"
    Y que creo una copia temporal del chart en "$MUT_SCRATCH/01-chart-metadata-roto"
    Y que reemplazo en Chart.yaml: 'apiVersion: v2' con 'apiVersion: v1'
    Cuando ejecuto "helm lint $MUT_SCRATCH/01-chart-metadata-roto"
    Entonces el exit code debe ser diferente de "0"
    Y registro el resultado como mutante para "01-chart-metadata-roto" con estado "PASA"

  # ============================================================
  # RETO 02: template-values-roto (referencia a clave de values equivocada)
  # ============================================================

  @reto_02 @negativa
  Escenario: Reto 02 - Negativa: helm template renderiza valor vacío (ruta a values equivocada)
    # REQ-02: .Values.imagen.tag debe ser .Values.image.tag
    Dado que tengo el chart original del reto "02-template-values-roto" en "$FORK_BASE"
    Cuando ejecuto "helm template $FORK_BASE/02-template-values-roto"
    Entonces el resultado debe contener "image: docker.io/nginx"
    Y el resultado debe contener "tag: "
    Y el resultado no debe contener "tag: alpine"
    Y registro el resultado como negativa para "02-template-values-roto" con estado "PASA"

  @reto_02 @positiva
  Escenario: Reto 02 - Positiva: helm template renderiza el tag correcto (ruta a values correcta)
    # REQ-02: usar .Values.image.tag (clave correcta en values.yaml)
    Dado que tengo el chart corregido del reto "02-template-values-roto" en "$FIX_BASE"
    Cuando ejecuto "helm template $FIX_BASE/02-template-values-roto"
    Entonces el resultado debe contener "image: docker.io/nginx"
    Y el resultado debe contener "tag: alpine"
    Y registro el resultado como positiva para "02-template-values-roto" con estado "PASA"

  @reto_02 @mutante
  Escenario: Reto 02 - Mutante: Revertir a ruta equivocada imagen.tag (mutante debe morir)
    # REQ-02: mutante debe quedarse sin tag renderizado
    Dado que tengo el chart corregido del reto "02-template-values-roto" en "$FIX_BASE"
    Y que creo una copia temporal del chart en "$MUT_SCRATCH/02-template-values-roto"
    Y que reemplazo en templates/deployment.yaml: '.Values.image.tag' con '.Values.imagen.tag'
    Cuando ejecuto "helm template $MUT_SCRATCH/02-template-values-roto"
    Entonces el resultado debe contener "tag: "
    Y el resultado no debe contener "tag: alpine"
    Y registro el resultado como mutante para "02-template-values-roto" con estado "PASA"

  # ============================================================
  # RETO 03: template-indentacion-nindent (YAML renderizado sin indentación correcta)
  # ============================================================

  @reto_03 @negativa
  Escenario: Reto 03 - Negativa: helm template + yamllint falla (indentación incorrecta)
    # REQ-03: usar toYaml | nindent N para incrustaciones
    Dado que tengo el chart original del reto "03-template-indentacion-nindent" en "$FORK_BASE"
    Cuando ejecuto "helm template $FORK_BASE/03-template-indentacion-nindent | yamllint -"
    Entonces el exit code debe ser diferente de "0"
    Y el resultado debe contener "error"
    Y registro el resultado como negativa para "03-template-indentacion-nindent" con estado "PASA"

  @reto_03 @positiva
  Escenario: Reto 03 - Positiva: helm template + yamllint pasa (indentación correcta)
    # REQ-03: agregar toYaml | nindent con la sangría apropiada
    Dado que tengo el chart corregido del reto "03-template-indentacion-nindent" en "$FIX_BASE"
    Cuando ejecuto "helm template $FIX_BASE/03-template-indentacion-nindent | yamllint -"
    Entonces el exit code debe ser "0"
    Y registro el resultado como positiva para "03-template-indentacion-nindent" con estado "PASA"

  @reto_03 @mutante
  Escenario: Reto 03 - Mutante: Quitar nindent (mutante debe morir)
    # REQ-03: mutante debe quedarse sin indentación
    Dado que tengo el chart corregido del reto "03-template-indentacion-nindent" en "$FIX_BASE"
    Y que creo una copia temporal del chart en "$MUT_SCRATCH/03-template-indentacion-nindent"
    Y que reemplazo en templates/deployment.yaml: 'toYaml | nindent 12' con 'toYaml'
    Cuando ejecuto "helm template $MUT_SCRATCH/03-template-indentacion-nindent | yamllint -"
    Entonces el exit code debe ser diferente de "0"
    Y registro el resultado como mutante para "03-template-indentacion-nindent" con estado "PASA"

  # ============================================================
  # RETO 04: service-port-mismatch (puerto del Service no coincide con containerPort)
  # ============================================================

  @reto_04 @negativa
  Escenario: Reto 04 - Negativa: helm template muestra puerto incorrecto (mismatch)
    # REQ-04: port debe coincidir con targetPort/containerPort
    Dado que tengo el chart original del reto "04-service-port-mismatch" en "$FORK_BASE"
    Cuando ejecuto "helm template $FORK_BASE/04-service-port-mismatch"
    Entonces el resultado debe contener "port: 8080"
    Y el resultado debe contener "targetPort: 80"
    Y el resultado no debe contener "targetPort: 8080"
    Y registro el resultado como negativa para "04-service-port-mismatch" con estado "PASA"

  @reto_04 @positiva
  Escenario: Reto 04 - Positiva: helm template muestra puerto correcto (alineado)
    # REQ-04: puerto del Service coincide con containerPort (80)
    Dado que tengo el chart corregido del reto "04-service-port-mismatch" en "$FIX_BASE"
    Cuando ejecuto "helm template $FIX_BASE/04-service-port-mismatch"
    Entonces el resultado debe contener "port: 80"
    Y el resultado debe contener "targetPort: 80"
    Y registro el resultado como positiva para "04-service-port-mismatch" con estado "PASA"

  @reto_04 @mutante
  Escenario: Reto 04 - Mutante: Revertir targetPort a 80 (mutante debe morir)
    # REQ-04: mutante debe quedarse con mismatch
    Dado que tengo el chart corregido del reto "04-service-port-mismatch" en "$FIX_BASE"
    Y que creo una copia temporal del chart en "$MUT_SCRATCH/04-service-port-mismatch"
    Y que reemplazo en templates/service.yaml: 'targetPort: 80' con 'targetPort: 9000'
    Cuando ejecuto "helm template $MUT_SCRATCH/04-service-port-mismatch"
    Entonces el resultado debe contener "port: 80"
    Y el resultado debe contener "targetPort: 9000"
    Y registro el resultado como mutante para "04-service-port-mismatch" con estado "PASA"

  # ============================================================
  # RETO 05: helm-hook-test-roto (prueba de helm apunta a puerto equivocado)
  # ============================================================

  @reto_05 @negativa
  Escenario: Reto 05 - Negativa: helm test falla (pod de test usa puerto equivocado)
    # REQ-05: helm test debe apuntar al puerto real del Service
    Dado que tengo el chart original del reto "05-helm-hook-test-roto" en "$FORK_BASE"
    Y que ejecuto "helm install reto-05 $FORK_BASE/05-helm-hook-test-roto --wait --timeout=120s"
    Y espero 10 segundos
    Cuando ejecuto "helm test reto-05 --timeout=30s"
    Entonces el exit code debe ser diferente de "0"
    Y registro el resultado como negativa para "05-helm-hook-test-roto" con estado "PASA"
    Finalmente limpio "helm delete reto-05 --ignore-not-found"

  @reto_05 @positiva
  Escenario: Reto 05 - Positiva: helm test pasa (prueba usa puerto correcto)
    # REQ-05: helm test pod debe curl al puerto real del Service (80, no 9999)
    Dado que tengo el chart corregido del reto "05-helm-hook-test-roto" en "$FIX_BASE"
    Y que ejecuto "helm install reto-05 $FIX_BASE/05-helm-hook-test-roto --wait --timeout=120s"
    Y espero 10 segundos
    Cuando ejecuto "helm test reto-05 --timeout=30s"
    Entonces el exit code debe ser "0"
    Y registro el resultado como positiva para "05-helm-hook-test-roto" con estado "PASA"
    Finalmente limpio "helm delete reto-05 --ignore-not-found"

  @reto_05 @mutante
  Escenario: Reto 05 - Mutante: Revertir puerto del test a 9999 (mutante debe morir)
    # REQ-05: mutante debe quedarse con helm test fallando
    Dado que tengo el chart corregido del reto "05-helm-hook-test-roto" en "$FIX_BASE"
    Y que creo una copia temporal del chart en "$MUT_SCRATCH/05-helm-hook-test-roto"
    Y que reemplazo en templates/tests/test-connection.yaml: ':80' con ':9999'
    Y que ejecuto "helm install reto-05 $MUT_SCRATCH/05-helm-hook-test-roto --wait --timeout=120s"
    Y espero 10 segundos
    Cuando ejecuto "helm test reto-05 --timeout=30s"
    Entonces el exit code debe ser diferente de "0"
    Y registro el resultado como mutante para "05-helm-hook-test-roto" con estado "PASA"
    Finalmente limpio "helm delete reto-05 --ignore-not-found"

  # ============================================================
  # RETO 06: helm-cli-upgrade-rollback (upgrade a versión rota, rollback a buena)
  # ============================================================

  @reto_06 @negativa
  Escenario: Reto 06 - Negativa: helm upgrade instala versión rota (imagen fantasma)
    # REQ-06: values-prod debe tener un tag de imagen válido
    Dado que tengo el chart original del reto "06-helm-cli-upgrade-rollback" en "$FORK_BASE"
    Y que ejecuto "helm install reto-06 $FORK_BASE/06-helm-cli-upgrade-rollback --wait --timeout=120s"
    Y espero 8 segundos
    Y que ejecuto "helm list -a | grep reto-06"
    Cuando ejecuto "helm upgrade reto-06 $FORK_BASE/06-helm-cli-upgrade-rollback -f $FORK_BASE/06-helm-cli-upgrade-rollback/values-prod.yaml --wait --timeout=30s"
    Entonces el exit code debe ser diferente de "0" o el Pod debe estar en ImagePullBackOff
    Y registro el resultado como negativa para "06-helm-cli-upgrade-rollback" con estado "PASA"
    Finalmente limpio "helm delete reto-06 --ignore-not-found"

  @reto_06 @positiva
  Escenario: Reto 06 - Positiva: helm upgrade a versión buena (imagen válida), rollback funciona
    # REQ-06: flujo completo: install → upgrade (bueno) → rollback
    Dado que tengo el chart corregido del reto "06-helm-cli-upgrade-rollback" en "$FIX_BASE"
    Y que ejecuto "helm install reto-06 $FIX_BASE/06-helm-cli-upgrade-rollback --wait --timeout=120s"
    Y espero 8 segundos
    Y que ejecuto "helm history reto-06"
    Cuando ejecuto "helm upgrade reto-06 $FIX_BASE/06-helm-cli-upgrade-rollback -f $FIX_BASE/06-helm-cli-upgrade-rollback/values-prod.yaml --wait --timeout=120s"
    Entonces el exit code debe ser "0"
    Y ejecuto "helm history reto-06"
    Y el resultado debe contener "2 items" o "REVISION 2"
    Y ejecuto "kubectl get deployment reto-06"
    Y el resultado no debe contener "ImagePullBackOff"
    Y ejecuto "helm rollback reto-06 1"
    Y ejecuto "helm history reto-06"
    Y el resultado contiene "REVISION 3"
    Y registro el resultado como positiva para "06-helm-cli-upgrade-rollback" con estado "PASA"
    Finalmente limpio "helm delete reto-06 --ignore-not-found"

  @reto_06 @mutante
  Escenario: Reto 06 - Mutante: values-prod con imagen fantasma (mutante debe morir)
    # REQ-06: mutante debe fallar en upgrade como el original
    Dado que tengo el chart corregido del reto "06-helm-cli-upgrade-rollback" en "$FIX_BASE"
    Y que creo una copia temporal del chart en "$MUT_SCRATCH/06-helm-cli-upgrade-rollback"
    Y que reemplazo en values-prod.yaml: 'tag: "latest"' con 'tag: "version-fantasma-999"'
    Y que ejecuto "helm install reto-06 $MUT_SCRATCH/06-helm-cli-upgrade-rollback --wait --timeout=120s"
    Y espero 8 segundos
    Cuando ejecuto "helm upgrade reto-06 $MUT_SCRATCH/06-helm-cli-upgrade-rollback -f $MUT_SCRATCH/06-helm-cli-upgrade-rollback/values-prod.yaml --wait --timeout=30s"
    Entonces el exit code debe ser diferente de "0" o el Pod debe estar en ImagePullBackOff
    Y registro el resultado como mutante para "06-helm-cli-upgrade-rollback" con estado "PASA"
    Finalmente limpio "helm delete reto-06 --ignore-not-found"
