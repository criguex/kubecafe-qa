# Borrador de bitacora - Semana 01 (Arquitectura de Kubernetes y Pods)

**Aprendizaje (1-2 frases):** un Pod puede tener varios defectos independientes, y uno de
ellos puede tapar al otro: mientras `containerPort: 80809` (fuera de rango) estuvo roto en el
reto 1, el API server ni dejaba crear el Pod, asi que el error de imagen inexistente ni
alcanzaba a mostrarse. Tambien quedo claro que `Pending` casi siempre se explica en la tabla
de `Events` de `kubectl describe pod`, con una de tres causas: taints/tolerations,
nodeSelector/affinity o recursos (`requests` de cpu/memoria) que ningun nodo puede cumplir.

**Lo mas retador / que error diagnostique:** el reto 3 (`pod-pendiente-infinito`). El Pod
pedia `cpu: "64"` y `memory: "500Gi"`, muy por encima de lo que cualquiera de los 2 workers
del cluster puede dar (12 cpu / ~39Gi cada uno, segun `kubectl get nodes -o jsonpath` sobre
`.status.allocatable`). El mensaje de `Events` fue muy explicito: `0/3 nodes are available: 1
node(s) had untolerated taint {node-role.kubernetes.io/control-plane: }, 2 Insufficient cpu,
2 Insufficient memory`, lo que ademas deja ver que el control-plane queda descartado de
entrada por su taint y que la cuenta real de candidatos son los 2 workers.

**Comandos que practique:** `kubectl apply --dry-run=server -f <archivo>` para ver el error
de validacion sin tocar el cluster, `kubectl describe pod <nombre>` (leyendo la tabla de
Events al final), `kubectl logs <nombre>` para ver la salida real de un proceso que crashea,
`kubectl get nodes -o jsonpath='{.status.allocatable}'` para revisar capacidad real de un
nodo, y `kubectl get pod -o jsonpath='{.status.phase}'` / `{.status.containerStatuses[0].
restartCount}` para medir de forma repetible si un Pod quedo realmente estable.

**Como lo aplicaria en mi trabajo de QA:** antes de reportar un defecto de despliegue como
"la imagen esta mal" habria que confirmar primero que el objeto se creo de verdad (a veces el
rechazo es de validacion de esquema, no de runtime); y antes de escalar un "Pending" como bug
de infraestructura, revisar Events para distinguir si es un problema de recursos reales
(hay que ajustar el request) o de politica del cluster (taint/nodeSelector mal configurado).
Tambien aplicaria la idea de corregir un campo a la vez y volver a correr `--dry-run=server`
para aislar cada causa, en vez de cambiar todo de una vez y perder la trazabilidad de cual
cambio arreglo cual sintoma.

**Dudas:** si en un cluster productivo (no Kind) el comportamiento de "taint en el
control-plane" es siempre asi por defecto, o depende del proveedor (EKS/GKE/AKS no siempre
dejan el control-plane visible como nodo para el Scheduler).
