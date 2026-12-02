# Hallazgos — Semana 04 (ConfigMaps, Secrets, Volumes y PV/PVC) — criguex

Corridas de referencia: `evidencias/semana-04/20261202-150325/` y
`evidencias/semana-04/20261202-151010/` (dos corridas consecutivas de `qa/semana-04/run.sh`
tras corregir el arnés, mismo resultado: 17 PASA / 0 FALLA en ambas). Una primera corrida
anterior (`evidencias/semana-04/20261202-144417/`) quedó incompleta por el incidente de
contexto descrito al final de este documento.

## Reto 01 — `01-configmap-clave-inexistente.yaml`

- **Síntoma:** `kubectl get pod barista-reto-01` queda en `status.phase: Pending` con
  `containerStatuses[0].state.waiting.reason: CreateContainerConfigError`; el contenedor nunca
  arranca.
- **Diagnóstico:** `kubectl describe pod barista-reto-01` → Events: `Error: configmap
  "menu-precios-cfg" key "PRECIO_ESPRESSO" not found`. `kubectl get cm menu-precios-cfg -o
  yaml` muestra que las claves reales son `PRECIO_TINTO` y `MONEDA`.
- **Causa raíz:** `configMapKeyRef.key: PRECIO_ESPRESSO` no existe en el ConfigMap
  `menu-precios-cfg`.
- **Arreglo:** cambiar la clave a `PRECIO_TINTO` (una de las dos claves reales).
- **Lección:** a diferencia de un Secret/ConfigMap inexistente (que también produce
  `CreateContainerConfigError`), aquí el *objeto* existe y el Pod lo referencia
  correctamente; solo una *clave dentro de el* está mal escrita. `kubectl describe pod`
  distingue el mensaje exacto (`key "X" not found` vs. `configmap "Y" not found`), y conviene
  mirar siempre el ConfigMap real (`kubectl get cm -o yaml`) antes de asumir cuál es la clave
  correcta.
- **Equivalente en producción:** un refactor que renombra una variable de configuración (por
  ejemplo de `PRECIO_ESPRESSO` a `PRECIO_TINTO` en un cambio de catálogo) sin actualizar todos
  los Deployments que la consumen deja ese Pod en `CreateContainerConfigError` indefinido: no
  hay CrashLoop, no hay reintentos con backoff, simplemente el contenedor nunca se crea.

## Reto 02 — `02-secret-base64-roto.yaml`

- **Síntoma:** `kubectl get pod caja-reto-02` queda en `Pending` /
  `CreateContainerConfigError`, igual que el reto 01 pero por un Secret.
- **Diagnóstico:** `kubectl describe pod caja-reto-02` → Events: `CreateContainerConfigError:
  secret "secreto-inexistente" not found`. `kubectl get secrets` confirma que el Secret real
  en el namespace se llama `credenciales-kubecafe` (no `secreto-inexistente`).
- **Causa raíz:** `secretKeyRef.name: secreto-inexistente` y `secretKeyRef.key:
  TOKEN_SECRETO` no existen; el Secret real es `credenciales-kubecafe` con la única clave
  `API_TOKEN`.
- **Arreglo:** apuntar `name` a `credenciales-kubecafe` y `key` a `API_TOKEN`.
- **Lección / nota sobre el nombre del reto:** el reto se llama "secret-**base64**-roto", pero
  el Secret del archivo usa `stringData` (no `data`), así que Kubernetes codifica el valor a
  base64 **del lado del servidor** al aplicar el manifiesto: no existía aquí ningún valor
  base64 inválido escrito a mano que hubiera que corregir. Se verificó en vivo que
  `kubectl get secret credenciales-kubecafe -o jsonpath='{.data.API_TOKEN}' | base64 -d`
  devuelve exactamente `kubecafe-super-token-2026`, confirmando que la codificación siempre
  fue válida. El fallo real del reto es la referencia rota (`name`/`key`), no la codificación.
  Esto NO se marca como defecto del curso (el nombre del reto es simplemente temático/
  narrativo, como "la caja pide la llave de una bóveda que no existe" del propio README), pero
  vale la pena dejarlo explícito para quien lo lea esperando depurar un problema de base64.
- **Equivalente en producción:** usar `stringData` en vez de `data` evita por completo la
  clase de bug "pegué mal el base64 a mano"; es la forma recomendada de escribir Secrets
  legibles en manifiestos sin sacrificar seguridad de codificación. El riesgo real que sí
  sobrevive (y es el que reproduce este reto) es referenciar el Secret o la clave equivocada
  desde el Pod consumidor, algo mucho más común en la práctica que un base64 corrupto.

## Reto 03 — `03-pvc-pendiente-storageclass.yaml`

- **Síntoma:** `kubectl get pvc bodega-reto-03-pvc` queda en `status.phase: Pending`
  indefinidamente; el PV estático `bodega-reto-03-pv` (1Gi, `storageClassName: manual`) nunca
  se enlaza.
- **Diagnóstico:** `kubectl describe pvc bodega-reto-03-pvc` muestra los Events del binder;
  `kubectl get storageclass` confirma que en el clúster solo existen `standard` (local-path,
  dinámica) y `manual` — `ssd-ultra-inexistente` no existe.
- **Causa raíz:** dos fallos independientes en la misma PVC: `storageClassName:
  ssd-ultra-inexistente` (ninguna StorageClass con ese nombre existe) y `requests.storage:
  50Gi` (el único PV manual disponible ofrece 1Gi). Cualquiera de los dos por sí solo ya
  bastaría para dejarla en Pending.
- **Arreglo:** `storageClassName: manual` (la misma del PV estático) y `requests.storage:
  1Gi` (cabe exacto en la capacidad del PV).
- **Lección:** el aprovisionamiento ESTÁTICO (un PV ya creado a mano) exige que
  `storageClassName`, `accessModes` y una capacidad de PVC ≤ capacidad del PV coincidan todos
  a la vez; si cualquiera de los tres no calza, el binder controller deja la PVC en Pending
  sin tocar ningún otro recurso del clúster (no hay rollback, no hay error "duro"). Como el PV
  es un recurso de CLUSTER (no vive en el namespace), hay que borrarlo explícitamente entre
  pruebas para que no quede en `Released` (ligado a una PVC que ya no existe) en vez de
  `Available`.
  **Precisión adicional verificada en vivo:** `kubectl get storageclass` en este clúster solo
  lista `standard` (local-path, dinámica); NO existe ningún objeto `StorageClass` llamado
  `manual`. Aun así, la PVC corregida (`storageClassName: manual`) sí llegó a `Bound` contra
  el PV estático. Esto es correcto y esperado: en aprovisionamiento ESTÁTICO,
  `storageClassName` es solo una cadena que el binder controller compara entre el PV y la PVC
  para decidir el enlace manual; un objeto `StorageClass` real únicamente hace falta para que
  el aprovisionamiento DINÁMICO sepa qué `provisioner` invocar. El propio Event de la PVC
  original lo confirma de forma literal: `storageclass.storage.k8s.io "ssd-ultra-inexistente"
  not found` — es decir, el controlador SÍ intenta resolver el objeto `StorageClass` nombrado
  (y falla porque no existe ninguno con ese nombre), pero para `manual` ese mismo intento de
  resolución nunca bloquea el `Bound` porque hay un PV estático disponible que ya coincide por
  nombre de clase, acceso y capacidad.
- **Equivalente en producción:** un Helm chart o Terraform module que parametriza
  `storageClassName` con un valor que cambia entre entornos (por ejemplo `gp3` en AWS vs.
  `standard` en un clúster on-prem) y se despliega sin ajustar esa variable deja el PVC
  colgado en Pending de forma silenciosa — el Pod que lo consume tampoco arranca
  (`ContainerCreating` esperando el volumen), pero el mensaje de error más claro está en el
  PVC, no en el Pod.

## Reto 04 — `04-volumen-mountpath-roto.yaml`

- **Síntoma:** el propio `kubectl apply -f 04-volumen-mountpath-roto.yaml` devuelve un error y
  termina con exit code distinto de cero; el Pod `pod-volumen-reto-04` **nunca llega a
  crearse** (`kubectl get pod` → `NotFound`).
- **Diagnóstico:** el mensaje del propio `apply` ya es la causa raíz: `The Pod
  "pod-volumen-reto-04" is invalid: spec.containers[0].volumeMounts[0].name: Not found:
  "datos-kubecafe"`.
- **Causa raíz:** `volumeMounts[0].name: datos-kubecafe` no coincide con ningún `name` de
  `spec.volumes` (el volumen real se llama `volumen-bodega`).
- **Arreglo:** usar el mismo nombre en el `volumeMount` que en `volumes` (`volumen-bodega`).
- **Lección:** a diferencia de los retos 01, 02 y 05 (que crean el Pod pero se quedan a medio
  camino: `Pending`/`ContainerCreating`), este es un fallo de **validación de esquema**: el
  API Server lo rechaza antes de persistir nada. Es el tipo de error "barato" de encontrar
  (sale en el primer `apply`, no hace falta ni `describe`) pero también el más tajante: no
  queda ningún objeto parcialmente creado que limpiar.
- **Equivalente en producción:** un refactor de un manifiesto (separar un volumen en dos, o
  renombrar uno por claridad) que no actualiza todas las referencias `volumeMounts` rompe el
  `apply` completo en CI/CD antes de llegar a ningún clúster real; es, junto con el `nodePort`
  fuera de rango de la semana 03, uno de los pocos fallos de esta serie de retos que un simple
  `kubectl apply --dry-run=server` (sin tocar el clúster) ya detecta por sí solo.

## Reto 05 — `05-configmap-volumen-roto.yaml`

- **Síntoma:** `kubectl get pod web-reto-05` queda en `ContainerCreating` indefinidamente; el
  Pod nunca llega a `Running`.
- **Diagnóstico:** `kubectl describe pod web-reto-05` → Events: `MountVolume.SetUp failed for
  volume "html-vol": references non-existent config key: menu.html`. `kubectl get cm
  menu-html-reto-05 -o yaml` muestra que la única clave real es `pagina.html`.
- **Causa raíz:** `volumes[].configMap.items[0].key: menu.html` no existe en el ConfigMap
  `menu-html-reto-05`.
- **Arreglo:** cambiar la clave del item a `pagina.html` (se conserva `path: index.html` para
  que nginx la sirva como página de inicio).
- **Lección:** cuando un volumen `configMap` usa `items` con una `key` inexistente, el Pod se
  crea y se *programa* en un nodo (a diferencia del reto 04), pero el **kubelet** nunca
  termina de montar el volumen: queda en `ContainerCreating` sin límite de tiempo ni mensaje
  de error visible en `kubectl get pod` (solo aparece en `Events`/`describe`). Es un fallo que
  solo se detecta mirando `describe`, no basta con `get pod`.
- **Equivalente en producción:** montar un archivo de configuración (certificado, plantilla
  HTML, archivo de propiedades) desde un ConfigMap/Secret con una clave que cambió de nombre
  en un deploy reciente deja el Pod "atascado" en `ContainerCreating` en un rollout, lo cual en
  un Deployment con `maxUnavailable` bajo puede incluso bloquear todo el rollout sin que el
  mensaje de error llegue a las alertas de nivel superior (solo aparece revisando `kubectl
  describe pod` de la réplica nueva).

## Nota de entorno (incidente durante la primera corrida, NO es un defecto del curso)

Durante la primera ejecución de `qa/semana-04/run.sh` (corrida `20261202-144417`), un proceso
**ajeno** y concurrente en la máquina `war` creó un segundo clúster Kind (`kubecafe2`)
mientras este arnés corría. `kind create cluster` cambia el `current-context` **compartido**
de `~/.kube/config` al terminar de aprovisionar; como la primera versión del arnés invocaba
`kubectl` sin fijar `--context`, la etapa `positiva` del reto 05 quedó consultando (o
fallando contra) el cluster equivocado en ese instante, y el chequeo de salud posterior
detectó correctamente 2 nodos / 0 pods de Cilium (el `kubecafe2` recién creado, vacío) y
ABORTÓ la corrida (regla crítica del brief: "si el clúster no está sano, PARA"). Se verificó
aparte, con `--context kind-kubecafe` explícito, que el clúster real `kubecafe` **nunca se
degradó** (3 nodos `Ready` + 3 pods de Cilium `1/1 Running` de forma continua, antes, durante
y después del incidente). Se corrigió el arnés para fijar `--context kind-kubecafe` en TODAS
las llamadas a `kubectl` (ver comentario y función `kubectl()` al inicio de `run.sh`), de modo
que quede inmune a que cualquier otro proceso del mismo host cambie el contexto compartido.
El namespace huérfano que quedó de esa corrida (`kcqa-s04-r05-configmap-vol`, en el clúster
real `kubecafe`) se limpió manualmente, con `--context` explícito, antes de la siguiente
corrida. No se tocó, no se borró y no se inspeccionó más allá de un `get nodes` de solo
lectura el clúster `kubecafe2` (no es de este proyecto).

Tras el incidente se esperó activamente (con un monitor que revisaba `/proc/loadavg` y el
conteo de contenedores `kubecafe2` cada ~25s, sin polling agresivo) a que el host se
desocupara, siguiendo la regla de "si war está muy cargado, espera y reintenta". La carga del
host (`load average` de 1 minuto) osciló entre ~2.9 y ~13 durante unos 8 minutos sin
converger a un reposo estable — el proceso ajeno del `kubecafe2` siguió activo todo ese
tiempo — así que, tras confirmar de nuevo con `--context` explícito que `kubecafe` seguía
sano (3 Ready + 3 Cilium `1/1 Running`, memoria disponible normal, solo CPU contendida) y con
el arnés ya inmunizado contra el contexto compartido, se optó por reintentar en vez de esperar
indefinidamente. Las dos corridas completas posteriores (`20261202-150325` y
`20261202-151010`) terminaron ambas en `17 PASA / 0 FALLA` sin ningún otro síntoma de
degradación, lo que confirma que el clúster real nunca estuvo en riesgo: lo único afectado por
el incidente fue el campo `obtenido` de una sola fila (reto 05/positiva) en la corrida
incompleta.

Nota adicional: un script de diagnóstico propio, ad-hoc y fuera del arnés oficial
(`check-health.sh`, usado solo para verificaciones manuales de esta sesión, no forma parte de
los entregables de `qa/semana-04/`), tenía el mismo defecto de no fijar `--context` en su
consulta de Cilium; esto produjo una lectura falsa de "No resources found" en una
verificación manual posterior a la segunda corrida. Se confirmó de inmediato con `--context`
explícito que Cilium seguía 3/3 `Running`. Se deja constancia para que no se confunda con una
degradación real del clúster.
