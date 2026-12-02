**Estado:** resuelto — 4/4 retos, 18 PASA / 0 FALLA — [PR #179](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/179)

# Semana 01 — Arquitectura de Kubernetes y Pods

Anterior: [[semana-00]]. Vuelve a [[Home]]. Siguiente: [[semana-02]]. Bitácora: [[bitacora-semana-01]].

## Concepto

El **Pod** es la unidad mínima que programa Kubernetes: nunca se despliegan contenedores sueltos. El control plane tiene 4 piezas centrales: `kube-apiserver` (valida y decodifica cada manifiesto en modo estricto antes de aceptar nada), `etcd` (estado del clúster), `kube-scheduler` (decide en qué nodo corre cada Pod nuevo) y `kube-controller-manager` (reconcilia estado real vs. deseado). El `kubelet` es el agente en cada nodo que de verdad arranca los contenedores. Validación en capas: el API server rechaza primero por estructura/esquema; solo si el objeto se crea pasa a programarse (`Pending`) y luego a ejecutarse.

Guía completa: `docs/guias/semana-01-pods.md`.

## Analogía KubeCafé

| Concepto técnico | En KubeCafé |
|---|---|
| Pod | Bandeja de servicio (taza + vaso de agua *sidecar*) |
| Worker Node | Mesa de barismo |
| Control Plane | Oficina de gerencia |
| `kube-apiserver` | Caja / mostrador |
| `etcd` | Libro contable |
| `kube-scheduler` | Despachador de mesas |
| `kubelet` | Barista de la mesa |

## Retos

### Reto 01 — pod-con-errores (dos fallos independientes, uno tapaba al otro)

- **Síntoma esperado por el README:** `ImagePullBackOff`. **Síntoma real:** el Pod nunca se crea; `kubectl apply` lo rechaza de inmediato.
- **Diagnóstico:** `kubectl apply --dry-run=server` reproduce el rechazo: `containerPort: Invalid value: 80809: must be between 1 and 65535`. Corrigiendo solo eso, aparece el segundo fallo: `Failed to pull image "nginx:version-fantasma-999"` → `ImagePullBackOff`.
- **Causa raíz (dos fallos independientes):** `containerPort: 80809` fuera de rango (1-65535), validado antes de crear el Pod; y `image: nginx:version-fantasma-999` no existe.
- **Arreglo:** `containerPort: 80` + `image: nginx:alpine`.
- **Lección:** el API server valida estructura y rangos antes de programar o correr nada; un Pod con varios defectos puede mostrar un síntoma distinto al esperado si uno de ellos bloquea la creación misma del objeto.

### Reto 02 — pod-crashloop (typo en el comando)

- **Síntoma:** `CrashLoopBackOff` con `RESTARTS` subiendo.
- **Diagnóstico:** `kubectl logs` imprime `sh: line 0: echho: not found`.
- **Causa raíz:** `command: ["sh", "-c", "echho '...' && sleep 3600"]` — `echho` no es un binario ni builtin.
- **Arreglo:** `echo` en vez de `echho`.
- **Lección:** `kubectl describe pod` solo dice que hubo un reinicio; hay que leer `kubectl logs` para ver la salida real del proceso que falló.

### Reto 03 — pod-pendiente-infinito (recursos imposibles para el clúster real)

- **Síntoma:** el Pod se crea pero queda en `Pending` para siempre.
- **Diagnóstico:** `kubectl describe pod` → `0/3 nodes are available: 1 node(s) had untolerated taint ..., 2 Insufficient cpu, 2 Insufficient memory`. Los workers reales tienen ~12 cpu / ~39Gi, muy por debajo de `cpu: "64"` / `memory: "500Gi"` pedidos.
- **Causa raíz:** `resources.requests` pide mucho más de lo que cualquier nodo del clúster ofrece.
- **Arreglo:** `cpu: "250m"` / `memory: "128Mi"`.
- **Lección:** `Pending` casi siempre significa que el Scheduler no encontró un nodo que cumpla los requisitos; los tres sospechosos clásicos son taints/tolerations, nodeSelector/affinity y recursos — el mensaje de `Events` dice exactamente cuál.

### Reto 04 — pod-yaml-molesto (apiVersion + 2 campos mal escritos)

- **Síntoma:** `kubectl apply` rechaza el archivo de inmediato.
- **Diagnóstico incremental:** `apiVersion: v2` → `no matches for kind "Pod"`; corregido, aparece `unknown field "spec.containers[0].imaeg"` y `unknown field "spec.containers[0].ports[0].port"`.
- **Causa raíz (tres fallos independientes):** `apiVersion: v2` no existe para `Pod` (es `v1`); `imaeg` es typo de `image`; `port` no es un campo de contenedor (es de `Service`), el campo correcto es `containerPort`.
- **Arreglo:** `apiVersion: v1`, `image: nginx:alpine`, `containerPort: 80`.
- **Lección:** `kubectl` valida en modo estricto y rechaza con el nombre exacto del campo; corregir de uno a la vez con `--dry-run=server` permite ver el siguiente error sin arriesgar nada en el clúster real.

## Defectos encontrados (validador y documentación del curso)

- **KCQA-001:** el validador oficial del reto 04 solo exige presencia de 3 strings y ausencia de 2, pero no exige la ausencia del campo inválido `port:` si se deja como segundo item de la lista — puede marcar "resuelto" un archivo que `kubectl` sigue rechazando. Severidad media, prioridad baja. Detalle y reproducción en `docs/semana-01/defectos.md`. Ver también [[validador-26-bugs]].
- **KCQA-002:** el README del reto 01 describe un síntoma (`ImagePullBackOff`) que no es el primero que se observa en la práctica (el Pod ni se crea, por el puerto fuera de rango). Severidad baja, documentación/pedagogía.

## Evidencia y trazabilidad

- Hallazgos: `docs/semana-01/hallazgos.md` · Defectos: `docs/semana-01/defectos.md` · Matriz: `docs/semana-01/matriz-trazabilidad.md`
- Evidencia: `evidencias/semana-01/20261202-121020/`

Método aplicado: [[pruebas-negativa-positiva-mutante]] (9 mutantes, todos muertos) y [[trazabilidad-y-evidencia]].
