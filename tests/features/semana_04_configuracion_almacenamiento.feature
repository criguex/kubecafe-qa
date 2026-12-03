# language: es
@semana_04
Característica: Semana 04, ConfigMaps, Secrets y Storage: cada reto se prueba tres veces
  Una prueba solo sirve si falla cuando debe. Por eso cada reto corre tres casos con la misma
  pregunta: el manifiesto roto del curso tiene que fallar (negativa), mi solución tiene que
  pasar (positiva) y una copia de mi solución con el defecto puesto de nuevo tiene que volver
  a fallar (mutante). Si el mutante pasa, la prueba está ciega.

  Antecedentes:
    Dado el fork del curso con los retos de la semana 04

  @positiva
  Escenario: Chequeo estático: los 5 YAML corregidos pasan dry-run server y yamllint
    Dado los manifiestos corregidos de la semana 04
    Cuando les aplico kubectl apply --dry-run=server y yamllint
    Entonces los 5 pasan ambos chequeos

  # Reto 01: el Pod referencia la clave PRECIO_ESPRESSO, que no existe en el ConfigMap
  # (la clave real es PRECIO_TINTO) -> CreateContainerConfigError.

  @negativa
  Escenario: Reto 01 negativa: la clave inexistente del ConfigMap deja el Pod sin arrancar
    Dado el reto "01-configmap-clave-inexistente" tal como viene en el curso
    Cuando aplico el manifiesto
    Y espero 6 segundos
    Entonces el Pod "barista-reto-01" no llega a Running

  @positiva
  Escenario: Reto 01 positiva: con la clave corregida el Pod queda Running con PRECIO_CAFE=3500
    Dado el reto "01-configmap-clave-inexistente" con mi solución
    Cuando aplico el manifiesto
    Y espero a que el Pod "barista-reto-01" esté Ready (tiempo límite 60 segundos)
    Y espero 5 segundos
    Y mido el Pod "barista-reto-01"
    Y pregunto la variable de entorno "PRECIO_CAFE" dentro del Pod "barista-reto-01"
    Entonces el Pod "barista-reto-01" queda Running sin reinicios con "PRECIO_CAFE" en "3500"

  @mutante
  Escenario: Reto 01 mutante: revertir la clave a PRECIO_ESPRESSO lo vuelve a romper
    Dado el reto "01-configmap-clave-inexistente" con mi solución
    Y le reintroduzco el defecto "clave" en el manifiesto:
      | antes | despues |
      | key: PRECIO_TINTO | key: PRECIO_ESPRESSO |
    Cuando aplico el manifiesto
    Y espero 6 segundos
    Entonces el Pod "barista-reto-01" no llega a Running

  # Reto 02: el Pod referencia el Secret/clave "secreto-inexistente"/TOKEN_SECRETO, que no
  # existen (el Secret real es credenciales-kubecafe, clave API_TOKEN).

  @negativa
  Escenario: Reto 02 negativa: el Secret/clave inexistentes dejan el Pod sin arrancar
    Dado el reto "02-secret-base64-roto" tal como viene en el curso
    Cuando aplico el manifiesto
    Y espero 6 segundos
    Entonces el Pod "caja-reto-02" no llega a Running

  @positiva
  Escenario: Reto 02 positiva: con el Secret/clave corregidos el Pod queda Running con el TOKEN real
    Dado el reto "02-secret-base64-roto" con mi solución
    Cuando aplico el manifiesto
    Y espero a que el Pod "caja-reto-02" esté Ready (tiempo límite 60 segundos)
    Y espero 5 segundos
    Y mido el Pod "caja-reto-02"
    Y pregunto la variable de entorno "TOKEN" dentro del Pod "caja-reto-02"
    Entonces el Pod "caja-reto-02" queda Running sin reinicios con "TOKEN" en "kubecafe-super-token-2026"

  @mutante
  Escenario: Reto 02 mutante: revertir la clave a TOKEN_SECRETO lo vuelve a romper
    Dado el reto "02-secret-base64-roto" con mi solución
    Y le reintroduzco el defecto "clave" en el manifiesto:
      | antes | despues |
      | key: API_TOKEN | key: TOKEN_SECRETO |
    Cuando aplico el manifiesto
    Y espero 6 segundos
    Entonces el Pod "caja-reto-02" no llega a Running

  # Reto 03: el PVC pide la StorageClass inexistente "ssd-ultra-inexistente" y 50Gi contra un
  # PV estático de 1Gi. El PV es un recurso de CLUSTER (no de namespace): se limpia a mano
  # antes de cada fase para que no quede "Released" por una PVC de la fase anterior.

  @negativa
  Escenario: Reto 03 negativa: StorageClass inexistente y tamaño que no cabe deja el PVC Pending
    Dado el PV de cluster "bodega-reto-03-pv" recién limpiado
    Y el reto "03-pvc-pendiente-storageclass" tal como viene en el curso
    Cuando aplico el manifiesto
    Y espero 8 segundos
    Entonces el PVC "bodega-reto-03-pvc" no llega a Bound

  @positiva
  Escenario: Reto 03 positiva: con StorageClass y tamaño corregidos el PVC llega a Bound
    Dado el PV de cluster "bodega-reto-03-pv" recién limpiado
    Y el reto "03-pvc-pendiente-storageclass" con mi solución
    Cuando aplico el manifiesto
    Y espero 8 segundos
    Entonces el PVC "bodega-reto-03-pvc" llega a Bound

  @mutante
  Escenario: Reto 03 mutante: revertir la StorageClass del PVC lo vuelve a dejar Pending
    Dado el PV de cluster "bodega-reto-03-pv" recién limpiado
    Y el reto "03-pvc-pendiente-storageclass" con mi solución
    Y le reintroduzco el defecto "storageclass" en el manifiesto tras el marcador "name: bodega-reto-03-pvc":
      | antes | despues |
      | storageClassName: manual | storageClassName: ssd-ultra-inexistente |
    Cuando aplico el manifiesto
    Y espero 8 segundos
    Entonces el PVC "bodega-reto-03-pvc" no llega a Bound

  # Reto 04: volumeMounts[0].name no coincide con volumes[0].name; el API Server rechaza el
  # Pod completo (fallo de validación de esquema, no un CrashLoop).

  @negativa
  Escenario: Reto 04 negativa: el nombre del volumeMount que no coincide rechaza el Pod
    Dado el reto "04-volumen-mountpath-roto" tal como viene en el curso
    Cuando aplico el manifiesto
    Entonces el API server rechaza el manifiesto

  @positiva
  Escenario: Reto 04 positiva: con el nombre corregido el Pod es aceptado y queda Running
    Dado el reto "04-volumen-mountpath-roto" con mi solución
    Cuando aplico el manifiesto
    Y espero a que el Pod "pod-volumen-reto-04" esté Ready (tiempo límite 60 segundos)
    Y espero 5 segundos
    Y mido el Pod "pod-volumen-reto-04"
    Entonces el Pod "pod-volumen-reto-04" es aceptado y queda Running sin reinicios

  @mutante
  Escenario: Reto 04 mutante: revertir el nombre del volumeMount lo vuelve a romper
    Dado el reto "04-volumen-mountpath-roto" con mi solución
    Y le reintroduzco el defecto "volumemount" en el manifiesto:
      | antes | despues |
      | - name: volumen-bodega | - name: datos-kubecafe |
    Cuando aplico el manifiesto
    Entonces el API server rechaza el manifiesto

  # Reto 05: el volumen configMap pide la clave "menu.html", que no existe (la clave real es
  # pagina.html) -> ContainerCreating indefinido.

  @negativa
  Escenario: Reto 05 negativa: la clave inexistente del volumen deja el Pod sin arrancar
    Dado el reto "05-configmap-volumen-roto" tal como viene en el curso
    Cuando aplico el manifiesto
    Y espero 10 segundos
    Entonces el Pod "web-reto-05" no llega a Running

  @positiva
  Escenario: Reto 05 positiva: con la clave corregida el Pod sirve pagina.html por HTTP
    Dado el reto "05-configmap-volumen-roto" con mi solución
    Cuando aplico el manifiesto
    Y espero a que el Pod "web-reto-05" esté Ready (tiempo límite 60 segundos)
    Y espero 5 segundos
    Y mido el Pod "web-reto-05"
    Y pregunto el contenido de "/usr/share/nginx/html/index.html" dentro del Pod "web-reto-05"
    Y arranco un Pod cliente curl y pido http://<podIP-de-"web-reto-05">/
    Entonces el Pod "web-reto-05" queda Running sin reinicios, responde 200 y "/usr/share/nginx/html/index.html" contiene "KubeCafé"

  @mutante
  Escenario: Reto 05 mutante: revertir la clave a menu.html lo vuelve a romper
    Dado el reto "05-configmap-volumen-roto" con mi solución
    Y le reintroduzco el defecto "key" en el manifiesto:
      | antes | despues |
      | - key: pagina.html | - key: menu.html |
    Cuando aplico el manifiesto
    Y espero 10 segundos
    Entonces el Pod "web-reto-05" no llega a Running
