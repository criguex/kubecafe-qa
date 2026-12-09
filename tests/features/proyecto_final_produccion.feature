# language: es
@semana_pfp
Característica: Proyecto Final, bonus Producción: HPA, Prometheus y Gateway API se prueban con casos positivos y mutantes
  Mismo chart real del curso, en un Kind con Cilium armado por setup-lab.sh (Gateway API, LoadBalancer y
  metrics-server), con kube-prometheus-stack instalado con los flags de proyecto-final/observability/install-monitoring.md.
  Cada mutante apaga justo lo que su escenario mide: hpa.enabled=false, el ServiceMonitor deshabilitado y un
  parentRef roto al Gateway.

  Antecedentes:
    Dado el chart del Proyecto Final del curso y sus imágenes cargadas en el clúster

  @positiva
  Escenario: Reto 07 positiva: con el HPA activo y carga de CPU el Barista escala
    Dado el Proyecto Final "07-hpa" en un namespace con PSS restricted
    Cuando lo instalo con helm con los valores "hpa.enabled=true" esperando hasta 300 segundos
    Y genero carga de CPU en los Baristas y espero a que el HPA reaccione
    Entonces el Barista escala a más de 1 réplica y existe el HPA

  @mutante
  Escenario: Reto 07 mutante: con hpa.enabled=false la misma carga no escala al Barista
    Dado el Proyecto Final "07-hpa" en un namespace con PSS restricted
    Cuando lo instalo con helm con los valores "hpa.enabled=false" esperando hasta 300 segundos
    Y genero carga de CPU en los Baristas y espero a que el HPA reaccione
    Entonces el Barista sigue en 1 réplica y no existe el HPA

  @positiva
  Escenario: Reto 08 positiva: con el ServiceMonitor activo el target kubecafe-caja-monitor está UP en Prometheus
    Dado el Proyecto Final "08-servicemonitor" en un namespace con PSS restricted
    Cuando lo instalo con helm con los valores "monitoring.serviceMonitor.enabled=true,monitoring.serviceMonitor.interval=15s" esperando hasta 300 segundos
    Entonces Prometheus muestra el target de la Caja en UP

  @mutante
  Escenario: Reto 08 mutante: con el ServiceMonitor deshabilitado Prometheus no tiene el target
    Dado el Proyecto Final "08-servicemonitor" en un namespace con PSS restricted
    Cuando lo instalo con helm con los valores "monitoring.serviceMonitor.enabled=false" esperando hasta 300 segundos
    Entonces Prometheus no tiene ningún target de la Caja

  @positiva
  Escenario: Reto 09 positiva: el HTTPRoute se enlaza al Gateway y la ruta responde 200
    Dado el Proyecto Final "09-gateway" en un namespace con PSS restricted
    Cuando creo el Gateway "gateway-lab" de Cilium en el namespace del Release
    Y lo instalo con helm con los valores "gateway.enabled=true,gateway.gatewayName=gateway-lab,gateway.gatewayNamespace={ns}" esperando hasta 300 segundos
    Y creo un namespace externo sin políticas con el Pod "sonda" de curl
    Entonces el HTTPRoute queda enlazado al Gateway
    Y la ruta por el Gateway responde 200

  @mutante
  Escenario: Reto 09 mutante: con un parentRef a un Gateway inexistente la ruta no se enlaza ni responde 200
    Dado el Proyecto Final "09-gateway" en un namespace con PSS restricted
    Cuando creo el Gateway "gateway-lab" de Cilium en el namespace del Release
    Y lo instalo con helm con los valores "gateway.enabled=true,gateway.gatewayName=gateway-fantasma,gateway.gatewayNamespace={ns}" esperando hasta 300 segundos
    Y creo un namespace externo sin políticas con el Pod "sonda" de curl
    Entonces el HTTPRoute no queda enlazado al Gateway
    Y la ruta por el Gateway no responde 200
