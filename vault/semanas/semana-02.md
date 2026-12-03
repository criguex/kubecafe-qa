**Estado:** resuelto — 4/4 retos; corrida completa `evidencias/semana-02/20261202-222806/` con 17 PASA y 0 FALLA, después de corregir un caso invertido del propio arnés (ver `docs/semana-02/NOTA.md`) — [PR #180](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/180)

# Semana 02 — Deployments

Anterior: [[semana-01]]. Vuelve a [[Home]]. Siguiente: [[semana-03]]. Bitácora: [[bitacora-semana-02]].

## Concepto

Jerarquía **Deployment → ReplicaSet → Pod**: nunca se despliegan Pods sueltos en producción; el `Deployment` declara el estado deseado y el `ReplicaSet` cuenta y repone Pods de verdad. Reconciliación continua (*desired* vs *actual state*) da la **autorreparación**: si un Pod se borra o un nodo falla, el controlador crea un reemplazo en milisegundos, siempre que el `ReplicaSet` reconozca sus Pods por las etiquetas correctas. `spec.selector.matchLabels` debe coincidir exactamente con `spec.template.metadata.labels`, o el Deployment no administra ningún Pod propio. Estrategias: `RollingUpdate` (por defecto, reemplazo progresivo con `maxSurge`/`maxUnavailable`) y `Recreate` (apaga todo antes de crear lo nuevo). `kubectl rollout undo` revierte a una revisión anterior si la nueva falla.

Guía completa: `docs/guias/semana-02-deployments.md`.

## Analogía KubeCafé

| Concepto técnico | En KubeCafé |
|---|---|
| `Deployment` | Orden de contratación permanente ("quiero siempre 3 baristas") |
| `ReplicaSet` | Supervisor de barra |
| Autorreparación | Reposición inmediata sin avisar al cliente |
| Rolling update | Cambio de receta sin cerrar la barra |
| `Recreate` | Cierre total y reapertura |
| Rollback | Volver a la receta anterior |

## Nota importante sobre la verificación de esta semana

La corrida automatizada del arnés (`qa/semana-02/run.sh`) coincidió con un **incidente de infraestructura**: el clúster Kind de un solo host se degradó por carga concurrente (Cilium caído, namespaces en `Terminating`). Esa corrida dio fallos espurios y **no se publica como veredicto**. Tras recuperar el clúster, se reverificaron los 4 retos en vivo, uno por uno:

| Reto | Verificación en vivo | Resultado |
|---|---|---|
| 01-deployment-selector-roto | `rollout status` del Deployment | 3/3 Ready |
| 02-deployment-imagen-caida-rollback | réplicas disponibles | 3/3 |
| 03-deployment-estrategia-invalida | `spec.strategy.type` | RollingUpdate |
| 04-deployment-yaml-identacion | réplicas disponibles | 2/2 |

El validador oficial del curso (`verificar-reto.sh criguex semana-02`) dio 4/4 OK, y los 4 manifiestos corregidos pasan `kubectl apply --dry-run=server`. Esta es una aplicación directa de [[oraculo-funcional]]: no se publicó la corrida con fallos espurios como veredicto; se volvió a comprobar contra el clúster real antes de reportar nada.

## Retos (síntoma esperado por el curso, según las guías de estudio)

### Reto 01 — deployment-selector-roto

El supervisor (ReplicaSet) no reconoce a sus propios baristas: `spec.selector.matchLabels` no coincide con las etiquetas reales del Pod/template, así que el Deployment cuenta cero Pods propios. Investigación: `kubectl describe deployment` (campo `Selector`) contra `kubectl get pods --show-labels`.

### Reto 02 — deployment-imagen-caida-rollback

Imagen inexistente fuerza `0/3 READY` con `ImagePullBackOff`; practicar el flujo completo de `kubectl set image` hacia la imagen rota, confirmar que las réplicas sanas previas siguen en pie, y `kubectl rollout undo`.

### Reto 03 — deployment-estrategia-invalida

`spec.strategy.type` con un valor que no es `RollingUpdate` ni `Recreate`; `kubectl apply --dry-run=server` da el mensaje exacto.

### Reto 04 — deployment-yaml-identacion

Indentación rota en `spec.template.spec` que el API server rechaza de inmediato; se corrige con `apiVersion: apps/v1` correcto y arreglando el bloque indentado.

## Evidencia y trazabilidad

- Nota de verificación: `docs/semana-02/NOTA.md` · Matriz: `docs/semana-02/matriz-trazabilidad.md`

Este es el ejemplo de referencia de [[oraculo-funcional]] para "cuando el entorno falla, no se reporta un veredicto espurio: se repite contra el oráculo real".
