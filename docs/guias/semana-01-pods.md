# Guía de estudio — Semana 01: Arquitectura y Pods

Fuentes: material oficial del curso (`semana-01-arquitectura/README.md`, `semana-01-arquitectura/2.reto-roto/`), la analogía KubeCafé (`recursos/de-un-tinto-a-kubernetes.md`) y la verificación propia contra el clúster real en [`docs/semana-01/hallazgos.md`](../semana-01/hallazgos.md) y [`docs/semana-01/matriz-trazabilidad.md`](../semana-01/matriz-trazabilidad.md).

Grabaciones de las sesiones en vivo: canal de YouTube [@CloudNativeColombia](https://www.youtube.com/@CloudNativeColombia). No hay marcas de tiempo propias verificadas para esta semana; no se inventan.

## Conceptos clave

- **Pod:** la unidad mínima que programa Kubernetes. No se despliegan contenedores sueltos; siempre van dentro de un Pod, que puede tener uno o varios contenedores (patrón *sidecar*) compartiendo red (misma IP, `localhost` entre contenedores) y pudiendo compartir almacenamiento (`emptyDir`).
- **Modo imperativo vs. declarativo:** `kubectl run` da la orden una sola vez; `kubectl apply -f archivo.yaml` entrega un manifiesto que Kubernetes mantiene como estado deseado.
- **Control plane (los 4 componentes centrales):**
  - `kube-apiserver`: puerta única de entrada; valida y decodifica cada manifiesto en modo estricto (*strict decoding*) antes de aceptar nada.
  - `etcd`: almacena el estado del clúster.
  - `kube-scheduler`: decide en qué nodo corre cada Pod nuevo, según recursos libres, taints/tolerations y afinidad.
  - `kube-controller-manager`: reconcilia el estado real contra el deseado (entra en detalle en la Semana 02).
- **kubelet:** el agente en cada nodo que de verdad arranca los contenedores del Pod y reporta su estado al API server.
- **InitContainers y probes:** un InitContainer corre y termina antes de que arranquen los contenedores principales; `livenessProbe`/`readinessProbe` vigilan la salud y la disponibilidad del Pod (se profundiza en la Semana 05).
- **Validación en capas:** el API server rechaza primero por estructura/esquema (campos inexistentes, `apiVersion` incorrecto, rangos de valores como el puerto 1-65535); solo si el objeto llega a crearse pasa a programarse (`Pending`) y luego a ejecutarse (`Running`, `CrashLoopBackOff`, etc.). Un Pod puede tener varios defectos independientes, y uno puede tapar a otro mientras no se corrige.
- **Estados típicos de un Pod y qué preguntan:**
  - `Pending`: ¿hay un nodo con suficiente CPU/memoria, sin taints sin tolerar y sin restricciones de `nodeSelector`/afinidad?
  - `ImagePullBackOff` / `ErrImagePull`: ¿existe esa imagen con ese tag exacto en el registry? ¿hace falta credencial?
  - `CrashLoopBackOff`: ¿el proceso principal del contenedor termina con error?
  - Rechazo inmediato de `kubectl apply`: ¿el YAML tiene un campo, indentación o `apiVersion` inválido para ese `kind`?

## Tabla de la analogía KubeCafé

| Concepto técnico | En KubeCafé | Función |
| :--- | :--- | :--- |
| Pod | Bandeja de servicio | Unidad mínima: taza principal + vaso de agua acompañante (*sidecar*). |
| Worker Node | Mesa de barismo | Estación con agua (RAM) y cafeteras (CPU). |
| Control Plane | Oficina de gerencia | Coordina toda la cafetería sin servir café directamente. |
| `kube-apiserver` | Caja / mostrador | Ventanilla única: todo pedido (`kubectl`) entra y se valida aquí. |
| `etcd` | Libro contable | Registro de todas las órdenes y el estado de las mesas. |
| `kube-scheduler` | Despachador de mesas | Revisa qué mesa tiene cafetera y agua libres antes de asignar la bandeja. |
| `kubelet` | Barista de la mesa | Recibe la orden de gerencia, prepara la bandeja y vigila que no se enfríe. |
| Manifiesto `.yaml` | Orden de pedido | El papel donde se escribe exactamente qué se quiere servir. |

## Comandos esenciales

```bash
kubectl cluster-info                                           # confirmar que el clúster responde
kubectl get nodes                                               # mesas (nodos) disponibles y su estado
kubectl apply --dry-run=server -f pod.yaml                      # validar el manifiesto sin crear nada real
kubectl apply -f pod.yaml                                        # aplicar el manifiesto (modo declarativo)
kubectl get pods                                                 # estado (STATUS) de cada Pod
kubectl get pod <nombre> -o jsonpath='{.status.phase}'          # fase exacta del Pod, para medir de forma repetible
kubectl describe pod <nombre>                                    # detalle completo; leer la tabla de Events al final
kubectl logs <nombre>                                             # salida real del proceso principal del contenedor
kubectl logs <nombre> -c <contenedor>                             # logs de un contenedor específico si el Pod tiene varios
kubectl port-forward pod/<nombre> 8080:80                        # túnel local para probar el Pod desde el navegador
kubectl get nodes -o jsonpath='{.items[*].status.allocatable}'  # CPU/memoria real asignable de cada nodo
kubectl explain pod --recursive                                  # esquema completo de campos válidos de un Pod
```

## Retos rotos: qué investigar

Los 4 retos están en `semana-01-arquitectura/2.reto-roto/` del repo del curso (`Fundamentos-Kubernetes`). No se da la solución aquí; estas son pistas y comandos para diagnosticar por cuenta propia.

| Reto | Síntoma | Qué investigar |
| :--- | :--- | :--- |
| 01 — `01-pod-con-errores.yaml` | Se espera `ImagePullBackOff`, pero antes de concluir eso confirma si el Pod llegó a crearse. | `kubectl apply --dry-run=server -f 01-pod-con-errores.yaml`; si rechaza algo antes de la imagen, revisa el rango válido de `containerPort` (1-65535). Luego, con eso corregido, `kubectl describe pod` y mira qué imagen y tag intentó descargar el `kubelet` en `Events`. |
| 02 — `02-pod-crashloop.yaml` | `kubectl get pods` muestra `CrashLoopBackOff` con `RESTARTS` subiendo. | `kubectl logs <nombre>` para ver el error exacto que imprime el shell al ejecutar el `command`; compara línea por línea el comando del manifiesto contra un binario o builtin real de `sh`/busybox. |
| 03 — `03-pod-pendiente-infinito.yaml` | El Pod se crea pero queda en `Pending` indefinidamente. | `kubectl describe pod <nombre>` y lee la tabla de `Events` completa (dice contra cuántos nodos evaluó y por qué los descartó: taint, `nodeSelector`/afinidad o recursos). `kubectl get nodes -o jsonpath='{.items[*].status.allocatable}'` para comparar la capacidad real de cada nodo contra lo que pide `resources.requests`. |
| 04 — `04-pod-yaml-molesto.yaml` | `kubectl apply` rechaza el archivo de inmediato, sin crear ningún objeto. | Corrige un campo a la vez y repite `kubectl apply --dry-run=server -f 04-pod-yaml-molesto.yaml`: el mensaje de *strict decoding* nombra el campo exacto que no existe en el esquema de `Pod`. Revisa también qué valor de `apiVersion` corresponde al `kind: Pod` (grupo *core*). |
