# Borrador de bitácora — Semana 04 (ConfigMaps, Secrets, Volumes y PV/PVC)

**Aprendizaje:** aprendí que, en Kubernetes, "la clave está mal" produce síntomas distintos
según dónde vive esa clave: una clave de `ConfigMap`/`Secret` inexistente usada como variable
de entorno deja el Pod en `CreateContainerConfigError` (no se crea el contenedor, pero el Pod
sí existe), mientras que la misma clase de error dentro de un volumen `configMap` deja el Pod
en `ContainerCreating` indefinido (el kubelet nunca termina de montar, y el único rastro queda
en `Events`/`describe`, no en `kubectl get pod`). También aprendí que un `PersistentVolume`
estático exige que `storageClassName`, `accessModes` y capacidad coincidan EXACTAMENTE con el
`PersistentVolumeClaim` para enlazar (`Bound`); si no, la PVC queda en `Pending` sin ningún
error "duro". Y que un `volumeMounts.name` que no existe en `volumes` es, en cambio, un fallo
de validación de esquema que el API Server rechaza en el propio `kubectl apply`, antes de
crear nada.

**Lo más retador / qué error diagnosticó:** diferenciar los cuatro "sabores" de fallo que
parecen similares a primera vista (clave de ConfigMap vs. de Secret vs. de volumen de
ConfigMap, y mount roto) pero que cada uno exige una aserción de comportamiento distinta:
`status.phase` + `waiting.reason` para los retos 01/02/05, `status.phase` de la PVC para el
reto 03, y el propio exit code de `kubectl apply` para el reto 04. Tuve que revisar
`kubectl describe pod` con cuidado porque el mensaje de Events es la única forma de distinguir
"el ConfigMap no existe" de "la clave dentro del ConfigMap no existe" (ambos dan
`CreateContainerConfigError`, pero con texto distinto).

**Comandos practicados:** `kubectl describe pod`, `kubectl get pod -o jsonpath
'{.status.phase}'` y `'{.status.containerStatuses[0].state.waiting.reason}'`, `kubectl get
cm/secret -o yaml`, `kubectl get secret -o jsonpath '{.data.X}' | base64 -d`, `kubectl get
pv,pvc`, `kubectl describe pvc`, `kubectl get storageclass`, `kubectl apply --dry-run=server`,
y `kubectl exec` tanto para leer variables de entorno inyectadas (`echo $VAR`) como para
confirmar archivos montados (`ls`, `cat`).

**Cómo lo aplicaría en mi trabajo de QA:** cuando revise un PR de manifiestos de Kubernetes
no me conformo con que el Pod exista o que `kubectl apply` no truene; para cada tipo de
volumen reviso la aserción de comportamiento que realmente demuestra que el dato llegó al
contenedor (variable de entorno con el valor esperado, archivo montado con el contenido
esperado, PVC en `Bound`), no solo el estado superficial del Pod. También aprendí, de la
manera más incómoda posible, a nunca confiar en el `current-context` implícito de `kubectl`
cuando el arnés de pruebas corre en una máquina compartida: un proceso ajeno (`kind create
cluster` de otro front) cambió el contexto activo a mitad de mi corrida y mi propio script
reportó una falsa alarma de "clúster no sano". La corrección fue trivial (fijar `--context`
en cada llamada), pero el hallazgo en sí — nunca depender de estado global compartido entre
procesos concurrentes — es exactamente el tipo de cosa que reviso en pipelines de CI/CD reales.

**Dudas:** ¿vale la pena que el propio `2.reto-roto/README.md` de esta semana advierta que el
reto 02 se llama "base64-roto" pero el archivo entregado usa `stringData` (sin un base64
inválido real que corregir), para que quien lo resuelva no pierda tiempo buscando un problema
de codificación que no está ahí?
