# Guía de estudio — Semana 04: Configuración y Almacenamiento

Fuentes: material oficial del curso (`semana-04-configuracion-almacenamiento/README.md`, `semana-04-configuracion-almacenamiento/2.reto-roto/README.md` y los 5 manifiestos de `2.reto-roto/`), la analogía KubeCafé (`recursos/de-un-tinto-a-kubernetes.md`). Esta semana todavía no tiene hallazgos ni matriz de trazabilidad propios en `docs/semana-04/`.

Grabaciones de las sesiones en vivo: canal de YouTube [@CloudNativeColombia](https://www.youtube.com/@CloudNativeColombia). No hay marcas de tiempo propias verificadas para esta semana; no se inventan.

## Conceptos clave

- **`ConfigMap`:** desacopla configuración no sensible (menú, precios, moneda, HTML) de la imagen del contenedor. Se inyecta como variables de entorno (`envFrom`, `configMapKeyRef`) o se monta como archivo en un volumen. Si la clave referenciada no existe en el `ConfigMap`, el Pod falla con `CreateContainerConfigError` antes de arrancar.
- **`Secret`:** igual que un `ConfigMap`, pero para credenciales, tokens y certificados. `data` guarda los valores en **Base64** (codificado, no cifrado); `stringData` deja escribir el valor en texto plano y Kubernetes lo codifica por ti. Una referencia (`secretKeyRef`) a un `Secret` o una clave que no existe también da `CreateContainerConfigError`.
- **`emptyDir` vs `hostPath`:** `emptyDir` es un volumen que nace y muere con el Pod (útil para compartir archivos entre contenedores del mismo Pod); `hostPath` apunta a una carpeta real del nodo y sobrevive a que el Pod se borre y se recree, pero solo si el nuevo Pod cae en el **mismo nodo**. Por eso no se usa en producción multi-nodo.
- **`PersistentVolume` (PV) y `PersistentVolumeClaim` (PVC):** el `PV` es el recurso de almacenamiento real; el `PVC` es la solicitud que hace un Pod pidiendo cierta capacidad y `accessModes`. El `PVC` pasa a `Bound` solo cuando encuentra un `PV` (o un aprovisionador) cuyo `storageClassName`, tamaño y modo de acceso coinciden; si no, queda en `Pending` indefinidamente.
- **`StorageClass` (estático vs. dinámico):** en aprovisionamiento **estático**, tú creas el `PV` a mano y el `storageClassName` solo es una etiqueta de coincidencia. En aprovisionamiento **dinámico**, existe un `StorageClass` real en el clúster (`kubectl get storageclass`, por ejemplo `local-path` de Rancher o `standard` en Kind) y su controlador crea el `PV` automáticamente en cuanto llega un `PVC` que lo referencia.
- **`StatefulSet`:** para cargas con identidad estable (una base de datos como MySQL) donde un `Deployment` no sirve porque sus Pods son intercambiables. Cada réplica tiene un nombre ordinal fijo (`mysql-0`, `mysql-1`) y, vía `volumeClaimTemplates`, su propio `PVC` privado (`mysql-data-mysql-0`); si el Pod muere y renace, vuelve a llamarse igual y se reconecta al mismo disco.
- **Headless Service (`clusterIP: None`):** un `Service` normal reparte tráfico al azar entre los Pods de atrás. Un Headless Service no asigna IP virtual: CoreDNS devuelve las IPs de todos los Pods al consultar el nombre general, y la IP real de un Pod específico al consultar su nombre individual (`mysql-0.mysql-headless.default.svc.cluster.local`). Es lo que necesita un `StatefulSet` para que cada réplica tenga una dirección de red propia y predecible.
- **Tres síntomas distintos, misma familia de error:** `CreateContainerConfigError` (clave o referencia inexistente en `ConfigMap`/`Secret`), rechazo inmediato del API server (`volumeMounts.name` que no coincide con ningún `volumes.name`) y `ContainerCreating` atascado con `MountVolume.SetUp failed` (clave inexistente dentro de `items[].key` de un volumen `ConfigMap`/`Secret`) son tres momentos distintos del ciclo de vida del Pod; conviene saber en cuál de los tres estás antes de diagnosticar.

## Tabla de la analogía KubeCafé

| Concepto técnico | En KubeCafé | Función |
| :--- | :--- | :--- |
| `ConfigMap` | Azúcar, canela y especias | Ajusta el sabor o las opciones del día sin volver a tostar la bolsa sellada (la imagen). |
| `Secret` | Caja fuerte con llaves | Recetas secretas, contraseñas y tokens guardados bajo llave (codificados, no cifrados). |
| `emptyDir` | Bandeja desechable sobre la barra | Vive solo mientras vive el Pod; se borra junto con él. |
| `hostPath` | Estante fijo amarrado a esa mesa | Persiste en el nodo, pero si la bandeja se reprograma en otra mesa, no lo ve. |
| `PersistentVolume` (PV) | Bodega externa | Sacos de café permanentes que no dependen de ninguna bandeja o mesa concreta. |
| `PersistentVolumeClaim` (PVC) | Contrato/ticket de espacio en la bodega | Lo que pide el Pod (tamaño, modo de acceso); se enlaza (`Bound`) solo si hay un `PV` o `StorageClass` que calce. |
| `StorageClass` | Proveedor de bodegas por encargo | En vez de construir la bodega a mano, el clúster la fabrica sola en cuanto llega el contrato (`PVC`). |
| `StatefulSet` | Caja registradora numerada de cada sucursal | Cada réplica tiene nombre fijo (`mysql-0`, `mysql-1`) y su propia bodega privada, sin mezclarse con las demás. |
| Headless Service | Directorio interno con línea directa a cada caja | En vez de un mesero que reparte al azar, el directorio (DNS) da la dirección exacta de la caja pedida. |

## Comandos esenciales

```bash
kubectl apply -f manifiesto.yaml                                  # crear ConfigMap/Secret/PV/PVC/Pod/StatefulSet
kubectl get configmap,secret                                      # listar ConfigMaps y Secrets del namespace
kubectl get configmap <nombre> -o yaml                            # ver las claves reales que contiene el ConfigMap
kubectl get secret <nombre> -o jsonpath='{.data}'                 # ver las claves del Secret (valores en base64)
echo '<valor-base64>' | base64 -d                                 # decodificar un valor de Secret para comparar
kubectl describe pod <nombre>                                     # Events: CreateContainerConfigError, MountVolume.SetUp failed
kubectl get pv,pvc                                                 # estado Available / Bound / Pending de volúmenes y claims
kubectl describe pvc <nombre>                                      # por qué un PVC no hace Bound (StorageClass, tamaño, accessModes)
kubectl get storageclass                                           # qué StorageClass existen y cuál es la default
kubectl get statefulset,pods -l app=<label>                        # réplicas con nombre ordinal fijo (mysql-0, mysql-1...)
kubectl exec -it <pod> -- nslookup <servicio-headless>             # confirmar que el Headless Service resuelve IP por Pod
kubectl apply --dry-run=server -f manifiesto.yaml                  # validar el manifiesto sin tocar el clúster
```

## Retos rotos: qué investigar

Los 5 retos están en `semana-04-configuracion-almacenamiento/2.reto-roto/` del repo del curso (`Fundamentos-Kubernetes`). No se da la solución aquí; estas son pistas y comandos para diagnosticar por cuenta propia.

| Reto | Síntoma | Qué investigar |
| :--- | :--- | :--- |
| 01 — `01-configmap-clave-inexistente.yaml` | El Pod `barista-reto-01` nunca llega a `Running` (`CreateContainerConfigError`). | `kubectl describe pod barista-reto-01` (tabla `Events`); `kubectl get configmap menu-precios-cfg -o yaml` y compara cada clave real de `data` contra la que usa `configMapKeyRef.key` en el Pod. |
| 02 — `02-secret-base64-roto.yaml` | El Pod `caja-reto-02` no arranca (`CreateContainerConfigError`) al leer un `secretKeyRef`. | `kubectl get secrets` (¿existe un Secret con ese nombre exacto?); `kubectl describe secret <nombre>` para ver sus claves reales; compáralas contra `name` y `key` del `secretKeyRef` en el Pod. |
| 03 — `03-pvc-pendiente-storageclass.yaml` | `kubectl get pvc bodega-reto-03-pvc` queda en `Pending` indefinidamente. | `kubectl describe pvc bodega-reto-03-pvc` (`Events`); `kubectl get pv` (`storageClassName` y `capacity` del PV existente) y `kubectl get storageclass`; compara `storageClassName` y `resources.requests.storage` del PVC contra lo que realmente hay disponible. |
| 04 — `04-volumen-mountpath-roto.yaml` | `kubectl apply` rechaza el Pod de inmediato, sin crear ningún objeto. | Compara `spec.containers[0].volumeMounts[0].name` contra cada `name` dentro de `spec.volumes`; el API server exige que coincidan exactamente. |
| 05 — `05-configmap-volumen-roto.yaml` | El Pod `web-reto-05` queda atascado en `ContainerCreating`. | `kubectl describe pod web-reto-05` (`Events`: `MountVolume.SetUp failed`); `kubectl get configmap menu-html-reto-05 -o yaml` y compara la clave real de `data` contra el `items[].key` declarado en el volumen. |
