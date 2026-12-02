# Hallazgos - Semana 01 (Arquitectura de Kubernetes y Pods) - criguex

Para cada reto: sintoma observado, como se diagnostico (comando + salida clave, capturada en
una corrida real contra el cluster Kind `kubecafe`), causa raiz, arreglo aplicado y la leccion.
Evidencia completa en `evidencias/semana-01/<timestamp>/` y `docs/semana-01/matriz-trazabilidad.md`.

## Reto 01 - pod-con-errores (dos fallos independientes, uno tapaba al otro)

- **Sintoma esperado por el README:** `ImagePullBackOff`/`ErrImagePull`.
- **Sintoma real observado:** el Pod **nunca se crea**. `kubectl apply -f
  01-pod-con-errores.yaml` sobre el original es rechazado de inmediato por el API server:
  `The Pod "reto-01-imagen" is invalid: spec.containers[0].ports[0].containerPort: Invalid
  value: 80809: must be between 1 and 65535, inclusive`. `kubectl get pod reto-01-imagen`
  despues de eso da `No resources found`.
- **Diagnostico:** `kubectl apply --dry-run=server -f 01-pod-con-errores.yaml` reproduce el
  mismo rechazo sin necesidad de aplicar nada real. Solo dejando el puerto corregido
  (`containerPort: 80`) y la imagen todavia rota, el Pod si se crea y entonces aparece el
  sintoma que describe el README: `kubectl describe pod` -> Events: `Failed to pull image
  "nginx:version-fantasma-999": ... not found` y luego `Error: ImagePullBackOff`.
- **Causa raiz (dos fallos independientes):**
  1. `containerPort: 80809` esta fuera del rango valido de un puerto (1-65535). El API server
     lo valida ANTES de intentar crear el Pod, asi que mientras este campo estuviera roto, el
     fallo de imagen quedaba enmascarado (el Pod nunca llegaba a existir).
  2. `image: nginx:version-fantasma-999` es un tag que no existe en Docker Hub.
- **Arreglo:** `containerPort: 80` + `image: nginx:alpine`.
- **Leccion:** el API server valida la estructura y los rangos de los campos antes de
  intentar programar o correr nada. Un Pod con varios defectos puede mostrar un sintoma muy
  distinto al que se espera si uno de los defectos bloquea la creacion misma del objeto; hay
  que corregir de a uno y volver a probar para no confundir "no hay Pod" con "el Pod fallo".

## Reto 02 - pod-crashloop (typo en el comando)

- **Sintoma:** `kubectl get pods` muestra `CrashLoopBackOff` con `RESTARTS` subiendo.
- **Diagnostico:** `kubectl logs reto-02-crash` imprime `sh: line 0: echho: not found`.
- **Causa raiz:** `command: ["sh", "-c", "echho '...' && sleep 3600"]` tiene un typo:
  `echho` no es un binario ni un builtin de `sh` en busybox.
- **Arreglo:** `echo` en vez de `echho`.
- **Leccion:** cuando un contenedor arranca pero el proceso principal termina con error,
  `kubectl describe pod` no alcanza a explicar el porque (solo dice que hubo un reinicio);
  hay que leer `kubectl logs` para ver la salida real del proceso que fallo.

## Reto 03 - pod-pendiente-infinito (recursos imposibles para el cluster real)

- **Sintoma:** el Pod se crea pero queda en `Pending` para siempre.
- **Diagnostico:** `kubectl describe pod reto-03-exigente` -> Events: `0/3 nodes are
  available: 1 node(s) had untolerated taint {node-role.kubernetes.io/control-plane: }, 2
  Insufficient cpu, 2 Insufficient memory`. Es decir: el Scheduler descarta primero el
  control-plane por su taint, y luego revisa los 2 workers reales (`kubecafe-worker`,
  `kubecafe-worker2`), que no alcanzan lo pedido. `kubectl get nodes -o jsonpath` sobre
  `.status.allocatable` confirma que cada worker tiene **12 cpu / ~39Gi de memoria**
  asignables, muy por debajo de los `cpu: "64"` / `memory: "500Gi"` solicitados.
- **Causa raiz:** `resources.requests` pide muchisimo mas de lo que CUALQUIER nodo del
  cluster puede ofrecer (ni sumando los 2 workers se llega a 64 cpu).
- **Arreglo:** `cpu: "250m"` / `memory: "128Mi"`, valores realistas para los workers reales.
- **Leccion:** `Pending` casi siempre significa "el Scheduler no encontro un nodo que cumpla
  los requisitos"; los tres sospechosos clasicos son taints/tolerations, nodeSelector/
  affinity y recursos (`requests` de cpu/memoria). El mensaje de `Events` dice exactamente
  cual de los tres fue, y contra cuantos nodos se evaluo cada motivo.

## Reto 04 - pod-yaml-molesto (apiVersion + 2 campos mal escritos)

- **Sintoma:** `kubectl apply` rechaza el archivo de inmediato, sin llegar siquiera a crear
  el objeto.
- **Diagnostico (incremental, corrigiendo un campo a la vez):**
  1. Original completo: `no matches for kind "Pod" in version "v2"`.
  2. Con `apiVersion: v1` ya corregido (y `imaeg`/`port` todavia rotos): `strict decoding
     error: unknown field "spec.containers[0].imaeg", unknown field
     "spec.containers[0].ports[0].port"`.
  3. Con `image` tambien corregido (y `port` todavia roto): `strict decoding error: unknown
     field "spec.containers[0].ports[0].port"`.
- **Causa raiz (tres fallos independientes):**
  1. `apiVersion: v2` no existe para `kind: Pod` (el grupo "core" correcto es `v1`).
  2. `imaeg` es un typo de `image`.
  3. `port` no es un campo de un contenedor (ese nombre es el de `Service`); el campo
     correcto es `containerPort`.
- **Arreglo:** `apiVersion: v1`, `image: nginx:alpine`, `containerPort: 80`.
- **Leccion:** `kubectl` valida el YAML en modo estricto (`strict decoding`): un campo que no
  existe en el esquema del recurso se rechaza de inmediato con el nombre exacto del campo
  (no es necesario adivinar); corregir un error a la vez con `--dry-run=server` permite ver
  el siguiente error sin arriesgar nada en el cluster real.

## Nota general

En los 4 retos la prueba `negativa` confirmo que el ORIGINAL no cumple el comportamiento
esperado (en los retos 01 y 04 eso significa que `kubectl apply` ni siquiera crea el objeto;
en los retos 02 y 03 significa que el Pod se crea pero no llega a `Running` estable), la
prueba `positiva` confirmo que la copia corregida de criguex si cumple (`Running` estable, 0
reinicios, verificado en dos mediciones separadas por al menos 15-20s), y los 9 mutantes (2
en el reto 01, 1 en el reto 02, 2 en el reto 03, 3 en el reto 04 - uno por cada defecto
independiente identificado) quedaron todos MUERTOS (detectados) al reintroducir exactamente
el defecto original en una copia temporal. Detalle completo con comandos y rutas de evidencia
en `docs/semana-01/matriz-trazabilidad.md` y `evidencias/semana-01/<timestamp>/`.
