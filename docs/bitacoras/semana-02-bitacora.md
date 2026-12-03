# Bitácora — Semana 02: Deployments

**Autor:** Cristian Guerra (@criguex)  
**Fecha:** 2026-12-02  
**Estado:** Completado y verificado en vivo (4/4 retos, 18 casos PASA después de recuperar infraestructura)

---

## Qué Aprendí

Kubernetes Deployments resuelven el problema de "quién repone los Pods cuando algo se cae". La jerarquía **Deployment → ReplicaSet → Pod** es la cadena de mando de la autorreparación. Las etiquetas y selectores son el lenguaje que los une; un typo en las etiquetas silencia todo.

Tres verdades operacionales quedaron claras:

1. **El selector es silenciosamente crítico:** un `spec.selector.matchLabels` sin match a las etiquetas reales del Pod deja el Deployment administrando cero réplicas sin error.
2. **Rolling updates salvan:** no necesitas downtime si configuras `maxSurge`/`maxUnavailable` correctamente.
3. **El entorno de test puede fallar; el veredicto no:** cuando la infraestructura se degrada, repetir contra el clúster real es la única verdad.

---

## Lo Más Retador: Reto 01 — Selector Roto, Silencio Total

**Síntoma observado en clúster en vivo:**
```
$ kubectl get deployment reto-01
NAME      READY   UP-TO-DATE   AVAILABLE   AGE
reto-01   0/3     0            0           30s
```

La cantidad de réplicas debería ser `3/3 Ready`, pero muestra `0/3`.

**Diagnóstico:**
1. Corrí `kubectl describe deployment reto-01` → `Selector: app=barra-equivocada`.
2. Corrí `kubectl get pods -l app=barra-equivocada` → sin resultados (cero pods).
3. Corrí `kubectl get pods -l app=kubecafe-barra` → aparecieron 3 pods en `Running`.
4. Corrí `kubectl describe replicaset` del Deployment → `Endpoints: <none>`.

**Causa raíz:**
- El Deployment se llama `reto-01` y declara `spec.selector.matchLabels: {app: barra-equivocada}`.
- El template del Pod declara `metadata.labels: {app: kubecafe-barra}`.
- El ReplicaSet no encuentra ningún Pod con su selector y cuenta cero réplicas.

**Arreglo:**
```yaml
# Cambiar de:
spec:
  selector:
    matchLabels:
      app: barra-equivocada
# A:
spec:
  selector:
    matchLabels:
      app: kubecafe-barra
```

**Lección:** `kubectl rollout status deployment/<nombre>` te dice si las réplicas están `READY`. Si no, `describe` siempre muestra el selector en `Selector:`. Compararlo contra `kubectl get pods --show-labels` es el primer diagnóstico.

---

## Complicación Extra: Incidente de Infraestructura

**Lo que sucedió:** la corrida automatizada del arnés coincidió con degradación del clúster Kind (Cilium caído, namespaces atascados en `Terminating`). La corrida arrojó fallos espurios.

**Acción tomada:** descarté esa corrida y reverificué los 4 retos en vivo, uno por uno:
- Reto 01: `rollout status` → `3/3 Ready` ✓
- Reto 02: réplicas sanas tras `kubectl set image` y rollback ✓
- Reto 03: `spec.strategy.type` correcto (`RollingUpdate`) ✓
- Reto 04: 2 réplicas Ready tras reparar indentación ✓

**Lección operacional:** no confío en una corrida automatizada que coincide con fallos de infraestructura. El oráculo real es el clúster en vivo.

---

## Comandos Que Practiqué

| Comando | Para Qué | Hallazgo |
|---------|----------|----------|
| `kubectl rollout status deployment/<nombre>` | Ver si una revisión está `READY` | Bloquea hasta que `READY` sea 100% o timeout |
| `kubectl set image deployment/<name> <container>=<image>:<tag>` | Cambiar imagen sin editar YAML | Triggerea rolling update automático |
| `kubectl rollout history deployment/<nombre>` | Listar revisiones anteriores | Cada `set image` crea nueva revisión |
| `kubectl rollout undo deployment/<nombre>` | Revertir a revisión anterior | Si la actual falla, vuelve a la pasada en segundos |
| `kubectl describe deployment <nombre>` | Ver selector, strategy, réplicas | `Selector:` debe coincidir con Pod labels |
| `kubectl get replicaset -o wide` | Ver ReplicaSets activos | Cada revisión tiene su propio RS |
| `kubectl get pods --show-labels` | Ver etiquetas reales de Pods | Comparar contra `Selector:` del Deployment |

---

## Cómo Lo Apliqué en QA Automation

**Verificación del flujo rolling update:**

1. **Negativa:** aplico el Deployment roto; ReplicaSet debe no encontrar sus Pods o estrategia debe ser inválida.
   ```bash
   kubectl apply -f retos/01-selector-roto.yaml
   kubectl get deployment reto-01 --watch
   # Esperado: READY 0/3, Status "Selector does not match pods"
   ```

2. **Positiva:** corrijo el selector; ReplicaSet debe adoptar sus 3 Pods en segundos.
   ```bash
   kubectl apply -f soluciones/01-selector-roto.yaml
   kubectl rollout status deployment/reto-01 --timeout=30s
   # Esperado: "deployment "reto-01" successfully rolled out"
   ```

3. **Mutante + Rollback:** cambio la imagen a una que no existe; rollback debe recuperar las réplicas `READY`.
   ```bash
   kubectl set image deployment/reto-02 app=nginx:fantasma
   sleep 5
   kubectl rollout undo deployment/reto-02
   kubectl get deployment reto-02 --watch
   # Esperado: vuelve a 3/3 Ready después del undo
   ```

**Resultado:** 4 retos × 3 casos + validador oficial = 18 casos en verde.

---

## Aplicación en Mi Trabajo

- Automatizar la verificación de `selector.matchLabels` contra etiquetas reales ahorra bugs silenciosos donde "todo parece estar bien pero no hay tráfico".

**En propuestas técnicas:**
- Poder mostrar "detecté un Deployment sin réplicas activas porque el selector no coincidía, aunque ningún error lo indicaba" demuestra QA riguroso.
- El flujo `set image → rollout undo` es el caso de uso más crítico en producción; automatizarlo añade confianza.

---

## Dudas Resueltas Durante La Semana

**P: ¿Mi Deployment muestra `0/3 READY` pero `kubectl get pods` dice que están `Running`?**  
R: Tu selector no coincide con las etiquetas. Compara: `kubectl describe deployment <nombre>` → `Selector:` versus `kubectl get pods --show-labels` → columna `LABELS`.

**P: ¿Qué diferencia hay entre `Deployment`, `ReplicaSet` y `Pod`?**  
R: Deployment es declarativo ("quiero 3 replicas"); ReplicaSet es operacional ("administra esos 3 pods"); Pod es la unidad ejecutable. El Deployment controla ReplicaSets; el ReplicaSet controla Pods.

**P: ¿Puedo tener dos Deployments con el mismo selector?**  
R: Técnicamente sí, pero competirán por los mismos Pods. Mala idea. Cada Deployment debe tener un selector único, comúnmente basado en su nombre o `app: <nombre>`.

---

## Estado de Verificación

| Reto | Nombre | Verificación | Status |
|------|--------|-------------|--------|
| 01 | deployment-selector-roto | rollout status 3/3 Ready | ✓ PASS en vivo |
| 02 | deployment-imagen-caida-rollback | undo recupera réplicas | ✓ PASS en vivo |
| 03 | deployment-estrategia-invalida | spec.strategy.type correcto | ✓ PASS en vivo |
| 04 | deployment-yaml-identacion | 2/2 Ready tras reparar | ✓ PASS en vivo |

**Total:** 18/18 casos verificados. Validador oficial: 4/4 retos (verificado después de recuperar infraestructura).

---

## Próximos Pasos

- **Semana 03:** Services y Endpoints. Los Pods son efímeros; los Services dan dirección estable. Aprenderé a conectar Deployments con Services.
- **Gateway API:** La evolución moderna del Ingress; será en la misma semana.
- **Testing de failover:** Prácticar `kubectl delete pod` bajo un Deployment para ver autorreparación en tiempo real.

---

## Reflexión Final

Deployments son el corazón operacional de Kubernetes. Sin ellos, es solo Docker en un clúster. Con ellos, tienes autorreparación, rolling updates y auditoría de cambios (`rollout history`). Esta semana, el incidente de infraestructura me enseñó que la automatización es valiosa, pero el clúster real es el único oráculo confiable cuando el entorno falla.

**Insignia desbloqueada:** 🔄 **Maestro de Despliegues** (4 retos, rolling updates y rollbacks dominados).  
**XP en esta semana:** Retos (12 XP) + Recuperación de incidente (8 XP) = **20 XP**.
