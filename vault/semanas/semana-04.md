**Estado:** resuelto — 5/5 retos, 17 PASA / 0 FALLA (dos corridas consecutivas) — [PR #184](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/184)

# Semana 04 — ConfigMaps, Secrets, Volúmenes y PV/PVC

Anterior: [[semana-03]]. Vuelve a [[Home]]. Siguiente: [[semana-05]]. Bitácora: [[bitacora-semana-04]].

## Concepto

**ConfigMap:** configuración no sensible, inyectada como variables (`configMapKeyRef`) o montada como archivo. Clave inexistente referenciada → `CreateContainerConfigError` antes de arrancar. **Secret:** igual, pero `data` guarda valores en **Base64** (codificado, no cifrado); `stringData` deja escribir en texto plano y Kubernetes lo codifica. **emptyDir** nace y muere con el Pod; **hostPath** sobrevive solo si el Pod recrea en el mismo nodo. **PersistentVolume/PersistentVolumeClaim:** el PVC pasa a `Bound` solo si encuentra un PV cuyo `storageClassName`, tamaño y `accessModes` coincidan; si no, queda `Pending` indefinidamente. **StorageClass** estática vs. dinámica: en estática, `storageClassName` es solo una etiqueta de coincidencia entre PV y PVC (no requiere que exista un objeto `StorageClass` real); en dinámica, un controlador real crea el PV al vuelo. Tres síntomas distintos de la misma familia de error: `CreateContainerConfigError` (clave inexistente en env), rechazo inmediato del API server (`volumeMounts.name` sin match), y `ContainerCreating` atascado (`MountVolume.SetUp failed`, clave inexistente en `items[].key` de un volumen).

Guía completa: `docs/guias/semana-04-configuracion-almacenamiento.md`.

## Analogía KubeCafé

| Concepto técnico | En KubeCafé |
|---|---|
| `ConfigMap` | Azúcar, canela y especias |
| `Secret` | Caja fuerte con llaves |
| `emptyDir` | Bandeja desechable sobre la barra |
| `hostPath` | Estante fijo amarrado a esa mesa |
| `PersistentVolume` | Bodega externa |
| `PersistentVolumeClaim` | Contrato/ticket de espacio en la bodega |
| `StorageClass` | Proveedor de bodegas por encargo |

## Retos

### Reto 01 — configmap-clave-inexistente

- **Síntoma:** Pod `barista-reto-01` en `Pending` / `CreateContainerConfigError`.
- **Diagnóstico:** `configmap "menu-precios-cfg" key "PRECIO_ESPRESSO" not found`; las claves reales son `PRECIO_TINTO` y `MONEDA`.
- **Causa raíz:** `configMapKeyRef.key: PRECIO_ESPRESSO` no existe en el ConfigMap.
- **Arreglo:** clave → `PRECIO_TINTO`.
- **Lección:** el objeto existe y el Pod lo referencia bien; solo una clave adentro está mal escrita — conviene mirar siempre el ConfigMap real antes de asumir la clave correcta.

### Reto 02 — secret-base64-roto

- **Síntoma:** mismo patrón, `CreateContainerConfigError`, pero por un Secret.
- **Diagnóstico:** `secret "secreto-inexistente" not found`; el Secret real se llama `credenciales-kubecafe`.
- **Causa raíz:** `secretKeyRef.name`/`key` no existen.
- **Arreglo:** `name` → `credenciales-kubecafe`, `key` → `API_TOKEN`.
- **Nota:** el reto se llama "base64-roto" pero usa `stringData` (Kubernetes codifica del lado del servidor); no había ningún base64 inválido escrito a mano. El fallo real es la referencia rota, no la codificación — se deja explícito para quien lo lea esperando depurar base64.

### Reto 03 — pvc-pendiente-storageclass

- **Síntoma:** `bodega-reto-03-pvc` en `Pending` indefinido.
- **Diagnóstico:** solo existen las StorageClass `standard` (dinámica) y `manual`; `ssd-ultra-inexistente` no existe.
- **Causa raíz (dos fallos independientes):** `storageClassName: ssd-ultra-inexistente` y `requests.storage: 50Gi` contra un PV de 1Gi.
- **Arreglo:** `storageClassName: manual`, `requests.storage: 1Gi`.
- **Lección:** en aprovisionamiento estático, `storageClassName`, `accessModes` y capacidad del PVC ≤ capacidad del PV deben coincidir todos a la vez; el PV es un recurso de clúster (no de namespace), hay que borrarlo explícitamente entre pruebas.

### Reto 04 — volumen-mountpath-roto

- **Síntoma:** `kubectl apply` falla de inmediato; el Pod nunca se crea.
- **Diagnóstico:** `spec.containers[0].volumeMounts[0].name: Not found: "datos-kubecafe"`.
- **Causa raíz:** el nombre del volumeMount no coincide con ningún `name` de `spec.volumes` (el real es `volumen-bodega`).
- **Arreglo:** mismo nombre en `volumeMounts` y `volumes`.
- **Lección:** fallo de validación de esquema, el más tajante: no queda ningún objeto parcial que limpiar.

### Reto 05 — configmap-volumen-roto

- **Síntoma:** `web-reto-05` atascado en `ContainerCreating` indefinidamente.
- **Diagnóstico:** `MountVolume.SetUp failed for volume "html-vol": references non-existent config key: menu.html`; la clave real es `pagina.html`.
- **Causa raíz:** `items[0].key: menu.html` no existe en el ConfigMap.
- **Arreglo:** clave → `pagina.html` (se conserva `path: index.html`).
- **Lección:** este fallo solo se ve en `describe`/`Events`, no en `kubectl get pod`; el kubelet nunca termina de montar, sin límite de tiempo.

## Nota de entorno (incidente, no es defecto del curso)

Durante la primera corrida (`20261202-144417`), un proceso ajeno creó un segundo clúster Kind en la misma máquina mientras corría el arnés; `kind create cluster` cambia el `current-context` compartido de `~/.kube/config`, y como el arnés no fijaba `--context`, la etapa `positiva` del reto 05 quedó consultando el clúster equivocado. Se corrigió el arnés para fijar `--context kind-kubecafe` en todas las llamadas a `kubectl`. El clúster real `kubecafe` nunca se degradó (verificado aparte con `--context` explícito). Dos corridas completas posteriores confirmaron `17 PASA / 0 FALLA`. Detalle completo en `docs/semana-04/hallazgos.md`.

## Evidencia y trazabilidad

- Hallazgos: `docs/semana-04/hallazgos.md` · Defectos (ninguno nuevo del curso): `docs/semana-04/defectos.md` · Matriz: `docs/semana-04/matriz-trazabilidad.md`
- Evidencia: `evidencias/semana-04/20261202-151010/`. `docs/semana-04/hallazgos.md` cita además una corrida `20261202-150325` (la primera completa tras corregir el arnés) que no quedó guardada en `evidencias/` de este repo; solo se referencia aquí la carpeta que sí existe. La corrida incompleta por el incidente de contexto (`20261202-144417`) tampoco está en el repo.

Ningún defecto nuevo del validador oficial esta semana (los 5 validadores exigen coincidencia exacta, sin el patrón de regex sin anclar de la semana 03). Ver comparación en [[validador-26-bugs]].
