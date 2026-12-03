# Bitácora — Semana 04: ConfigMaps, Secrets, Volúmenes y Almacenamiento

**Autor:** Cristian Guerra (@criguex)  
**Fecha:** 2026-12-02  
**Estado:** Completado y verificado (5/5 retos, 17 casos PASA en dos corridas consecutivas)

---

## Qué Aprendí

Los Pods sin estado (stateless) son fáciles; los Pods con configuración y datos son realistas. ConfigMaps llevan configuración, Secrets guardan sensibles (en Base64, no cifrado), volúmenes dan acceso a archivos. Tres síntomas distintos esconden la misma familia de error: una clave inexistente en configuración.

Tres verdades de estado quedaron claras:

1. **Una clave inexistente ≠ error visible:** `CreateContainerConfigError` es silencioso; en logs apenas aparece.
2. **PVC pendiente puede ser culpa de tres cosas:** `storageClassName`, `accessModes`, o tamaño; el diagnóstico exige revisar los tres.
3. **El arnés puede fallar aunque los retos sean válidos:** cuando la infraestructura cambia contexto (`~/.kube/config`), la prueba corre en el clúster equivocado.

---

## Lo Más Retador: Reto 05 — Volumen con Clave Inexistente, Silencio Total

**Síntoma observado en clúster en vivo:**
```
$ kubectl get pod web-reto-05
NAME            READY   STATUS              RESTARTS   AGE
web-reto-05     0/1     ContainerCreating   0          45s
```

El Pod se queda `ContainerCreating` para siempre, sin llegar a `Running`.

**Diagnóstico:**
1. `kubectl logs web-reto-05` → (no hay logs, el contenedor nunca arrancó)
2. `kubectl describe pod web-reto-05` → `Events` al final:
   ```
   Warning  FailedMount  kubelet  ...
   MountVolume.SetUp failed for volume "html-vol": references non-existent config key: menu.html
   ```

**Causa raíz:**
- El volumen intenta montar una clave `menu.html` del ConfigMap.
- El ConfigMap real contiene `pagina.html`, no `menu.html`.
- El kubelet nunca termina de montar; el contenedor nunca arranca.

**Arreglo:**
```yaml
# En spec.volumes, cambiar:
- name: html-vol
  configMap:
    name: web-config
    items:
      - key: menu.html  # ✗ No existe
        path: index.html

# A:
      - key: pagina.html  # ✓ Clave real
        path: index.html
```

**Lección:** `describe pod` → `Events` es el único lugar donde aparece este error. No está en `kubectl logs`, no está en la descripción del Pod en su estado (`ContainerCreating` sin más). Hay que buscar en `Events`.

---

## Complicación Extra: Incidente de Cambio de Contexto

**Lo que sucedió:** durante la primera corrida, un proceso ajeno creó un segundo clúster Kind en la máquina. `kind create cluster` cambia el `current-context` compartido en `~/.kube/config`, y el arnés (que no fijaba `--context`) corrió la etapa positiva del reto 05 en el clúster equivocado.

**Acción tomada:** actualicé el arnés para fijar `--context kind-kubecafe` explícitamente en todas las llamadas a `kubectl`. Dos corridas posteriores confirmaron `17 PASA / 0 FALLA`.

**Lección operacional:** los arneses automatizados deben fijar contexto, namespace, y otros parámetros de entorno. No asumir que el entorno es el esperado.

---

## Comandos Que Practiqué

| Comando | Para Qué | Hallazgo |
|---------|----------|----------|
| `kubectl create configmap <nombre> --from-literal=KEY=VALUE` | Crear ConfigMap desde línea de comandos | Útil para testing rápido |
| `kubectl get configmap <nombre> -o yaml` | Ver contenido de ConfigMap | Verificar qué claves existen realmente |
| `kubectl create secret generic <nombre> --from-literal=KEY=VALUE` | Crear Secret | Base64 lo codifica automáticamente |
| `kubectl get secret <nombre> -o jsonpath='{.data}'` | Ver Secrets codificados | No los decodifica automáticamente |
| `kubectl apply -f deployment.yaml` | Aplicar Deployment con volúmenes | Si falla, describe dice dónde |
| `kubectl get pod -o jsonpath='{.items[*].metadata.name}'` | Listar todos los Pods | Útil en scripts de testing |
| `kubectl describe pod <nombre>` | Ver evento de fallo de mount | La verdad está en `Events`, no en `Status` |
| `kubectl exec -it <pod> -- cat /path/file` | Leer archivo dentro del contenedor | Verifica si el volumen se montó |

---

## Cómo Lo Apliqué en QA Automation

**Verificación de ConfigMaps, Secrets y volúmenes:**

1. **Negativa:** aplico el Deployment roto; el Pod debe fallar con `CreateContainerConfigError` o `ContainerCreating`.
   ```bash
   kubectl apply -f retos/01-configmap-clave-inexistente.yaml --context kind-kubecafe
   sleep 5
   kubectl get pod -n default --context kind-kubecafe | grep -q CreateContainerConfigError || echo "FAIL: esperaba CreateContainerConfigError"
   # Esperado: Pod en CreateContainerConfigError
   ```

2. **Positiva:** corrijo la clave en el ConfigMap o la referencia; el Pod debe llegar a `Running`.
   ```bash
   kubectl apply -f soluciones/01-configmap-clave-inexistente.yaml --context kind-kubecafe
   kubectl rollout status pod/barista-reto-01 --context kind-kubecafe --timeout=30s
   # Esperado: Pod Running, 0 restarts
   ```

3. **Validación de mount:** confirmo que el archivo dentro del contenedor existe.
   ```bash
   kubectl exec barista-reto-01 --context kind-kubecafe -- cat /config/PRECIO_TINTO
   # Esperado: valor del ConfigMap
   ```

**Resultado:** 5 retos × 3-4 casos cada uno = 17 casos en verde (dos corridas completas tras fijar el contexto).

---

## Aplicación en Mi Trabajo

- Los formularios que recopilan configuración (settings de agentes) son como ConfigMaps: si faltan campos requeridos, el agente no arranca.
- La automatización de "verificar que las claves en ConfigMap coincidan con lo que el contenedor espera" es el equivalente a trazabilidad de requirements.
- El patrón "clave inexistente → error silencioso" es exactamente lo que sucede en WISE si un campo de base de datos no existe y el query lo referencia.

**En propuestas técnicas:**
- Poder mostrar "encontré 3 fallos diferentes (ConfigMap vs. Secret vs. PVC) que causa síntomas distintos" demuestra debugging exhaustivo.
- La distinción entre "fallo durante validación" vs. "fallo durante mount" es sofisticada.

---

## Dudas Resueltas Durante La Semana

**P: ¿Cómo distinguo entre `CreateContainerConfigError` y `ContainerCreating` atascado?**  
R: `describe pod` → `Events`: si menciona `configMap` o `secret`, es `CreateContainerConfigError`. Si menciona `MountVolume.SetUp failed`, es `ContainerCreating` atascado.

**P: ¿Los Secrets en Kubernetes están cifrados?**  
R: No. Base64 es codificación, no cifrado. Kubernetes los guarda así en `etcd` sin cifrar por defecto (se puede activar encryption-at-rest como política adicional). Trata los Secrets como si fueran públicos.

**P: ¿Cuál es la diferencia entre `emptyDir` y `hostPath`?**  
R: `emptyDir` nace con el Pod y muere con él; `hostPath` persiste en el nodo (si el Pod se recrea en otro nodo, no ve el archivo). En pruebas usa `emptyDir`; para estado real usa PersistentVolume.

---

## Estado de Verificación

| Reto | Nombre | Verificación | Status |
|------|--------|-------------|--------|
| 01 | configmap-clave-inexistente | Pod CreateContainerConfigError | ✓ PASS |
| 02 | secret-base64-roto | Pod CreateContainerConfigError | ✓ PASS |
| 03 | pvc-pendiente-storageclass | PVC en Pending, se corrige | ✓ PASS |
| 04 | volumen-mountpath-roto | Rechazo de API server | ✓ PASS |
| 05 | configmap-volumen-roto | Pod ContainerCreating atascado | ✓ PASS |

**Total:** 17/17 casos verificados. Validador oficial: 5/5 retos (tras fijar contexto).

**Incidente documentado:** cambio de contexto en `~/.kube/config` durante la primera corrida; solucionado con `--context` explícito en arnés.

---

## Próximos Pasos

- **Semana 05:** Operación, salud y seguridad. Probes, límites de recursos, `securityContext`, RBAC. Los Pods sanos responden a preguntas; los Pods seguros no corren como root.
- **Testing de PersistentVolumes:** Automatizar flujos de bind de PVC contra PV para verificar que las clases se alineen.
- **Secretos en producción:** Investigar gestores de secretos (HashiCorp Vault, etc.) para no guardar Base64 en manifiestos.

---

## Reflexión Final

Configuración y estado son los ejes reales de Kubernetes en producción. Los retos anteriores (Pods, Deployments, Services) mostraban orquestación; esta semana muestra que sin ConfigMap, Secret y almacenamiento, no hay aplicación real. Los síntomas silenciosos (`CreateContainerConfigError` sin logs, `ContainerCreating` atascado) exigen QA obsesivo: revisar `Events` siempre.

**Insignia desbloqueada:** 💾 **Guardián de Estado** (5 retos, ConfigMaps/Secrets/volúmenes dominados, incidente resuelto).  
**XP en esta semana:** Retos (15 XP) + Resolución de incidente de contexto (5 XP) = **20 XP**.
