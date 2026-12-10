# language: es
@semana_pf
Característica: Proyecto Final, KubeCafé Express: los seis chequeos de la Misión 4 se prueban con casos positivos, negativos y mutantes
  El chart real del curso (proyecto-final/chart/kubecafe-express) se instala con Helm en un Kind con Cilium,
  con las tres imágenes de la app construidas en el mismo job y cargadas con kind load, sin Harbor. Cada
  escenario corre en su propio namespace con Pod Security Standards restricted. Una prueba solo sirve si falla
  cuando debe: cada mutante es una copia del chart con un defecto puesto, y el oráculo tiene que detectarlo.
  Los mutantes que sobreviven a un oráculo no se ocultan: están en docs/proyecto-final/TRIAGE.md.

  Antecedentes:
    Dado el chart del Proyecto Final del curso y sus imágenes cargadas en el clúster

  # Reto 01: helm test.

  @positiva
  Escenario: Reto 01 positiva: helm test pasa sobre el Release recién instalado
    Dado el Proyecto Final "01-helm-test" en un namespace con PSS restricted
    Cuando lo instalo con helm esperando hasta 300 segundos
    Entonces la instalación termina bien
    Cuando corro helm test
    Entonces helm test termina bien

  @negativa
  Escenario: Reto 01 negativa: sin la Caja helm test falla
    Dado el Proyecto Final "01-helm-test" en un namespace con PSS restricted
    Cuando lo instalo con helm esperando hasta 300 segundos
    Y escalo la Caja a 0 réplicas
    Y corro helm test
    Entonces helm test falla

  @mutante
  Escenario: Reto 01 mutante: sin allow-caja-to-db la Caja no llega a la base y el Release no queda Ready
    Dado el Proyecto Final "01-helm-test" en un namespace con PSS restricted
    Y le reintroduzco al chart el defecto "sin-allow-caja-to-db"
    Cuando lo instalo con helm esperando hasta 90 segundos
    Entonces la instalación no llega a Ready
    Y la Caja no tiene réplicas listas

  # Reto 02: hora pico con Baristas de 1 a 3 sin pedidos duplicados (FOR UPDATE SKIP LOCKED).

  @positiva
  Escenario: Reto 02 positiva: en hora pico con Baristas de 1 a 3 ningún pedido se duplica
    Dado el Proyecto Final "02-hora-pico" en un namespace con PSS restricted
    Cuando lo instalo con helm esperando hasta 300 segundos
    Y levanto el Pod "cliente" con la imagen "curlimages/curl:8.10.1" y las etiquetas "app=kubecafe-test,release=kubecafe"
    Y pulso Hora Pico 2 veces desde el Pod "cliente"
    Y escalo los Baristas de 1 a 3 y espero a que terminen los 10 pedidos desde "cliente"
    Entonces los 10 pedidos quedan listos y cada uno lo prepara un solo Barista
    Y lo prepararon al menos 2 Baristas distintos

  # Reto 03: persistencia tras borrar bodega-db-0.

  @positiva
  Escenario: Reto 03 positiva: borrar bodega-db-0 no pierde el pedido y el PVC sigue Bound
    Dado el Proyecto Final "03-persistencia" en un namespace con PSS restricted
    Cuando lo instalo con helm esperando hasta 300 segundos
    Y levanto el Pod "cliente" con la imagen "curlimages/curl:8.10.1" y las etiquetas "app=kubecafe-test,release=kubecafe"
    Y hago un pedido a nombre de "kcqa-persistencia" desde el Pod "cliente"
    Y borro el Pod "kubecafe-bodega-db-0" y espero a que vuelva
    Entonces el pedido de "kcqa-persistencia" sigue en el tablero
    Y el PVC "pgdata-kubecafe-bodega-db-0" está Bound

  @mutante
  Escenario: Reto 03 mutante: sin PVC (emptyDir) borrar bodega-db-0 pierde el pedido
    Dado el Proyecto Final "03-persistencia" en un namespace con PSS restricted
    Y le reintroduzco al chart el defecto "sin-pvc"
    Cuando lo instalo con helm esperando hasta 300 segundos
    Y levanto el Pod "cliente" con la imagen "curlimages/curl:8.10.1" y las etiquetas "app=kubecafe-test,release=kubecafe"
    Y hago un pedido a nombre de "kcqa-persistencia" desde el Pod "cliente"
    Y borro el Pod "kubecafe-bodega-db-0" y espero a que vuelva
    Entonces el pedido de "kcqa-persistencia" ya no está en el tablero
    Y no existe el PVC "pgdata-kubecafe-bodega-db-0"

  # Reto 04: Zero Trust, un intruso no llega a PostgreSQL ni a un Pod sin política propia.

  @positiva
  Escenario: Reto 04 positiva: un Pod con las etiquetas de la Caja sí llega a PostgreSQL (control del oráculo)
    Dado el Proyecto Final "04-intruso-db" en un namespace con PSS restricted
    Cuando lo instalo con helm esperando hasta 300 segundos
    Y levanto el Pod "caja-simulada" con la imagen "busybox:1.36" y las etiquetas "app=kubecafe-caja,release=kubecafe"
    Y intento conectarme desde "caja-simulada" a "kubecafe-bodega-db:5432" por TCP
    Entonces la conexión TCP se abre

  @negativa
  Escenario: Reto 04 negativa: un Pod intruso a :5432 expira por timeout
    Dado el Proyecto Final "04-intruso-db" en un namespace con PSS restricted
    Cuando lo instalo con helm esperando hasta 300 segundos
    Y levanto el Pod "intruso" con la imagen "busybox:1.36" y las etiquetas "app=intruso"
    Y intento conectarme desde "intruso" a "kubecafe-bodega-db:5432" por TCP
    Entonces la conexión TCP expira sin abrirse

  @negativa
  Escenario: Reto 04 negativa: desde otro namespace no se alcanza un Pod sin política propia
    Dado el Proyecto Final "04-intruso-db" en un namespace con PSS restricted
    Cuando lo instalo con helm esperando hasta 300 segundos
    Y levanto el Pod "victima" que escucha en el puerto 8080 con las etiquetas "app=kubecafe-barista,release=kubecafe"
    Y creo un namespace externo sin políticas con el Pod "sonda"
    Y intento conectarme desde el namespace externo con "sonda" al Pod "victima"
    Entonces la conexión TCP expira sin abrirse

  @mutante
  Escenario: Reto 04 mutante: sin default-deny desde otro namespace sí se alcanza el Pod sin política propia
    Dado el Proyecto Final "04-intruso-db" en un namespace con PSS restricted
    Y le reintroduzco al chart el defecto "sin-default-deny"
    Cuando lo instalo con helm esperando hasta 300 segundos
    Y levanto el Pod "victima" que escucha en el puerto 8080 con las etiquetas "app=kubecafe-barista,release=kubecafe"
    Y creo un namespace externo sin políticas con el Pod "sonda"
    Y intento conectarme desde el namespace externo con "sonda" al Pod "victima"
    Entonces la conexión TCP se abre

  @mutante @sobreviviente
  Escenario: Reto 04 sobreviviente: sin default-deny el oráculo de :5432 no lo detecta, allow-caja-to-db-only sigue protegiendo la base
    Dado el Proyecto Final "04-intruso-db" en un namespace con PSS restricted
    Y le reintroduzco al chart el defecto "sin-default-deny"
    Cuando lo instalo con helm esperando hasta 300 segundos
    Y levanto el Pod "intruso" con la imagen "busybox:1.36" y las etiquetas "app=intruso"
    Y intento conectarme desde "intruso" a "kubecafe-bodega-db:5432" por TCP
    Entonces la conexión TCP expira sin abrirse

  # Reto 05: el Mostrador bloquea /api/internal/ con 403.

  @negativa
  Escenario: Reto 05 negativa: POST a /api/internal/claim por el Mostrador responde 403
    Dado el Proyecto Final "05-403-interno" en un namespace con PSS restricted
    Cuando lo instalo con helm esperando hasta 300 segundos
    Y levanto el Pod "cliente" con la imagen "curlimages/curl:8.10.1" y las etiquetas "app=kubecafe-test,release=kubecafe"
    Y llamo con POST a "http://kubecafe-mostrador/api/internal/claim" desde el Pod "cliente"
    Entonces el Mostrador responde HTTP 403

  @positiva
  Escenario: Reto 05 positiva: el resto de /api/ sigue pasando por el Mostrador (POST /api/rush responde 201)
    Dado el Proyecto Final "05-403-interno" en un namespace con PSS restricted
    Cuando lo instalo con helm esperando hasta 300 segundos
    Y levanto el Pod "cliente" con la imagen "curlimages/curl:8.10.1" y las etiquetas "app=kubecafe-test,release=kubecafe"
    Y llamo con POST a "http://kubecafe-mostrador/api/rush" desde el Pod "cliente"
    Entonces el Mostrador responde HTTP 201

  # Reto 06: Pod Security Standards restricted.

  @negativa
  Escenario: Reto 06 negativa: PSS restricted rechaza un Pod privilegiado y root
    Dado el Proyecto Final "06-pss-restricted" en un namespace con PSS restricted
    Cuando intento crear un Pod privilegiado y root
    Entonces el API Server lo rechaza por Pod Security

  @positiva
  Escenario: Reto 06 positiva: bajo restricted el Release se instala completo y ningún Pod corre como root
    Dado el Proyecto Final "06-pss-restricted" en un namespace con PSS restricted
    Cuando lo instalo con helm esperando hasta 300 segundos
    Entonces la instalación termina bien
    Y ningún Pod del Release corre con UID 0

  @mutante
  Escenario: Reto 06 mutante: con la Caja como UID 0 PSS restricted la rechaza y el Release no queda Ready
    Dado el Proyecto Final "06-pss-restricted" en un namespace con PSS restricted
    Y le reintroduzco al chart el defecto "caja-como-root"
    Cuando lo instalo con helm esperando hasta 90 segundos
    Entonces la instalación no llega a Ready
    Y la Caja no tiene réplicas listas
