# language: es
# Arnes de Gherkin (pytest-bdd) para Semana 04 - ConfigMaps, Secrets, Volumes y PV/PVC
# Mapeo directo de ~/k8s/kubecafe-qa/qa/semana-04/run.sh
# 5 retos × 3 casos (negativa, positiva, mutante) = 15 escenarios

@semana_04 @config_storage @e2e
Característica: Semana 04 - ConfigMaps, Secrets, Volumes y PV/PVC (5 retos)

  Antecedentes:
    Dado que el clúster Kind "kubecafe" está disponible
    Y que el contexto actual es "kind-kubecafe"
    Y que los namespaces de prueba están limpios
    Y que no hay Pods con prefijo "reto-" corriendo

  # ============================================================
  # RETO 01: configmap-clave-inexistente (env var apunta a clave que no existe)
  # ============================================================

  @reto_01 @negativa
  Escenario: Reto 01 - Negativa: Pod en CreateContainerConfigError (clave inexistente en ConfigMap)
    # REQ-01: configMapKeyRef.key debe existir en el ConfigMap
    Dado que tengo el manifesto original del reto "01-configmap-clave-inexistente" en "$FORK_BASE"
    Y que ejecuto "kubectl apply -f $FORK_BASE/01-configmap-clave-inexistente.yaml"
    Y espero 8 segundos
    Cuando ejecuto "kubectl get pod barista-reto-01 -o jsonpath={.status.containerStatuses[0].state.waiting.reason}"
    Entonces el resultado debe ser "CreateContainerConfigError"
    Y ejecuto "kubectl describe pod barista-reto-01"
    Y el resultado debe contener "not found"
    Y registro el resultado como negativa para "01-configmap-clave-inexistente" con estado "PASA"
    Finalmente limpio "kubectl delete pod barista-reto-01 --ignore-not-found && kubectl delete cm menu-precios-cfg --ignore-not-found"

  @reto_01 @positiva
  Escenario: Reto 01 - Positiva: Pod llega a Running (clave correcta en ConfigMap)
    # REQ-01: usar clave PRECIO_TINTO que existe en menu-precios-cfg
    Dado que tengo el manifesto corregido del reto "01-configmap-clave-inexistente" en "$FIX_BASE"
    Y que ejecuto "kubectl apply -f $FIX_BASE/01-configmap-clave-inexistente.yaml"
    Y espero 10 segundos
    Cuando ejecuto "kubectl get pod barista-reto-01 -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Running"
    Y ejecuto "kubectl get pod barista-reto-01 -o jsonpath={.status.containerStatuses[0].restartCount}"
    Y el resultado debe ser "0"
    Y registro el resultado como positiva para "01-configmap-clave-inexistente" con estado "PASA"
    Finalmente limpio "kubectl delete pod barista-reto-01 --ignore-not-found && kubectl delete cm menu-precios-cfg --ignore-not-found"

  @reto_01 @mutante
  Escenario: Reto 01 - Mutante: Revertir clave a inexistente (mutante debe morir)
    # REQ-01: mutante debe quedarse en CreateContainerConfigError
    Dado que tengo el manifesto corregido del reto "01-configmap-clave-inexistente" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/01-configmap-clave-inexistente"
    Y que reemplazo en el manifiesto temporal: 'key: PRECIO_TINTO' con 'key: PRECIO_ESPRESSO'
    Y que ejecuto "kubectl apply -f $MUT_SCRATCH/01-configmap-clave-inexistente/01-configmap-clave-inexistente.yaml"
    Y espero 8 segundos
    Cuando ejecuto "kubectl get pod barista-reto-01 -o jsonpath={.status.containerStatuses[0].state.waiting.reason}"
    Entonces el resultado debe ser "CreateContainerConfigError"
    Y registro el resultado como mutante para "01-configmap-clave-inexistente" con estado "PASA"
    Finalmente limpio "kubectl delete pod barista-reto-01 --ignore-not-found && kubectl delete cm menu-precios-cfg --ignore-not-found"

  # ============================================================
  # RETO 02: secret-base64-roto (referencia rota en secretKeyRef)
  # ============================================================

  @reto_02 @negativa
  Escenario: Reto 02 - Negativa: Pod en CreateContainerConfigError (Secret inexistente)
    # REQ-02: secretKeyRef.name y .key deben existir en un Secret real
    Dado que tengo el manifesto original del reto "02-secret-base64-roto" en "$FORK_BASE"
    Y que ejecuto "kubectl apply -f $FORK_BASE/02-secret-base64-roto.yaml"
    Y espero 8 segundos
    Cuando ejecuto "kubectl get pod caja-reto-02 -o jsonpath={.status.containerStatuses[0].state.waiting.reason}"
    Entonces el resultado debe ser "CreateContainerConfigError"
    Y ejecuto "kubectl describe pod caja-reto-02"
    Y el resultado debe contener "secret"
    Y registro el resultado como negativa para "02-secret-base64-roto" con estado "PASA"
    Finalmente limpio "kubectl delete pod caja-reto-02 --ignore-not-found && kubectl delete secret secreto-inexistente --ignore-not-found"

  @reto_02 @positiva
  Escenario: Reto 02 - Positiva: Pod llega a Running (referencia correcta a Secret)
    # REQ-02: usar secretKeyRef.name=credenciales-kubecafe key=API_TOKEN
    Dado que tengo el manifesto corregido del reto "02-secret-base64-roto" en "$FIX_BASE"
    Y que ejecuto "kubectl apply -f $FIX_BASE/02-secret-base64-roto.yaml"
    Y espero 10 segundos
    Cuando ejecuto "kubectl get pod caja-reto-02 -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Running"
    Y ejecuto "kubectl get pod caja-reto-02 -o jsonpath={.status.containerStatuses[0].restartCount}"
    Y el resultado debe ser "0"
    Y registro el resultado como positiva para "02-secret-base64-roto" con estado "PASA"
    Finalmente limpio "kubectl delete pod caja-reto-02 --ignore-not-found && kubectl delete secret credenciales-kubecafe --ignore-not-found"

  @reto_02 @mutante
  Escenario: Reto 02 - Mutante: Revertir Secret a inexistente (mutante debe morir)
    # REQ-02: mutante debe quedarse en CreateContainerConfigError
    Dado que tengo el manifesto corregido del reto "02-secret-base64-roto" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/02-secret-base64-roto"
    Y que reemplazo en el manifiesto temporal: 'name: credenciales-kubecafe' con 'name: secreto-inexistente'
    Y que ejecuto "kubectl apply -f $MUT_SCRATCH/02-secret-base64-roto/02-secret-base64-roto.yaml"
    Y espero 8 segundos
    Cuando ejecuto "kubectl get pod caja-reto-02 -o jsonpath={.status.containerStatuses[0].state.waiting.reason}"
    Entonces el resultado debe ser "CreateContainerConfigError"
    Y registro el resultado como mutante para "02-secret-base64-roto" con estado "PASA"
    Finalmente limpio "kubectl delete pod caja-reto-02 --ignore-not-found && kubectl delete secret credenciales-kubecafe --ignore-not-found"

  # ============================================================
  # RETO 03: pvc-pendiente-storageclass (StorageClass y capacidad no coinciden)
  # ============================================================

  @reto_03 @negativa
  Escenario: Reto 03 - Negativa: PVC en Pending (StorageClass y/o capacidad no coinciden con PV)
    # REQ-03: storageClassName y requests.storage deben coincidir con PV disponible
    Dado que tengo el manifesto original del reto "03-pvc-pendiente-storageclass" en "$FORK_BASE"
    Y que ejecuto "kubectl apply -f $FORK_BASE/03-pvc-pendiente-storageclass.yaml"
    Y espero 8 segundos
    Cuando ejecuto "kubectl get pvc bodega-reto-03-pvc -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Pending"
    Y registro el resultado como negativa para "03-pvc-pendiente-storageclass" con estado "PASA"
    Finalmente limpio "kubectl delete pvc bodega-reto-03-pvc --ignore-not-found && kubectl delete pv bodega-reto-03-pv --ignore-not-found"

  @reto_03 @positiva
  Escenario: Reto 03 - Positiva: PVC llega a Bound (StorageClass y capacidad correctas)
    # REQ-03: storageClassName=manual + requests.storage=1Gi (coincide con PV)
    Dado que tengo el manifesto corregido del reto "03-pvc-pendiente-storageclass" en "$FIX_BASE"
    Y que ejecuto "kubectl apply -f $FIX_BASE/03-pvc-pendiente-storageclass.yaml"
    Y espero 10 segundos
    Cuando ejecuto "kubectl get pvc bodega-reto-03-pvc -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Bound"
    Y ejecuto "kubectl get pv bodega-reto-03-pv -o jsonpath={.status.phase}"
    Y el resultado debe ser "Bound"
    Y registro el resultado como positiva para "03-pvc-pendiente-storageclass" con estado "PASA"
    Finalmente limpio "kubectl delete pvc bodega-reto-03-pvc --ignore-not-found && kubectl delete pv bodega-reto-03-pv --ignore-not-found"

  @reto_03 @mutante
  Escenario: Reto 03 - Mutante: Revertir StorageClass a inexistente (mutante debe morir)
    # REQ-03: mutante debe quedarse en Pending
    Dado que tengo el manifesto corregido del reto "03-pvc-pendiente-storageclass" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/03-pvc-pendiente-storageclass"
    Y que reemplazo en el manifiesto temporal: 'storageClassName: manual' con 'storageClassName: ssd-ultra-inexistente'
    Y que ejecuto "kubectl apply -f $MUT_SCRATCH/03-pvc-pendiente-storageclass/03-pvc-pendiente-storageclass.yaml"
    Y espero 8 segundos
    Cuando ejecuto "kubectl get pvc bodega-reto-03-pvc -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Pending"
    Y registro el resultado como mutante para "03-pvc-pendiente-storageclass" con estado "PASA"
    Finalmente limpio "kubectl delete pvc bodega-reto-03-pvc --ignore-not-found && kubectl delete pv bodega-reto-03-pv --ignore-not-found"

  # ============================================================
  # RETO 04: volumen-mountpath-roto (volumeMount referencia volume inexistente)
  # ============================================================

  @reto_04 @negativa
  Escenario: Reto 04 - Negativa: Pod rechazado (volumeMount.name no existe en volumes)
    # REQ-04: volumeMount.name debe coincidir con un name en spec.volumes
    Dado que tengo el manifesto original del reto "04-volumen-mountpath-roto" en "$FORK_BASE"
    Cuando intento aplicar el manifiesto con "kubectl apply --dry-run=server"
    Entonces el API server rechaza con "Not found"
    Y registro el resultado como negativa para "04-volumen-mountpath-roto" con estado "PASA"

  @reto_04 @positiva
  Escenario: Reto 04 - Positiva: Pod llega a Running (volumeMount referencia correcta)
    # REQ-04: volumeMount.name = volumen-bodega
    Dado que tengo el manifesto corregido del reto "04-volumen-mountpath-roto" en "$FIX_BASE"
    Y que ejecuto "kubectl apply -f $FIX_BASE/04-volumen-mountpath-roto.yaml"
    Y espero 10 segundos
    Cuando ejecuto "kubectl get pod pod-volumen-reto-04 -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Running"
    Y ejecuto "kubectl get pod pod-volumen-reto-04 -o jsonpath={.status.containerStatuses[0].restartCount}"
    Y el resultado debe ser "0"
    Y registro el resultado como positiva para "04-volumen-mountpath-roto" con estado "PASA"
    Finalmente limpio "kubectl delete pod pod-volumen-reto-04 --ignore-not-found"

  @reto_04 @mutante
  Escenario: Reto 04 - Mutante: Revertir volumeMount.name a inexistente (mutante debe morir)
    # REQ-04: mutante debe rechazarse igual que el original
    Dado que tengo el manifesto corregido del reto "04-volumen-mountpath-roto" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/04-volumen-mountpath-roto"
    Y que reemplazo en el manifiesto temporal: 'name: volumen-bodega' con 'name: datos-kubecafe'
    Cuando intento aplicar el manifiesto mutante con "kubectl apply --dry-run=server"
    Entonces el API server rechaza con "Not found"
    Y registro el resultado como mutante para "04-volumen-mountpath-roto" con estado "PASA"

  # ============================================================
  # RETO 05: configmap-volumen-roto (configMap.items[].key inexistente)
  # ============================================================

  @reto_05 @negativa
  Escenario: Reto 05 - Negativa: Pod en ContainerCreating (clave del ConfigMap no existe)
    # REQ-05: volumes[].configMap.items[].key debe existir en el ConfigMap
    Dado que tengo el manifesto original del reto "05-configmap-volumen-roto" en "$FORK_BASE"
    Y que ejecuto "kubectl apply -f $FORK_BASE/05-configmap-volumen-roto.yaml"
    Y espero 8 segundos
    Cuando ejecuto "kubectl get pod web-reto-05 -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Pending"
    Y ejecuto "kubectl describe pod web-reto-05"
    Y el resultado debe contener "MountVolume.SetUp failed"
    Y registro el resultado como negativa para "05-configmap-volumen-roto" con estado "PASA"
    Finalmente limpio "kubectl delete pod web-reto-05 --ignore-not-found && kubectl delete cm menu-html-reto-05 --ignore-not-found"

  @reto_05 @positiva
  Escenario: Reto 05 - Positiva: Pod llega a Running (clave correcta en ConfigMap)
    # REQ-05: usar clave pagina.html que existe en menu-html-reto-05
    Dado que tengo el manifesto corregido del reto "05-configmap-volumen-roto" en "$FIX_BASE"
    Y que ejecuto "kubectl apply -f $FIX_BASE/05-configmap-volumen-roto.yaml"
    Y espero 10 segundos
    Cuando ejecuto "kubectl get pod web-reto-05 -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Running"
    Y ejecuto "kubectl get pod web-reto-05 -o jsonpath={.status.containerStatuses[0].restartCount}"
    Y el resultado debe ser "0"
    Y registro el resultado como positiva para "05-configmap-volumen-roto" con estado "PASA"
    Finalmente limpio "kubectl delete pod web-reto-05 --ignore-not-found && kubectl delete cm menu-html-reto-05 --ignore-not-found"

  @reto_05 @mutante
  Escenario: Reto 05 - Mutante: Revertir clave del item a inexistente (mutante debe morir)
    # REQ-05: mutante debe quedarse en ContainerCreating/Pending
    Dado que tengo el manifesto corregido del reto "05-configmap-volumen-roto" en "$FIX_BASE"
    Y que creo una copia temporal del manifiesto en "$MUT_SCRATCH/05-configmap-volumen-roto"
    Y que reemplazo en el manifiesto temporal: 'key: pagina.html' con 'key: menu.html'
    Y que ejecuto "kubectl apply -f $MUT_SCRATCH/05-configmap-volumen-roto/05-configmap-volumen-roto.yaml"
    Y espero 8 segundos
    Cuando ejecuto "kubectl get pod web-reto-05 -o jsonpath={.status.phase}"
    Entonces el resultado debe ser "Pending"
    Y registro el resultado como mutante para "05-configmap-volumen-roto" con estado "PASA"
    Finalmente limpio "kubectl delete pod web-reto-05 --ignore-not-found && kubectl delete cm menu-html-reto-05 --ignore-not-found"
