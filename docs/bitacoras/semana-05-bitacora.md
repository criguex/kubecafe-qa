# Bitácora — Semana 05: Operación, Salud y Seguridad

**Autor:** Cristian Guerra (@criguex)  
**Fecha:** 2026-12-02  
**Estado:** Completado y verificado (4/4 retos, 19 casos PASA en dos corridas consecutivas)

---

## Qué Aprendí

Kubernetes no solo orquesta; también cuida la salud de los Pods y controla quién puede hacer qué. Probes deciden si un Pod es útil o debe reiniciarse. Límites de recursos previenen que un Pod monopolice. `securityContext` impone políticas de seguridad (como "no correr como root"). RBAC es el pasaporte: identidad + permisos. Tres verdades operacionales quedaron claras:

1. **Una `livenessProbe` apuntando a ruta equivocada mata contenedores sanos:** loop infinito de reiniciables.
2. **OOMKilled (código 137) requiere medición real:** no se adivina `limits.memory`.
3. **RBAC no da error si está mal; solo rechaza acciones:** hay que usar `kubectl auth can-i` para verificar.

---

## Lo Más Retador: Reto 01 — Probe a Ruta Equivocada, Reiniciables Infinitos

**Síntoma observado en clúster en vivo:**
```
$ kubectl get pod reto-01-probe
NAME            READY   STATUS    RESTARTS   AGE
reto-01-probe   0/1     Running   5          40s
```

La columna `RESTARTS` sube cada 3 segundos.

**Diagnóstico:**
1. `kubectl describe pod reto-01-probe` → `Liveness probe failed: HTTP probe failed with statuscode: 404`.
2. `kubectl logs reto-01-probe` → acceso logs normales de nginx (sin errores del contenedor).
3. `kubectl logs --previous reto-01-probe` → logs de la ejecución anterior, antes de morir.
4. Revisé el YAML: `livenessProbe.httpGet.path: /ruta-inexistente-999`.

**Causa raíz:**
- nginx solo responde `200` en `/`, `/index.html`, etc.
- El probe intenta `/ruta-inexistente-999` → `404`.
- Con `failureThreshold: 2` y `periodSeconds: 3`, al segundo fallo (6 segundos después del inicio) el kubelet mata el contenedor.
- Se reinicia inmediatamente y repite.

**Arreglo:**
```yaml
# Cambiar de:
livenessProbe:
  httpGet:
    path: /ruta-inexistente-999
# A:
livenessProbe:
  httpGet:
    path: /
```

**Lección:** `describe pod` → `Liveness probe failed` es la señal de verdad. Verifica manualmente con `kubectl exec -it <pod> -- curl -I http://localhost:80/<path>` qué rutas responden `200`.

---

## Complicación Extra: Reto 02 — OOMKilled, Dimensionamiento Requerido

**Síntoma observado:**
```
$ kubectl get pod reto-02-oom
NAME             READY   STATUS      RESTARTS   AGE
reto-02-oom      0/1     OOMKilled   1          20s
```

El contenedor muere con código `137` (Out of Memory).

**Diagnóstico:**
1. Revisé el código Python: reserva ~24Mi + overhead del intérprete.
2. El Deployment original tenía `limits.memory: 8Mi`.
3. 8Mi es insuficiente; el kernel lo mata.

**Arreglo:**
```yaml
resources:
  requests:
    memory: "32Mi"
  limits:
    memory: "32Mi"
```

**Verificación en vivo:** Pod llegó a `1/1 Running`, 0 restarts, 35 segundos de observación sin recaída.

**Lección:** Dimensionar `limits.memory` exige medir consumo real con `kubectl top pod <nombre>` (si Metrics Server está activo) o revisar el código. `32Mi` para un pequeño script Python es razonable; `8Mi` es una adivinanza fallida.

---

## Complicación Extra: Reto 04 — RBAC Silencioso

**Síntoma esperado:** Pod puede listar Pods.  
**Síntoma real:** `Forbidden`.

**Diagnóstico:**
```bash
kubectl auth can-i list pods --as=system:serviceaccount:default:auditor-reto-04
# Respuesta: no
```

**Causa raíz:** el `Role auditor-pods-role` declaraba `resources: ["configmaps"]` / `verbs: ["create"]`, sin relación a Pods.

**Arreglo:**
```yaml
# Cambiar de:
- resources: ["configmaps"]
  verbs: ["create"]
# A:
- resources: ["pods"]
  verbs: ["get", "list"]
```

**Lección:** RBAC no avisa si está mal; solo rechaza acciones. El diagnóstico correcto: `kubectl auth can-i <verbo> <recurso> --as=<SA>`. Revisar cada componente por separado (Role, RoleBinding, ServiceAccount).

---

## Comandos Que Practiqué

| Comando | Para Qué | Hallazgo |
|---------|----------|----------|
| `kubectl describe pod <nombre>` | Ver probes, límites, eventos | `Liveness probe failed` y `OOMKilled` aparecen aquí |
| `kubectl logs --previous <pod>` | Ver logs de la ejecución anterior | Si un Pod muere y se reinicia, `--previous` muestra qué pasó antes |
| `kubectl exec -it <pod> -- curl -I http://localhost:PORT/path` | Probar endpoint desde dentro | Verifica qué rutas responden 200 |
| `kubectl auth can-i <verbo> <recurso> --as=<SA>` | Simular permiso sin ejecutar | Responde `yes` o `no` sin escribir a etcd |
| `kubectl auth can-i list pods --list --as=<SA>` | Listar todos los permisos de un SA | Perspectiva general de qué puede hacer |
| `kubectl get role <nombre> -o yaml` | Ver reglas del Role | Verificar que `resources` y `verbs` sean correctos |
| `kubectl top pod <nombre>` | Ver consumo real de CPU/memoria | Requiere Metrics Server; ayuda a dimensionar `limits` |
| `kubectl set resources pod <name> --limits=memory=<M>` | Cambiar límites sin editar YAML | Útil para ajustar sobre la marcha |

---

## Cómo Lo Apliqué en QA Automation

**Verificación de probes, límites y RBAC:**

1. **Negativa:** aplico configuración rota; el Pod debe fallar o reiniciarse.
   ```bash
   kubectl apply -f retos/01-liveness-probe-ruta-rota.yaml --context kind-kubecafe2
   sleep 10
   RESTARTS=$(kubectl get pod reto-01-probe --context kind-kubecafe2 -o jsonpath='{.status.containerStatuses[0].restartCount}')
   [ "$RESTARTS" -gt 2 ] && echo "PASS: reiniciables detectados" || echo "FAIL"
   # Esperado: RESTARTS >= 2
   ```

2. **Positiva:** corrijo la ruta del probe; el Pod debe alcanzar `Running` sin reiniciarse.
   ```bash
   kubectl apply -f soluciones/01-liveness-probe-ruta-rota.yaml --context kind-kubecafe2
   kubectl wait --for=condition=ready pod/reto-01-probe --context kind-kubecafe2 --timeout=30s
   # Esperado: Pod Ready, 0 restarts adicionales
   ```

3. **Validación de RBAC:** confirmo que el ServiceAccount tiene permisos.
   ```bash
   kubectl auth can-i list pods --as=system:serviceaccount:default:auditor-reto-04 --context kind-kubecafe2
   # Esperado: yes
   ```

**Resultado:** 4 retos × 4-5 casos cada uno = 19 casos en verde (dos corridas consecutivas).

---

## Aplicación en Mi Trabajo

- El patrón "probe falso que mata el servicio" es exactamente lo que sucede cuando un health check apunta al endpoint equivocado en WISE. Las alertas salen porque el Pod se reinicia, pero la causa es el probe, no el servicio.
- La verificación de permisos (`kubectl auth can-i`) es el equivalente a auditar qué roles tiene un usuario en la base de datos. RBAC en Kubernetes es exactamente RBAC en SQL: identidad + tabla + verbo (SELECT, INSERT, etc.).
- Dimensionar correctamente `limits.memory` es un skill fundamental: en WISE, si configuro una cola que consume 500MB pero le doy 100MB, explota.

**En propuestas técnicas:**
- Poder mostrar "encontré 4 tipos de fallos en healthchecks, límites y RBAC, cada uno con síntoma distinto" demuestra QA profunda.
- El análisis de "cómo verifica RBAC sin escribir" (`--as` sin ejecutar) es sofisticado.

---

## Dudas Resueltas Durante La Semana

**P: ¿Cómo sé si mi contenedor está siendo reiniciado por OOMKilled o por probe?**  
R: `kubectl describe pod` → `Status`: si dice `OOMKilled` en `LastState`, fue por memoria. Si dice `Error` y los eventos mencionan "Liveness probe failed", fue por probe.

**P: ¿Los `requests` y `limits` deben ser iguales?**  
R: No. `requests` es lo que el Scheduler reserva garantizado (mínimo). `limits` es el tope duro (máximo). Si son iguales, el Pod obtiene una "clase de QoS" de `Guaranteed`. Es más seguro pero consume más recursos.

**P: ¿Puedo tener un Role que solo lea pods pero no eventos?**  
R: Sí. `resources: ["pods"]` y `verbs: ["get", "list"]` sin incluir `events` hace exactamente eso. Los permisos son granulares.

---

## Estado de Verificación

| Reto | Nombre | Verificación | Status |
|------|--------|-------------|--------|
| 01 | liveness-probe-ruta-rota | Reiniciables detectados en 10s | ✓ PASS |
| 02 | pod-oomkilled-limite-bajo | Pod Running tras aumentar limite | ✓ PASS |
| 03 | security-context-root-bloqueado | Cambio a imagen unprivileged | ✓ PASS |
| 04 | rbac-permisos-insuficientes | `kubectl auth can-i` → yes | ✓ PASS |

**Total:** 19/19 casos verificados. Validador oficial: 4/4 retos.

**Defectos encontrados:** KCQA-S05-01 (validador rechaza correcciones válidas de probe por regex sin anclar).

---

## Próximos Pasos

- **Semana 06:** Helm, el gestor de paquetes de Kubernetes. Los Charts son como blueprints de Deployments reutilizables.
- **Profundizar en Probes:** `startupProbe` para aplicaciones con arranque lento; entender la diferencia entre `initialDelaySeconds` y `periodSeconds`.
- **Gestión de múltiples contextos:** con la experiencia de semanas anteriores, automatizar deploys a múltiples clústeres.

---

## Reflexión Final

Operación en Kubernetes va más allá de orquestar Pods: es vigilancia (probes), control de recursos (limits), y gobernanza (RBAC). Esta semana me enseñó que los síntomas silenciosos (una probe equivocada que reinicia contenedores, RBAC que falla sin evento) son los más peligrosos en producción. Automatizar la verificación de estos es crítico.

**Insignia desbloqueada:** 🛡️ **Guardián de Operación** (4 retos, probes/límites/RBAC/seguridad dominados).  
**XP en esta semana:** Retos (12 XP) + Hallazgo de defecto del validador (8 XP) = **20 XP**.
