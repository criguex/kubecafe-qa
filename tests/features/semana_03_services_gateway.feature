# language: es
@semana_03
Característica: Semana 03, Services, CoreDNS y Gateway API: cada reto se prueba tres veces
  Una prueba solo sirve si falla cuando debe. Por eso cada reto corre tres casos con la misma
  pregunta: el manifiesto roto del curso tiene que fallar (negativa), mi solución tiene que
  pasar (positiva) y una copia de mi solución con el defecto puesto de nuevo tiene que volver
  a fallar (mutante). Si el mutante pasa, la prueba está ciega. El reto 04 necesita Cilium +
  Gateway API: sus escenarios llevan @requiere_gateway y corren en el job gateway de CI (setup-lab.sh del curso).

  Antecedentes:
    Dado el fork del curso con los retos de la semana 03

  @positiva
  Escenario: Chequeo estático (retos 01-03): los YAML corregidos pasan dry-run server y yamllint
    Dado los manifiestos corregidos de la semana 03
    Cuando les aplico kubectl apply --dry-run=server y yamllint a los archivos "0[1-3]-*.yaml"
    Entonces los 3 pasan ambos chequeos

  @positiva @requiere_gateway
  Escenario: Chequeo estático (reto 04, HTTPRoute): el YAML corregido pasa dry-run server y yamllint
    Dado los manifiestos corregidos de la semana 03
    Cuando les aplico kubectl apply --dry-run=server y yamllint a los archivos "04-*.yaml"
    Entonces el archivo pasa ambos chequeos

  # Reto 01: el selector del Service no coincide con la etiqueta real del Pod (Endpoints <none>).

  @negativa
  Escenario: Reto 01 negativa: el selector equivocado deja los Endpoints vacíos
    Dado el reto "01-service-selector-roto" tal como viene en el curso
    Cuando aplico el manifiesto
    Y espero 5 segundos
    Entonces los Endpoints de "barra-svc" están vacíos

  @positiva
  Escenario: Reto 01 positiva: con el selector corregido hay Endpoints y el Service responde 200
    Dado el reto "01-service-selector-roto" con mi solución
    Cuando aplico el manifiesto
    Y espero el rollout de "kubecafe-barra" con tiempo límite 60 segundos
    Y espero 5 segundos
    Y arranco un Pod cliente curl
    Entonces el Service "barra-svc" tiene Endpoints y responde 200 por HTTP

  @mutante
  Escenario: Reto 01 mutante: revertir el selector del Service lo vuelve a romper
    Dado el reto "01-service-selector-roto" con mi solución
    Y le reintroduzco el defecto "selector" en el manifiesto tras el marcador "name: barra-svc":
      | antes | despues |
      | app: kubecafe-barra | app: barra-equivocada |
    Cuando aplico el manifiesto
    Y espero 5 segundos
    Entonces los Endpoints de "barra-svc" están vacíos

  # Reto 02: el targetPort del Service no coincide con el containerPort real.

  @negativa
  Escenario: Reto 02 negativa: el targetPort equivocado deja el Service sin respuesta
    Dado el reto "02-service-targetport-incorrecto" tal como viene en el curso
    Cuando aplico el manifiesto
    Y espero el rollout de "kubecafe-caja" con tiempo límite 60 segundos
    Y espero 5 segundos
    Y arranco un Pod cliente curl
    Entonces el Service "caja-svc" no responde 200 por HTTP

  @positiva
  Escenario: Reto 02 positiva: con el targetPort corregido el Service responde 200
    Dado el reto "02-service-targetport-incorrecto" con mi solución
    Cuando aplico el manifiesto
    Y espero el rollout de "kubecafe-caja" con tiempo límite 60 segundos
    Y espero 5 segundos
    Y arranco un Pod cliente curl
    Entonces el Service "caja-svc" responde 200 por HTTP

  @mutante
  Escenario: Reto 02 mutante: revertir el targetPort lo vuelve a romper
    Dado el reto "02-service-targetport-incorrecto" con mi solución
    Y le reintroduzco el defecto "targetport" en el manifiesto:
      | antes | despues |
      | targetPort: 80 | targetPort: 9090 |
    Cuando aplico el manifiesto
    Y espero el rollout de "kubecafe-caja" con tiempo límite 60 segundos
    Y espero 5 segundos
    Y arranco un Pod cliente curl
    Entonces el Service "caja-svc" no responde 200 por HTTP

  # Reto 03: el nodePort está fuera del rango 30000-32767; el API Server rechaza el Service.
  # El archivo del reto solo trae el Service: el arnés agrega un Deployment propio
  # (kcqa-menu-backend) solo para poder medir una respuesta real por ese NodePort.

  @negativa
  Escenario: Reto 03 negativa: el nodePort fuera de rango rechaza el Service
    Dado el reto "03-nodeport-fuera-de-rango" tal como viene en el curso
    Cuando aplico el manifiesto
    Entonces el API server rechaza el manifiesto

  @positiva
  Escenario: Reto 03 positiva: con el nodePort corregido el Service responde 200 en un worker
    Dado el reto "03-nodeport-fuera-de-rango" con mi solución
    Cuando despliego el backend del arnés para el NodePort
    Y aplico el manifiesto
    Y espero 5 segundos
    Y arranco un Pod cliente curl
    Entonces el Service "vitrina-svc" tiene un nodePort válido y responde 200 en "kubecafe-worker"

  @mutante
  Escenario: Reto 03 mutante: revertir el nodePort lo vuelve a romper
    Dado el reto "03-nodeport-fuera-de-rango" con mi solución
    Y le reintroduzco el defecto "nodeport" en el manifiesto:
      | antes | despues |
      | nodePort: 30090 | nodePort: 8080 |
    Cuando aplico el manifiesto
    Entonces el API server rechaza el manifiesto

  # Reto 04: el HTTPRoute apunta a un Gateway inexistente ('gateway-fantasma'). Necesita
  # Cilium + Gateway API: en CI los corre el job gateway, que arma el clúster con setup-lab.sh del curso.

  @negativa @requiere_gateway
  Escenario: Reto 04 negativa: el parentRef a un Gateway inexistente nunca enlaza el HTTPRoute
    Dado el reto "04-httproute-parentref-roto" tal como viene en el curso
    Y el Gateway kubecafe-gateway y el backend cocina-svc ya están desplegados
    Cuando aplico el manifiesto
    Y espero 6 segundos
    Entonces el HTTPRoute "kubecafe-api-route" no tiene status.parents

  @positiva @requiere_gateway
  Escenario: Reto 04 positiva: con el parentRef corregido el HTTPRoute enlaza (Accepted y ResolvedRefs en True)
    Dado el reto "04-httproute-parentref-roto" con mi solución
    Y el Gateway kubecafe-gateway y el backend cocina-svc ya están desplegados
    Cuando reemplazo el HTTPRoute "kubecafe-api-route" por el manifiesto
    Y espero 6 segundos
    Entonces el HTTPRoute "kubecafe-api-route" está Accepted y ResolvedRefs en True

  @mutante @requiere_gateway
  Escenario: Reto 04 mutante: revertir el parentRef al Gateway inexistente lo vuelve a desenlazar
    Dado el reto "04-httproute-parentref-roto" con mi solución
    Y el Gateway kubecafe-gateway y el backend cocina-svc ya están desplegados
    Y le reintroduzco el defecto "parentref" en el manifiesto:
      | antes | despues |
      | - name: kubecafe-gateway | - name: gateway-fantasma |
    Cuando reemplazo el HTTPRoute "kubecafe-api-route" por el manifiesto
    Y espero 6 segundos
    Entonces el HTTPRoute "kubecafe-api-route" no tiene status.parents
