# language: es
# Arnes de Gherkin (pytest-bdd) para Semana 03 - Services y Gateway API
# Mapeo directo de ~/k8s/kubecafe-qa/qa/semana-03/run.sh
# 4 retos × 4 casos (negativa, diagnostico, positiva, mutante)
# Muestra: 3 retos (Reto 01, Reto 02, Reto 03) = 12 escenarios

@semana_03 @kubernetes @services @e2e
Característica: Semana 03 - Services, CoreDNS y Gateway API (muestra de 3 retos)

  Antecedentes:
    Dado que el cluster "kind-kubecafe" está sano (3+ nodos Ready, 3+ Cilium Running)
    Y que el fork se encuentra en la ruta "$FORK"
    Y que la imagen "nginx:alpine" está disponible en el cluster
    Y que la imagen "curlimages/curl:8.10.1" está disponible en el cluster
    Y que el directorio de evidencias está limpio
    Y que no hay namespaces con prefijo "kcqa-s03-" en el cluster

  # ============================================================
  # RETO 01: Selector del Service no coincide con labels del Pod
  # ============================================================

  @reto_01 @negativa
  Escenario: Reto 01 - Negativa: Service con selector equivocado (Endpoints <none>)
    # REQ-01: el selector del Service debe coincidir con labels del Pod
    Dado que creo un namespace "kcqa-s03-r01-negativa"
    Y que tengo el manifesto YAML original del reto "01-service-selector-roto" en "$ORIG_BASE"
    Cuando aplico el manifesto original en el namespace "kcqa-s03-r01-negativa"
    Y espero 3 segundos
    Entonces ejecuto "kubectl get endpoints -n kcqa-s03-r01-negativa -o jsonpath={.items[0].subsets}"
    Y el resultado debe ser vacío (valor <none>)
    Y ejecuto "kubectl describe svc -n kcqa-s03-r01-negativa" para diagnóstico
    Y el log de diagnóstico debe contener "Endpoints: <none>"
    Y registro el resultado como negativa para "01-service-selector-roto" con estado "PASA"
    Finalmente borro el namespace "kcqa-s03-r01-negativa"

  @reto_01 @diagnostico
  Escenario: Reto 01 - Diagnóstico: Verificar desalineación de selector
    # Paso de diagnóstico: comparar app: label real vs selector esperado
    Dado que creo un namespace "kcqa-s03-r01-diag"
    Y que aplico el manifesto original del reto en "kcqa-s03-r01-diag"
    Y espero 2 segundos
    Entonces ejecuto "kubectl get pods -n kcqa-s03-r01-diag -o jsonpath={.items[0].metadata.labels.app}"
    Y guardo este valor como "real_label"
    Y ejecuto "kubectl get svc -n kcqa-s03-r01-diag -o jsonpath={.items[0].spec.selector.app}"
    Y guardo este valor como "selector_label"
    Y ambos valores deben ser diferentes
    Y registro el diagnóstico en "01-service-selector-roto"
    Finalmente borro el namespace "kcqa-s03-r01-diag"

  @reto_01 @positiva
  Escenario: Reto 01 - Positiva: Service corregido con selector que coincide (Endpoints poblados)
    # REQ-01: el selector debe coincidir, Endpoints debe tener direcciones IP
    Dado que creo un namespace "kcqa-s03-r01-positiva"
    Y que tengo el manifesto YAML corregido del reto "01-service-selector-roto" en "$FIX_BASE"
    Cuando aplico el manifesto corregido en el namespace "kcqa-s03-r01-positiva"
    Y espero 3 segundos
    Entonces ejecuto "kubectl get endpoints -n kcqa-s03-r01-positiva -o jsonpath={.items[0].subsets[0].addresses[0].ip}"
    Y el resultado debe ser una dirección IP válida (patrón ^\d+\.\d+\.\d+\.\d+$)
    Y ejecuto "kubectl get svc -n kcqa-s03-r01-positiva -o name"
    Y ejecuto un curl desde un Pod cliente a "http://<service-name>:80" en el namespace "kcqa-s03-r01-positiva"
    Y el código HTTP debe ser "200"
    Y registro el resultado como positiva para "01-service-selector-roto" con estado "PASA"
    Finalmente borro el namespace "kcqa-s03-r01-positiva"

  @reto_01 @mutante
  Escenario: Reto 01 - Mutante: Reintroducir selector equivocado (mutante debe morir)
    # REQ-01: mutante debe fallar igual que la negativa
    Dado que creo un namespace "kcqa-s03-r01-mutante"
    Y que tengo el manifesto corregido del reto "01-service-selector-roto" en "$FIX_BASE"
    Y que creo una copia temporal del manifesto en "$MUT_SCRATCH/01-service-selector-roto.yaml"
    Y que reemplazo en el manifesto temporal el selector "app: kubecafe-barra" (después de "name: barra-svc") con "app: label-incorrecto"
    Cuando aplico el manifesto mutante en el namespace "kcqa-s03-r01-mutante"
    Y espero 3 segundos
    Entonces ejecuto "kubectl get endpoints -n kcqa-s03-r01-mutante -o jsonpath={.items[0].subsets}"
    Y el resultado debe ser vacío (valor <none>)
    Y registro el resultado como mutante para "01-service-selector-roto" con estado "PASA"
    Finalmente borro el namespace "kcqa-s03-r01-mutante"

  # ============================================================
  # RETO 02: targetPort no coincide con containerPort
  # ============================================================

  @reto_02 @negativa
  Escenario: Reto 02 - Negativa: Service apunta a puerto equivocado (curl Connection refused)
    # REQ-02: el targetPort debe coincidir con containerPort de la app
    Dado que creo un namespace "kcqa-s03-r02-negativa"
    Y que tengo el manifesto YAML original del reto "02-targetport-roto" en "$ORIG_BASE"
    Cuando aplico el manifesto original en el namespace "kcqa-s03-r02-negativa"
    Y espero 3 segundos
    Entonces ejecuto "kubectl get endpoints -n kcqa-s03-r02-negativa -o jsonpath={.items[0].subsets[0].ports[0].port}"
    Y guardo este valor como "endpoint_port"
    Y el puerto debe ser diferente al puerto esperado de la aplicación (8080)
    Y ejecuto un curl desde un Pod cliente a "http://<service-name>:80" en el namespace "kcqa-s03-r02-negativa"
    Y el curl debe fallar con "Connection refused" o timeout
    Y registro el resultado como negativa para "02-targetport-roto" con estado "PASA"
    Finalmente borro el namespace "kcqa-s03-r02-negativa"

  @reto_02 @diagnostico
  Escenario: Reto 02 - Diagnóstico: Verificar desalineación de puerto
    # Paso de diagnóstico: comparar containerPort vs targetPort
    Dado que creo un namespace "kcqa-s03-r02-diag"
    Y que aplico el manifesto original del reto en "kcqa-s03-r02-diag"
    Y espero 2 segundos
    Entonces ejecuto "kubectl get pods -n kcqa-s03-r02-diag -o jsonpath={.items[0].spec.containers[0].ports[0].containerPort}"
    Y guardo este valor como "container_port"
    Y ejecuto "kubectl get svc -n kcqa-s03-r02-diag -o jsonpath={.items[0].spec.ports[0].targetPort}"
    Y guardo este valor como "target_port"
    Y ambos valores deben ser diferentes
    Y registro el diagnóstico en "02-targetport-roto"
    Finalmente borro el namespace "kcqa-s03-r02-diag"

  @reto_02 @positiva
  Escenario: Reto 02 - Positiva: Service corregido apunta a puerto correcto (curl 200)
    # REQ-02: el targetPort debe coincidir con containerPort
    Dado que creo un namespace "kcqa-s03-r02-positiva"
    Y que tengo el manifesto YAML corregido del reto "02-targetport-roto" en "$FIX_BASE"
    Cuando aplico el manifesto corregido en el namespace "kcqa-s03-r02-positiva"
    Y espero 3 segundos
    Entonces ejecuto un curl desde un Pod cliente a "http://<service-name>:80" en el namespace "kcqa-s03-r02-positiva"
    Y el código HTTP debe ser "200"
    Y registro el resultado como positiva para "02-targetport-roto" con estado "PASA"
    Finalmente borro el namespace "kcqa-s03-r02-positiva"

  @reto_02 @mutante
  Escenario: Reto 02 - Mutante: Revertir targetPort a puerto equivocado (mutante debe morir)
    # REQ-02: mutante debe fallar igual que la negativa
    Dado que creo un namespace "kcqa-s03-r02-mutante"
    Y que tengo el manifesto corregido del reto "02-targetport-roto" en "$FIX_BASE"
    Y que creo una copia temporal del manifesto en "$MUT_SCRATCH/02-targetport-roto.yaml"
    Y que reemplazo en el manifesto temporal "targetPort: 8080" con "targetPort: 5000"
    Cuando aplico el manifesto mutante en el namespace "kcqa-s03-r02-mutante"
    Y espero 3 segundos
    Entonces ejecuto un curl desde un Pod cliente a "http://<service-name>:80" en el namespace "kcqa-s03-r02-mutante"
    Y el curl debe fallar con "Connection refused" o timeout
    Y registro el resultado como mutante para "02-targetport-roto" con estado "PASA"
    Finalmente borro el namespace "kcqa-s03-r02-mutante"

  # ============================================================
  # RETO 03: nodePort fuera del rango 30000-32767
  # ============================================================

  @reto_03 @negativa
  Escenario: Reto 03 - Negativa: Service con nodePort fuera de rango (API Server rechaza)
    # REQ-03: nodePort debe estar en rango 30000-32767
    Dado que creo un namespace "kcqa-s03-r03-negativa"
    Y que tengo el manifesto YAML original del reto "03-nodeport-fuera-rango" en "$ORIG_BASE"
    Cuando intento aplicar el manifesto original en el namespace "kcqa-s03-r03-negativa"
    Entonces el exit code debe ser diferente de "0"
    Y el stderr debe contener "30000" O "32767" O "Invalid" O "out of range"
    Y registro el resultado como negativa para "03-nodeport-fuera-rango" con estado "PASA"
    Finalmente borro el namespace "kcqa-s03-r03-negativa"

  @reto_03 @diagnostico
  Escenario: Reto 03 - Diagnóstico: Verificar valor de nodePort inválido
    # Paso de diagnóstico: extraer el nodePort del manifesto
    Dado que tengo el manifesto YAML original del reto "03-nodeport-fuera-rango" en "$ORIG_BASE"
    Cuando ejecuto "cat <manifesto> | grep nodePort"
    Entonces guardo este valor como "nodePort_original"
    Y el valor debe estar fuera del rango 30000-32767 (< 30000 OR > 32767)
    Y registro el diagnóstico en "03-nodeport-fuera-rango"

  @reto_03 @positiva
  Escenario: Reto 03 - Positiva: Service corregido con nodePort válido (API Server acepta)
    # REQ-03: nodePort debe estar en rango válido; agrego un Deployment nginx como backend
    Dado que creo un namespace "kcqa-s03-r03-positiva"
    Y que tengo el manifesto YAML corregido del reto "03-nodeport-fuera-rango" en "$FIX_BASE"
    Y que extraigo el nodePort corregido como "port_corregido"
    Cuando aplico el manifesto corregido en el namespace "kcqa-s03-r03-positiva"
    Y espero 2 segundos
    Entonces el exit code debe ser "0"
    Y ejecuto "kubectl get svc -n kcqa-s03-r03-positiva -o jsonpath={.items[0].spec.ports[0].nodePort}"
    Y el valor debe estar en rango 30000-32767
    Y aplico un Deployment nginx de ejemplo (prefijo kcqa-) como backend en el namespace
    Y ejecuto un curl a "http://localhost:<nodePort>" desde un nodo
    Y el código HTTP debe ser "200"
    Y registro el resultado como positiva para "03-nodeport-fuera-rango" con estado "PASA"
    Finalmente borro el namespace "kcqa-s03-r03-positiva"

  @reto_03 @mutante
  Escenario: Reto 03 - Mutante: Reintroducir nodePort fuera de rango (mutante debe morir)
    # REQ-03: mutante debe fallar igual que la negativa
    Dado que creo un namespace "kcqa-s03-r03-mutante"
    Y que tengo el manifesto corregido del reto "03-nodeport-fuera-rango" en "$FIX_BASE"
    Y que creo una copia temporal del manifesto en "$MUT_SCRATCH/03-nodeport-fuera-rango.yaml"
    Y que reemplazo en el manifesto temporal "nodePort: 30080" con "nodePort: 29999"
    Cuando intento aplicar el manifesto mutante en el namespace "kcqa-s03-r03-mutante"
    Entonces el exit code debe ser diferente de "0"
    Y el stderr debe contener "30000" O "32767" O "Invalid" O "out of range"
    Y registro el resultado como mutante para "03-nodeport-fuera-rango" con estado "PASA"
    Finalmente borro el namespace "kcqa-s03-r03-mutante"
