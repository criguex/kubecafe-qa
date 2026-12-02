**Estado:** resuelto — 4/4 retos, 19 PASA / 0 FALLA (dos corridas consecutivas) — [PR #185](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/185)

# Semana 05 — Operación, Salud y Seguridad

Anterior: [[semana-04]]. Vuelve a [[Home]]. Siguiente: [[semana-06]]. Bitácora: [[bitacora-semana-05]].

## Concepto

**startupProbe:** le da tiempo a un arranque lento antes de que `liveness`/`readiness` vigilen. **readinessProbe:** decide si el Pod entra o sale de los Endpoints de su Service (si falla, sigue `Running` pero sin tráfico). **livenessProbe:** decide si `kubelet` reinicia el contenedor. **requests vs. limits:** `requests` es lo que el scheduler reserva garantizado; `limits` es el tope duro — si se excede el límite de memoria, el kernel mata el proceso de inmediato (**OOMKilled, código 137**). **ResourceQuota:** tope total del Namespace. **LimitRange:** valores por defecto cuando un contenedor no los declara. **securityContext (`runAsNonRoot`):** exige UID distinto de 0; si la imagen arranca como root por diseño y no se ajusta, el Pod falla **al crear el contenedor**, no al correrlo. **RBAC:** `ServiceAccount` (identidad) + `Role`/`ClusterRole` (qué verbos sobre qué recursos) + `RoleBinding` (conecta identidad con Role); `kubectl auth can-i` simula el permiso sin ejecutar la acción real.

Guía completa: `docs/guias/semana-05-operacion-seguridad.md`.

## Analogía KubeCafé

| Concepto técnico | En KubeCafé |
|---|---|
| `startupProbe` | Precalentamiento de la máquina de expreso |
| `readinessProbe` | Termómetro de entrega |
| `livenessProbe` | Termómetro de "¿sigue caliente?" |
| `requests`/`limits` | Dosificador de agua y electricidad por mesa |
| `securityContext` (`runAsNonRoot`) | Barista sin llave maestra |
| RBAC | Carnet de empleado |

## Retos

Clúster usado: `kind-kubecafe2`. Evidencia en `evidencias/semana-05/{20261202-151346,20261202-151729}/`.

### Reto 01 — liveness-probe-ruta-rota

- **Síntoma:** `reto-01-probe` arranca pero entra en reinicios continuos.
- **Diagnóstico:** `Liveness probe failed: HTTP probe failed with statuscode: 404`; a los 20s, `ready=false restarts=2`.
- **Causa raíz:** `livenessProbe.httpGet.path` apunta a `/ruta-inexistente-999`, que nginx responde 404; con `failureThreshold: 2` / `periodSeconds: 3`, el kubelet mata el contenedor al segundo fallo.
- **Arreglo:** `path: /` (ruta real con 200 OK), sin tocar los demás parámetros del probe.
- **Lección:** una `livenessProbe` apuntando a una ruta equivocada mata contenedores sanos en bucle; verificar con `curl`/`wget` manual qué rutas responden 200 antes de fijar `path`.

### Reto 02 — pod-oomkilled-limite-bajo

- **Síntoma:** el contenedor muere con `OOMKilled` (`Exit Code 137`).
- **Diagnóstico:** el proceso Python reserva ~24Mi más el overhead del intérprete; `limits.memory` original es `8Mi`.
- **Causa raíz:** límite muy por debajo del consumo real.
- **Arreglo:** `requests.memory`/`limits.memory` → `32Mi`, verificado en vivo (`1/1 Running`, `restartCount=0`, 35s de observación sin reaparecer el OOM).
- **Lección:** dimensionar `limits.memory` exige medir el consumo real, no adivinarlo, y dejar margen sobre el pico observado.

### Reto 03 — security-context-root-bloqueado

- **Síntoma:** el Pod falla con `CreateContainerConfigError`.
- **Diagnóstico:** `container has runAsNonRoot and image will run as root`.
- **Causa raíz:** `securityContext.runAsNonRoot: true` exige UID ≠ 0, pero `nginx:alpine` arranca como root por defecto; el kubelet bloquea antes de crear el contenedor.
- **Arreglo:** imagen `nginxinc/nginx-unprivileged:alpine` (UID 101, puerto 8080); se ajusta `containerPort` a `8080`. Verificado con un Pod cliente `busybox` que confirma `HTTP/1.1 200 OK`.
- **Lección:** `runAsNonRoot: true` es una política de admisión, no una instrucción que cambie cómo arranca la imagen; si la imagen no soporta correr sin root, hay que cambiar de imagen.

### Reto 04 — rbac-permisos-insuficientes

- **Síntoma:** `auditor-reto-04` no puede listar Pods (`Forbidden`).
- **Diagnóstico:** `kubectl auth can-i list pods --as=system:serviceaccount:default:auditor-reto-04` → `no`.
- **Causa raíz:** el `Role auditor-pods-role` otorgaba `resources: ["configmaps"]` / `verbs: ["create"]`, sin relación con leer Pods. El `RoleBinding` ya estaba bien enlazado desde el original.
- **Arreglo:** `resources: ["pods"]`, `verbs: ["get", "list"]`, sin tocar el `RoleBinding`.
- **Lección:** no toda regla rota está donde el nombre o la pista del reto hacen pensar; verificar cada pieza (reglas del Role, `roleRef`, `subjects`) por separado con `kubectl auth can-i --as=`.

## Defectos encontrados (validador y documentación del curso)

- **KCQA-S05-01:** el validador del reto 01 rechaza una corrección igualmente válida (`path: /index.html`) porque su regex (`/path:\s*\/\s*$/m`) solo acepta el literal `path: /`. Severidad baja. Detalle: `docs/semana-05/defectos.md`. Ver resumen en [[validador-26-bugs]] (caso N03).
- **KCQA-S05-02:** la pista del reto 04 habla de un "RoleBinding mal enlazado" que en realidad ya estaba bien enlazado desde el original; el único fallo real está en las reglas del Role. Severidad muy baja, documentación.

## Evidencia y trazabilidad

- Hallazgos: `docs/semana-05/hallazgos.md` · Defectos: `docs/semana-05/defectos.md` · Matriz: `docs/semana-05/matriz-trazabilidad.md`

Método: [[pruebas-negativa-positiva-mutante]] — ver también el caso del probe (V11) y del `runAsUser` (V14) en [[validador-26-bugs]], encontrados con la misma técnica de inyección de defectos.
