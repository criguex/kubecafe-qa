# Guía de estudio — Semana 05: Operación, Salud y Seguridad

Fuentes: material oficial del curso (`semana-05-operacion-seguridad/README.md`, `semana-05-operacion-seguridad/2.reto-roto/README.md` y los 4 manifiestos de `2.reto-roto/`), la analogía KubeCafé (`recursos/de-un-tinto-a-kubernetes.md`). Esta semana todavía no tiene hallazgos ni matriz de trazabilidad propios en `docs/semana-05/`.

Hay una sesión en vivo específica para esta semana: sesión 11, "Control de Calidad y Seguridad: Probes, Resources y RBAC" ([youtu.be/EthMG36cRjI](https://youtu.be/EthMG36cRjI)). No tengo marcas de tiempo propias verificadas de esa grabación; no se inventan.

## Conceptos clave

- **`startupProbe`:** le da tiempo a un proceso lento de arrancar antes de que `liveness`/`readiness` empiecen a vigilarlo. Sin ella, si el arranque es lento, `livenessProbe` puede matar el contenedor antes de que termine de iniciar.
- **`readinessProbe`:** decide si el Pod entra o sale de los `Endpoints` de su `Service`. Si falla, el Pod sigue `Running` pero deja de recibir tráfico (`READY 0/1`); no cuenta como reinicio.
- **`livenessProbe`:** decide si `kubelet` reinicia el contenedor. Si falla repetidamente (según `failureThreshold`), Kubernetes lo mata y lo vuelve a arrancar, subiendo el contador de `RESTARTS`.
- **`requests` vs. `limits`:** `requests` es lo que el `kube-scheduler` reserva garantizado al elegir nodo; `limits` es el tope duro en ejecución. Si el proceso excede el `limit` de memoria, el kernel lo mata de inmediato: **`OOMKilled`, código de salida 137**. No hay forma de "pedir más" memoria en caliente.
- **`ResourceQuota`:** tope total de CPU, memoria y cantidad de objetos para todo un `Namespace` (el presupuesto completo de la sucursal, sin importar cuántos Pods haya).
- **`LimitRange`:** valores de `requests`/`limits` por defecto (y mínimos/máximos permitidos) que se aplican a cada contenedor del `Namespace` cuando no los declara explícitamente.
- **`securityContext` (`runAsNonRoot`):** exige que el proceso corra con un UID distinto de `0`. Si la imagen está construida para arrancar como root (como `nginx:alpine` por defecto) y no se ajusta `runAsUser` ni se cambia de imagen, el Pod falla **al crear el contenedor** (`CreateContainerConfigError`), no al correrlo.
- **RBAC (`ServiceAccount` + `Role`/`ClusterRole` + `RoleBinding`/`ClusterRoleBinding`):** el `ServiceAccount` es la identidad; el `Role` define qué verbos sobre qué recursos y en qué `apiGroup`; el `RoleBinding` conecta esa identidad con ese Role. `kubectl auth can-i` simula el permiso exacto sin tener que ejecutar la acción real contra el clúster.
- **`NetworkPolicy`:** por defecto, todo Pod puede hablar con todo Pod del clúster. En cuanto existe al menos una `NetworkPolicy` cuyo `podSelector` selecciona un Pod, ese Pod pasa a modo "negar todo lo no permitido explícitamente" en las direcciones (`ingress`/`egress`) que esa policy cubre.

## Tabla de la analogía KubeCafé

| Concepto técnico | En KubeCafé | Función |
| :--- | :--- | :--- |
| `startupProbe` | Tiempo de precalentamiento de la máquina de expreso | Espera con paciencia antes de empezar a vigilar si el café salió frío o la máquina murió. |
| `readinessProbe` | Termómetro de entrega | El mesero no lleva la bandeja a la mesa hasta que el café terminó de filtrarse al 100%. |
| `livenessProbe` | Termómetro de "¿sigue caliente?" | Si el café se enfrió o la máquina se trabó, el barista retira la taza y sirve una fresca automáticamente. |
| `requests` / `limits` | Dosificador de agua y electricidad por mesa | Garantiza el mínimo de agua de cada taza y evita que una taza desbordada apague toda la mesa (`OOMKilled`). |
| `ResourceQuota` | Presupuesto total de la sucursal | Tope de agua, electricidad y bandejas para todo el local, sin importar cuántas mesas haya. |
| `LimitRange` | Dosis estándar por defecto | Si una mesa no pide una dosis específica, se le asigna automáticamente la ración mínima/máxima del local. |
| `SecurityContext` (`runAsNonRoot`) | Barista sin llave maestra | Trabaja con guantes y sin privilegios de gerente, aunque la receta (imagen) venga diseñada para un barista con todos los permisos. |
| RBAC (`ServiceAccount`/`Role`/`RoleBinding`) | Carnet de empleado | Define qué puede consultar o modificar cada carnet; `kubectl auth can-i` es pedirle al guardia que revise el carnet antes de intentar algo. |
| `NetworkPolicy` | Puerta de acceso a la caja fuerte o la bodega | Solo entra el personal autorizado (los Pods que la policy deja pasar); todo lo demás queda afuera. |

## Comandos esenciales

```bash
kubectl apply -f pod-con-probes.yaml                                           # crear el Pod con sondas configuradas
kubectl get pods                                                                # columna READY (x/1) y RESTARTS
kubectl describe pod <nombre>                                                   # Events: Unhealthy, Liveness/Readiness probe failed
kubectl logs <nombre> --previous                                                # logs del contenedor anterior si ya se reinició
kubectl top pod <nombre>                                                        # consumo real de CPU/memoria (requiere metrics-server)
kubectl describe pod <nombre> | grep -A3 "Last State"                          # código de salida del contenedor (137 = OOMKilled)
kubectl get resourcequota,limitrange -n <namespace>                            # cuotas y rangos por defecto del namespace
kubectl describe resourcequota <nombre> -n <namespace>                         # uso actual vs. tope del namespace
kubectl auth can-i get pods --as=system:serviceaccount:<ns>:<sa>               # simular el permiso exacto de un ServiceAccount
kubectl auth can-i list pods --as=system:serviceaccount:<ns>:<sa> -n <ns>       # mismo chequeo acotado a un namespace
kubectl get role,rolebinding -n <namespace>                                    # qué Role existe y a quién está enlazado
kubectl describe networkpolicy <nombre>                                        # podSelector, ingress y egress aplicados
kubectl run tester --rm -it --image=busybox -- wget -qO- --timeout=3 <ip-o-svc> # probar si el tráfico pasa o lo bloquea una NetworkPolicy
```

## Retos rotos: qué investigar

Los 4 retos están en `semana-05-operacion-seguridad/2.reto-roto/` del repo del curso (`Fundamentos-Kubernetes`). No se da la solución aquí; estas son pistas y comandos para diagnosticar por cuenta propia.

| Reto | Síntoma | Qué investigar |
| :--- | :--- | :--- |
| 01 — `01-liveness-probe-ruta-rota.yaml` | El Pod `reto-01-probe` entra en reinicios continuos (`RESTARTS` sube) aunque el proceso principal nunca falla por sí mismo. | `kubectl describe pod reto-01-probe` (`Events`: `Liveness probe failed: HTTP probe failed with statuscode: 404`); compara `livenessProbe.httpGet.path` contra las rutas que de verdad responde la imagen (`kubectl exec <pod> -- wget -qO- localhost/<ruta>` o `port-forward`). |
| 02 — `02-pod-oomkilled-limite-bajo.yaml` | `kubectl get pods` muestra el contenedor en `CrashLoopBackOff` con último estado `OOMKilled`. | `kubectl describe pod reto-02-oom` (sección `Last State: Terminated`, `Exit Code: 137`); compara cuánta memoria intenta reservar el proceso en el `command` contra `resources.requests.memory` y `resources.limits.memory` declarados. |
| 03 — `03-security-context-root-bloqueado.yaml` | El Pod `reto-03-nonroot` nunca pasa de `CreateContainerConfigError`. | `kubectl describe pod reto-03-nonroot` (`Events`: "container has runAsNonRoot and image will run as root"); investiga con qué UID arranca por defecto la imagen declarada (documentación de la imagen, o `docker run --rm <imagen> id -u`) frente a `spec.securityContext.runAsNonRoot`. |
| 04 — `04-rbac-permisos-insuficientes.yaml` | `kubectl auth can-i get pods --as=system:serviceaccount:default:auditor-reto-04` responde `no`. | `kubectl describe role auditor-pods-role -n default` (compara `apiGroups`, `resources` y `verbs` contra lo que realmente necesita el ServiceAccount: `get`/`list` sobre `pods`); `kubectl describe rolebinding auditor-pods-binding -n default` para confirmar a quién está enlazado el Role. |
