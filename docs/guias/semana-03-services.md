# Guía de estudio — Semana 03: Services y Gateway API

Fuentes: material oficial del curso (`semana-03-services-gateway/README.md`, `semana-03-services-gateway/2.reto-roto/README.md`) y la analogía KubeCafé (`recursos/de-un-tinto-a-kubernetes.md`). Esta semana todavía no tiene hallazgos ni matriz de trazabilidad propios en `docs/semana-03/`.

Grabaciones de las sesiones en vivo: canal de YouTube [@CloudNativeColombia](https://www.youtube.com/@CloudNativeColombia). No hay marcas de tiempo propias verificadas para esta semana; no se inventan.

## Conceptos clave

- **Por qué hace falta un Service:** la IP de un Pod es efímera; cada vez que un Pod se reemplaza (por un rollout, un self-healing o un reinicio de nodo) recibe una IP distinta. Un `Service` da una dirección estable que no cambia aunque los Pods de atrás sí cambien.
- **Tipos de exposición:**
  - `ClusterIP` (por defecto): solo alcanzable dentro del clúster.
  - `NodePort`: abre el mismo puerto en todos los nodos, dentro del rango `30000-32767`.
  - `LoadBalancer`: IP externa real asignada por el proveedor o por Cilium LB IPAM (se menciona en los ejemplos de esta semana, pero no es parte de los 4 retos rotos).
- **Selector y Endpoints:** un `Service` encuentra sus Pods por `spec.selector`, igual que un Deployment. Si el selector no coincide con las etiquetas (`labels`) de ningún Pod, el Service queda sin destinos: `kubectl get endpoints` muestra `<none>`.
- **`targetPort` vs. `port`:** `port` es el puerto que expone el Service; `targetPort` es el puerto real donde escucha el contenedor dentro del Pod. Si no coinciden, el Service tiene Endpoints pero las conexiones fallan.
- **`Endpoints` vs. `EndpointSlices`:** `Endpoints` es el objeto legado (todas las IPs en un solo objeto); `EndpointSlices` es el estándar moderno, dividido en bloques de hasta 100 entradas, pensado para clústeres grandes y dual-stack.
- **CoreDNS:** resuelve el nombre de cada Service a su IP interna, incluyendo el FQDN completo (`<service>.<namespace>.svc.cluster.local`), permitiendo llamar servicios por nombre entre namespaces.
- **Gateway API (`Gateway` + `HTTPRoute`):** sucesor oficial del `Ingress`. El `Gateway` administra la entrada (puertos, TLS); el `HTTPRoute` decide el enrutamiento (por ruta, por host o por header) y declara a qué `Gateway` pertenece mediante `parentRefs`, y a qué Service apunta mediante `backendRefs`. Un `HTTPRoute` expone condiciones `Accepted` y `ResolvedRefs` que indican si esas referencias son válidas.

## Tabla de la analogía KubeCafé

| Concepto técnico | En KubeCafé | Función |
| :--- | :--- | :--- |
| `Service` (`ClusterIP`) | Mesero de barra fija | Dirección interna estable; lleva el pedido a cualquier barista disponible, aunque los baristas cambien. |
| `Service` (`NodePort`) | Ventanilla directa en la fachada | Exposición externa simple, en un puerto fijo (`30000-32767`) de cada nodo. |
| `Endpoints` / `EndpointSlices` | Lista real de baristas conectados | Las IPs de los Pods que de verdad están detrás del mesero en este instante. |
| CoreDNS | Directorio telefónico interno | Permite llamar a un mesero por nombre sin saber su IP. |
| `Gateway` | Puerta principal | Recibe a los clientes de la calle (puertos, TLS). |
| `HTTPRoute` | Recepcionista | Decide a qué mesero enviar a cada cliente según lo que pida. |

## Comandos esenciales

```bash
kubectl apply -f service.yaml                                            # crea el Service
kubectl get svc                                                           # tipo, ClusterIP/puerto de cada Service
kubectl get endpoints <nombre>                                            # IPs reales detrás del Service (<none> si no hay match)
kubectl get endpointslices -l kubernetes.io/service-name=<nombre>        # inspección moderna de los destinos del Service
kubectl describe svc <nombre>                                             # Selector, Port y TargetPort configurados
kubectl get pods --show-labels                                           # etiquetas reales de los Pods, para comparar con el selector
kubectl run tester --rm -it --image=busybox -- wget -qO- <svc>.<ns>.svc.cluster.local  # probar resolución DNS interna y conectividad
kubectl get gateway                                                      # estado del Gateway (direcciones, listeners)
kubectl describe httproute <nombre>                                      # condiciones Accepted / ResolvedRefs y backendRefs
kubectl apply --dry-run=server -f service.yaml                            # validar el manifiesto sin tocar el clúster
```

## Retos rotos: qué investigar

Los 4 retos están en `semana-03-services-gateway/2.reto-roto/` del repo del curso (`Fundamentos-Kubernetes`). No se da la solución aquí; estas son pistas y comandos para diagnosticar por cuenta propia.

| Reto | Síntoma | Qué investigar |
| :--- | :--- | :--- |
| 01 — `01-service-selector-roto.yaml` | `kubectl get endpoints <nombre>` muestra `<none>`. | `kubectl describe svc <nombre>` (campo `Selector`); `kubectl get pods --show-labels` para ver las etiquetas reales de los Pods candidatos; compáralas una por una contra el selector del Service. |
| 02 — `02-service-targetport-incorrecto.yaml` | `Connection refused` al intentar conectarse al Service, aunque sí tenga Endpoints. | `kubectl describe svc <nombre>` (campos `Port` y `TargetPort`); revisa en el Deployment/Pod en qué puerto escucha de verdad el contenedor (`containerPort`) y compáralo con el `targetPort` declarado. |
| 03 — `03-nodeport-fuera-de-rango.yaml` | El API server rechaza la creación del Service. | `kubectl apply --dry-run=server -f 03-nodeport-fuera-de-rango.yaml` y lee el mensaje exacto; revisa cuál es el rango válido de `nodePort` por defecto en Kubernetes (`30000-32767`) y compáralo con el valor del manifiesto. |
| 04 — `04-httproute-parentref-roto.yaml` | El tráfico no llega a ningún backend a través del Gateway. | `kubectl describe httproute <nombre>` (condiciones `Accepted` y `ResolvedRefs`, y a qué se intenta enlazar); `kubectl get gateway` para confirmar el nombre y namespace reales del Gateway disponible; compáralos contra `parentRefs` y `backendRefs` del HTTPRoute. |
