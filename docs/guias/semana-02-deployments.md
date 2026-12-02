# Guía de estudio — Semana 02: Deployments

Fuentes: material oficial del curso (`semana-02-deployments/README.md`, `semana-02-deployments/2.reto-roto/README.md`), la analogía KubeCafé (`recursos/de-un-tinto-a-kubernetes.md`) y la verificación propia en [`docs/semana-02/NOTA.md`](../semana-02/NOTA.md) y [`docs/semana-02/matriz-trazabilidad.md`](../semana-02/matriz-trazabilidad.md).

Grabaciones de las sesiones en vivo: canal de YouTube [@CloudNativeColombia](https://www.youtube.com/@CloudNativeColombia). No hay marcas de tiempo propias verificadas para esta semana; no se inventan.

Nota sobre la verificación propia: la primera corrida automatizada del arnés de esta semana coincidió con un incidente de infraestructura en el clúster (Cilium caído, namespaces en `Terminating`) y dio fallos espurios que no se publican como veredicto. Tras recuperar el clúster, el validador oficial del curso (`verificar-reto.sh criguex semana-02`) dio 4/4 OK y los 4 manifiestos corregidos pasan `kubectl apply --dry-run=server`. Detalle completo en `docs/semana-02/NOTA.md`.

## Conceptos clave

- **Jerarquía Deployment → ReplicaSet → Pod:** nunca se despliegan Pods sueltos en producción; el `Deployment` declara el estado deseado y el `ReplicaSet` que administra es quien de verdad cuenta y repone Pods.
- **Reconciliación (*desired state* vs. *actual state*):** el controlador compara continuamente cuántas réplicas pide el `Deployment` contra cuántas hay realmente corriendo, y corrige la diferencia sin que nadie lo pida de nuevo.
- **Autorreparación (*self-healing*):** si se borra un Pod a mano o un nodo falla, el controlador crea un reemplazo en milisegundos, siempre que el `ReplicaSet` siga reconociendo sus Pods por las etiquetas correctas.
- **Selector inmutable:** `spec.selector.matchLabels` debe coincidir exactamente con `spec.template.metadata.labels`. Si no coinciden, el Deployment no administra ningún Pod propio (o el API server rechaza el cambio, según el caso).
- **Estrategias de actualización:**
  - `RollingUpdate` (por defecto): reemplazo progresivo controlado por `maxSurge` (cuántos Pods de más se permiten durante el cambio) y `maxUnavailable` (cuántos pueden faltar); permite cero tiempo de inactividad.
  - `Recreate`: apaga todos los Pods viejos antes de crear los nuevos; útil para migraciones de esquema o volúmenes exclusivos, pero con caída total mientras dura.
- **Rollback:** `kubectl rollout history` guarda revisiones; `kubectl rollout undo` (con o sin `--to-revision`) vuelve a una revisión anterior si la nueva falla (por ejemplo, una imagen que no existe).
- **Buenas prácticas de producción:** nunca `replicas: 1`; siempre definir `requests`/`limits`; configurar `readinessProbe` para que el rollout no envíe tráfico a un Pod que aún no está listo; evitar el tag `:latest` para poder hacer rollback de forma confiable.

## Tabla de la analogía KubeCafé

| Concepto técnico | En KubeCafé | Función |
| :--- | :--- | :--- |
| `Deployment` | Orden de contratación permanente | *"Quiero siempre 3 baristas con uniforme v1.0"*; también define cómo cambiar de uniforme sin cerrar la barra. |
| `ReplicaSet` | Supervisor de barra | Cuenta cuántos baristas hay en cada instante; si faltan, crea; si sobran, apaga. |
| Pod | Barista en servicio | El contenedor corriendo de verdad dentro del nodo. |
| Autorreparación (*self-healing*) | Reposición inmediata | Si un barista se resbala, el supervisor pone otro de inmediato sin avisarle al cliente. |
| Rolling update | Cambio de receta sin cerrar | Reemplaza baristas uno por uno con la receta nueva mientras los demás siguen atendiendo. |
| `Recreate` | Cierre total y reapertura | Apaga toda la barra antes de abrir con la receta nueva; para cambios que no admiten mezcla. |
| Rollback (`rollout undo`) | Volver a la receta anterior | Si el café nuevo salió amargo, se revierte a la versión anterior en segundos. |

## Comandos esenciales

```bash
kubectl apply -f deployment.yaml                                 # crea o actualiza el Deployment
kubectl get deployments                                           # réplicas deseadas vs. disponibles
kubectl get replicasets                                           # ReplicaSet que administra el Deployment
kubectl get pods -l app=<etiqueta> -o wide                        # Pods administrados y en qué nodo están
kubectl delete pod <nombre>                                        # borrar un Pod a propósito para ver self-healing
kubectl describe deployment <nombre>                               # selector, estrategia y eventos
kubectl rollout status deployment/<nombre>                        # seguir el progreso del rollout en vivo
kubectl rollout status deployment/<nombre> --timeout=15s          # con límite, para ver si el rollout se atasca
kubectl rollout history deployment/<nombre>                       # revisiones guardadas
kubectl rollout undo deployment/<nombre>                          # revertir a la revisión anterior
kubectl rollout undo deployment/<nombre> --to-revision=1          # revertir a una revisión específica
kubectl set image deployment/<nombre> <contenedor>=<imagen:tag>   # cambiar la imagen en caliente
kubectl get deploy <nombre> -o jsonpath='{.status.availableReplicas}'  # réplicas disponibles, medible de forma repetible
kubectl apply --dry-run=server -f deployment.yaml                  # validar el manifiesto sin tocar el clúster
```

## Retos rotos: qué investigar

Los 4 retos están en `semana-02-deployments/2.reto-roto/` del repo del curso (`Fundamentos-Kubernetes`). No se da la solución aquí; estas son pistas y comandos para diagnosticar por cuenta propia.

| Reto | Síntoma | Qué investigar |
| :--- | :--- | :--- |
| 01 — `01-deployment-selector-roto.yaml` | El Deployment se crea pero no administra los Pods que esperarías (o el `apply` lo rechaza, según la versión). | `kubectl describe deployment <nombre>` (campo `Selector`); `kubectl get pods --show-labels` para ver las etiquetas reales; compáralas contra `spec.selector.matchLabels` y `spec.template.metadata.labels` del manifiesto. |
| 02 — `02-deployment-imagen-caida-rollback.yaml` | `0/3 READY`, Pods en `ImagePullBackOff`. | `kubectl describe pod <nombre>` (tabla de `Events`, qué imagen y tag intentó descargar); `kubectl rollout status deployment/<nombre> --timeout=15s` para confirmar que el rollout no completa; practica el flujo completo: `kubectl set image` hacia una imagen rota, confirmar que las réplicas sanas previas sigan en pie, y `kubectl rollout undo`. |
| 03 — `03-deployment-estrategia-invalida.yaml` | El `apply` falla o el Deployment no toma la estrategia esperada. | `kubectl apply --dry-run=server -f 03-deployment-estrategia-invalida.yaml` y lee el mensaje exacto; revisa qué valores acepta `spec.strategy.type` (`RollingUpdate` o `Recreate`) y qué campos van anidados dentro de `rollingUpdate` según `kubectl explain deployment.spec.strategy --recursive`. |
| 04 — `04-deployment-yaml-identacion.yaml` | `kubectl apply` rechaza el manifiesto de inmediato. | `kubectl apply --dry-run=server -f 04-deployment-yaml-identacion.yaml`, corrige un problema a la vez; revisa el `apiVersion` correcto para `Deployment` (`apps/v1`) y la indentación del bloque `spec.template.spec`. |
