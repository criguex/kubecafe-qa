# Hallazgos — Semana 05 (Operación, Límites y Seguridad)

Clúster: `kind-kubecafe2`. Rama: `criguex/semana-05` en `~/k8s/fk-s05`. Evidencia completa en `~/k8s/kcqa2-s05/evidencias/semana-05/{20261202-151346,20261202-151729}/`.

## Reto 01 — liveness-probe-ruta-rota

**Síntoma:** el Pod `reto-01-probe` arranca pero entra en reinicios continuos.

**Diagnóstico:** `kubectl --context kind-kubecafe2 -n kcqa2-s05-r01 describe pod reto-01-probe` muestra en Events:
```
Liveness probe failed: HTTP probe failed with statuscode: 404
Killing container with id ...: Container failed liveness probe, will be restarted
```
A los 20s de aplicar el original: `ready=false restarts=2`.

**Causa raíz:** `livenessProbe.httpGet.path` apunta a `/ruta-inexistente-999`, que nginx:alpine responde con HTTP 404. Con `failureThreshold: 2` y `periodSeconds: 3`, el kubelet mata el contenedor al segundo fallo consecutivo.

**Arreglo:** se cambia `path: /ruta-inexistente-999` a `path: /` (ruta real que nginx:alpine sirve con 200 OK en el mismo puerto 80), sin tocar `initialDelaySeconds`, `periodSeconds` ni `failureThreshold`.

**Lección:** una `livenessProbe` que apunta a una ruta equivocada no es un "falso positivo" inofensivo: mata contenedores sanos y los pone en bucle de reinicio. Antes de fijar `path`, hay que verificar con un `curl`/`wget` manual contra el contenedor qué rutas responden 200.

**Equivalente en producción:** es el patrón más común de incidentes autoinfligidos por `livenessProbe` mal configurada tras un refactor de rutas de un servicio (p. ej. mover `/health` a `/healthz` sin actualizar el probe): el despliegue "funciona" en el pipeline de CI pero el Pod nunca queda estable en el clúster.

## Reto 02 — pod-oomkilled-limite-bajo

**Síntoma:** el contenedor muere con `OOMKilled` (`Exit Code 137`).

**Diagnóstico:** `kubectl --context kind-kubecafe2 -n kcqa2-s05-r02 describe pod reto-02-oom` (y `get pod -o json`) muestra:
```
lastState.terminated.reason = OOMKilled
lastState.terminated.exitCode = 137
```
A los 20s del original: `restarts=2 reason=OOMKilled`.

**Causa raíz:** el proceso Python reserva un string de `24Mi` más el overhead propio del intérprete (`python3.12-alpine`), y el `limits.memory` original es `8Mi`: muy por debajo de lo que el proceso necesita, así que el cgroup OOM-killer lo mata.

**Arreglo:** se sube `requests.memory` y `limits.memory` a `32Mi`. Se verificó en vivo (prueba aislada antes de fijar el valor, namespace `kcqa2-s05-memtest`) que con `32Mi` el Pod queda `1/1 Running`, `restartCount=0` y sin `OOMKilled` sostenido por 35s de observación; el mismo resultado se repitió en las dos corridas oficiales del arnés.

**Lección:** dimensionar `limits.memory` exige medir el consumo real del proceso (no adivinarlo), y dejar margen sobre el pico observado porque el límite incluye el overhead del runtime, no solo los datos de la aplicación. `8Mi` para un proceso que reserva `24Mi` de datos puros era insuficiente incluso antes de sumar el intérprete.

**Equivalente en producción:** es la causa más frecuente de `CrashLoopBackOff` intermitente en producción cuando se "copian" límites de un servicio ligero a otro más pesado sin perfilar memoria real (p. ej. con `kubectl top pod` o un profiler), y aparece típicamente bajo carga, no en pruebas superficiales.

## Reto 03 — security-context-root-bloqueado

**Síntoma:** el Pod falla con `CreateContainerConfigError`.

**Diagnóstico:** `kubectl --context kind-kubecafe2 -n kcqa2-s05-r03 describe pod reto-03-nonroot` muestra:
```
Reason: CreateContainerConfigError
Message: container has runAsNonRoot and image will run as root
```
`ready=false` tras 15s con el original.

**Causa raíz:** `securityContext.runAsNonRoot: true` exige que el contenedor no arranque como UID 0, pero `nginx:alpine` arranca su proceso maestro como root (UID 0) por defecto; el kubelet bloquea el contenedor antes de crearlo (no es un crash en ejecución, es un rechazo de admisión del kubelet).

**Arreglo:** se cambia la imagen a `nginxinc/nginx-unprivileged:alpine`, que corre como UID 101 por diseño y escucha en el puerto 8080 (no necesita privilegios para abrir puertos <1024 ni para escribir en `/var/cache/nginx`, a diferencia de la imagen oficial). Se ajusta `containerPort` a `8080` en consecuencia.

**Prueba de comportamiento real:** con el Pod corregido `Ready`, se lanzó un Pod cliente `busybox:1.36` en el mismo namespace que hizo `wget` contra `http://<podIP>:8080/` y confirmó `HTTP/1.1 200 OK` (no solo "Ready", sino que efectivamente sirve tráfico).

**Lección:** `runAsNonRoot: true` es una política de admisión, no una instrucción que cambie cómo arranca la imagen: si la imagen no soporta ejecutarse sin root, hay que cambiar de imagen (o fijar `runAsUser` con una imagen que sí lo soporte), no solo "forzar" el flag.

**Equivalente en producción:** es el motivo típico por el que un `PodSecurityStandard` o una política (`Pod Security Admission`, Kyverno, OPA) en modo "restricted" rompe despliegues de imágenes de terceros que no fueron construidas pensando en ejecutarse sin privilegios; la solución casi siempre es migrar a una variante "unprivileged" del mismo software, cuando existe.

## Reto 04 — rbac-permisos-insuficientes

**Síntoma:** el `ServiceAccount auditor-reto-04` no puede listar Pods (`Forbidden`).

**Diagnóstico:** `kubectl --context kind-kubecafe2 auth can-i list pods --as=system:serviceaccount:default:auditor-reto-04 -n default` devuelve `no` con el `Role` original.

**Causa raíz:** el `Role auditor-pods-role` otorgaba `resources: ["configmaps"]` y `verbs: ["create"]`, que no tiene relación con el objetivo pedido (leer Pods). El `RoleBinding`, en cambio, sí enlazaba correctamente el `ServiceAccount` con ese `Role` desde el original (mismo `subjects`/`roleRef` que en la solución).

**Arreglo:** se cambia `resources` a `["pods"]` y `verbs` a `["get", "list"]` en el `Role`, sin tocar el `RoleBinding` (que ya estaba bien enlazado).

**Lección:** no toda regla rota en un `Role`/`RoleBinding` está donde el nombre del `Role` o el mensaje de error hacen pensar; conviene verificar cada pieza (reglas del `Role`, `roleRef` y `subjects` del `RoleBinding`) por separado con `kubectl auth can-i --as=` antes de asumir cuál es la rota.

**Equivalente en producción:** es el patrón de "permiso de mínimo privilegio mal targeteado" que aparece cuando se copia un `Role` de otro equipo/servicio (p. ej. uno que gestiona `ConfigMaps`) para un caso de uso distinto (auditoría de Pods) sin reescribir `resources`/`verbs`.

## Nota sobre la pista de la README del reto 04

La pista oficial del reto ("RoleBinding mal enlazado") sugiere que el `RoleBinding` también estaba roto, pero la inspección línea por línea mostró que `subjects[0].name: auditor-reto-04` y `roleRef.name: auditor-pods-role` ya coincidían correctamente con el `ServiceAccount` y el `Role` desde el YAML original; el único problema real estaba en las reglas (`resources`/`verbs`) del `Role`. Se documenta como inconsistencia de la descripción en `defectos.md` (KCQA-S05-02), no como hallazgo técnico adicional.
