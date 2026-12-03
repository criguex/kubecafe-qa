# Oráculo funcional

Vuelve a [[Home]]. Relacionado: [[pruebas-negativa-positiva-mutante]], [[trazabilidad-y-evidencia]], [[validador-26-bugs]].

## La idea

Un **oráculo** es la fuente contra la que se compara un resultado para decidir si una prueba pasó o falló. En este proyecto, el oráculo nunca es "lo que dice un regex" o "lo que dice un bot calificador": es **el comportamiento real** del sistema.

> Pregunta que guió toda la caza de bugs del validador: el bot dice OK o FAIL por cada reto. ¿Ese veredicto coincide con lo que pasa de verdad cuando el archivo corre en Docker o en Kubernetes?

El oráculo funcional concreto, según el sistema:

- **Docker:** ¿el contenedor sigue `Running`? ¿`id -u` es distinto de 0? ¿`curl` devuelve 200? ¿el `.env` aparece dentro de la imagen?
- **Kubernetes:** ¿`kubectl describe pod` muestra `Running`/`Ready`? ¿`kubectl get endpoints` tiene IPs? ¿`kubectl auth can-i` responde `yes`? ¿el PVC quedó `Bound`? ¿el `HTTPRoute` tiene `status.parents` no vacío?

Nunca: "¿el texto del archivo contiene esta palabra?".

## Por qué hace falta (el ejemplo que lo motivó)

En la semana 00, reto 02, se descubrió que el validador oficial del curso (`CHALLENGE_VALIDATORS['semana-00']`) no solo revisa el Dockerfile: si no encuentra `ENV APP_SECRET_TOKEN` en ningún archivo, cae a un segundo camino que **lee el README.md del estudiante** y busca las palabras `APP_SECRET_TOKEN` junto con `-e`/`--env`. Se probó (en una carpeta descartable, fuera de la solución real) revertir el Dockerfile al original 100% roto dejando el README intacto, y `evaluateUserProgress` igual marcó el reto como resuelto.

El arnés QA de este proyecto no cae en esa trampa porque **corre el contenedor de verdad** en vez de leer texto — ese es, literalmente, el oráculo funcional en acción. Ver [[semana-00]].

El mismo patrón se repite, a mayor escala, en la auditoría del validador completo: de 37 mutantes diseñados contra el bot, el oráculo real (Docker 29 y Kind v1.34, confirmado midiendo estado del contenedor, `id -u`, `curl`, `kubectl get/describe`, Endpoints, reinicios, motivo de terminación, fase del PVC) reveló que el bot se equivocaba en 26 de los 37 casos. Detalle completo en [[validador-26-bugs]].

## Ejemplo de "el oráculo correcto no es el que parece obvio" — HTTPRoute (semana 03)

Un `curl` al Gateway devuelve `404` **tanto** si no hay ninguna ruta adjunta (cuerpo vacío) **como** si la ruta sí llega al backend pero el backend no tiene ese path (cuerpo con la página de error real de nginx). El código HTTP crudo no es un oráculo confiable aquí. La señal confiable es el objeto `status.parents[].conditions` (`Accepted`, `ResolvedRefs`) de la propia API de Gateway — eso sí distingue sin ambigüedad si el `parentRef` resolvió o no. Ver [[semana-03]].

## Ejemplo de "cuando el oráculo mismo está degradado, no se reporta un veredicto" — semana 02

La corrida automatizada del arnés de la semana 02 coincidió con un incidente de infraestructura (Cilium caído, namespaces en `Terminating`). Esa corrida dio fallos espurios: **no se publicó como veredicto**. En vez de reportar "falló", se esperó a recuperar el oráculo (el clúster sano) y se reverificaron los 4 retos en vivo, uno por uno, antes de dar un resultado. Ver [[semana-02]].

El mismo cuidado aplica a nuestras propias pruebas: cuando por fin corrió completa la semana 02 (2 de diciembre en la noche), el mutante del reto 02 salió en FALLA aunque su log mostraba que el mutante había muerto (0/3 disponibles, `ErrImagePull`). La falla era del oráculo, no del sujeto: la lógica de ese caso estaba invertida en `qa/semana-02/run.sh`. Se corrigió, se repitió la corrida (17 PASA) y las dos corridas quedan como evidencia.

## Rendimiento del oráculo mismo: sin ReDoS

Antes de confiar en los regex del validador como parte del problema (no como oráculo), se les sometió a una prueba de performance (`qa/validador/redos.cjs`): entradas adversarias crecientes hasta ~1MB, buscando backtracking catastrófico. No se encontró ReDoS explotable; el peor caso (`04-volumen-mountpath-roto`) llega a ~100ms solo con un archivo sintético de miles de nombres idénticos. Se documenta como nota de rendimiento, no como defecto.
