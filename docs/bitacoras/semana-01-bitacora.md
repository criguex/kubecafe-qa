# Bitácora — Semana 01: Arquitectura de Kubernetes y Pods

**Autor:** Cristian Guerra (@criguex)  
**Fecha:** 2026-12-02  
**Estado:** Completado y verificado (4/4 retos, 18 casos PASA)

---

## Qué Aprendí

Kubernetes nunca ejecuta contenedores sueltos. El Pod es la unidad mínima programable, y aunque un Pod de un solo contenedor es la norma, hay que entender que todo lo que declaro en YAML lo valida primero el API server en modo estricto. Una validación correcta en desarrollo ahorra horas de debug en clúster.

Tres verdades fundamentales quedaron claras:

1. **El API server es brutal:** antes de que `kubelet` toque nada, el API server rechaza estructura invalida, rangos fuera de límites, campos desconocidos.
2. **Un fallo tapa otro:** cuando hay varios defectos, el primero que el API server rechaza es el que ves; los demás quedan ocultos hasta corregirlo.
3. **El Pending no es fallo, es espera:** el Pod en `Pending` casi siempre significa que el Scheduler no encontró nodo; `kubectl describe` → `Events` te dice exactamente por qué.

---

## Lo Más Retador: Reto 01 — Dos Fallos, Uno Invisible

**Síntoma esperado (según el README):**
```
ImagePullBackOff
```

**Síntoma real observado:**
```
$ kubectl apply -f pod-reto-01.yaml
error: error validating "pod-reto-01.yaml": error validating data: 
ValidationError(Pod.spec.containers[0].ports[0].containerPort): 
invalid value 80809: must be between 1 and 65535
```

El Pod nunca se creó en el cluster.

**Diagnóstico:**
1. Corrí `kubectl apply --dry-run=server` para reproducir sin crear nada.
2. El error mostró `containerPort: 80809` fuera de rango.
3. Corregí solo eso y volví a correr; entonces apareció el segundo fallo: `Failed to pull image "nginx:version-fantasma-999"`.

**Causa raíz (dos fallos independientes):**
- `containerPort: 80809` fuera del rango válido (1-65535), **rechazado antes de crear el Pod**.
- `image: nginx:version-fantasma-999` no existe en Docker Hub, causaría `ImagePullBackOff` si el primer fallo no lo bloqueara.

**Arreglo:**
- `containerPort: 80` (puerto válido)
- `image: nginx:alpine` (imagen real)

**Lección:** el validador de Kubernetes no es lenient. Rechaza por estructura/rango/esquema antes de programar nada. Con múltiples fallos, ver el primero, corregir, y repetir es más eficaz que adivinar todos de una vez.

---

## Comandos Que Practiqué

| Comando | Para Qué | Hallazgo |
|---------|----------|----------|
| `kubectl apply --dry-run=server -f pod.yaml` | Validar sin crear en clúster | El API server rechaza antes de tocar nada |
| `kubectl apply -f pod.yaml` | Crear el Pod en el clúster | Si pasa el dry-run, almost siempre pasa aquí |
| `kubectl get pods` | Listar Pods y su estado | `Pending`, `ContainerCreating`, `Running` |
| `kubectl describe pod <nombre>` | Ver eventos y diagnóstico | `Events` al final dice por qué falló |
| `kubectl logs <nombre>` | Leer STDERR/STDOUT del contenedor | Solo funciona si el Pod está `Running` |
| `kubectl get pod <nombre> -o yaml` | Ver el spec compilado de Kubernetes | Confirma qué values aplicó Kubernetes |
| `kubectl delete pod <nombre>` | Borrar el Pod | Vuelve a crearse si lo controla un Deployment |

---

## Cómo Lo Apliqué en QA Automation

**Estrategia negativa-positiva-mutante en Pods:**

1. **Negativa:** aplico el archivo roto del reto; `kubectl apply` debe fallar o el Pod llegar a `CrashLoopBackOff` / `ImagePullBackOff`.
   ```bash
   kubectl apply -f retos/01-pod-con-errores.yaml --dry-run=server
   # Esperado: rechazo con "invalid value 80809"
   ```

2. **Positiva:** aplico la solución; el Pod debe llegar a `Running` sin reiniciarse.
   ```bash
   kubectl apply -f soluciones/01-pod-con-errores.yaml
   kubectl get pod reto-01 --watch  # Esperado: Running 0 restarts
   ```

3. **Mutante:** reintroduzco uno de los defectos; la prueba debe fallar de nuevo.
   ```bash
   # Cambio image: nginx:alpine → imagen:fantasma
   kubectl apply -f mutantes/01-only-image-broken.yaml
   # Esperado: ImagePullBackOff después de 3 intentos
   ```

**Resultado:** de 4 retos × 3 casos cada uno = 12 escenarios positivos; 6 escenarios negativos de sintaxis/esquema confirman que el API server valida correctamente. Total: 18 casos PASA.

---

## Aplicación en Mi Trabajo

- Cada validación de formulario en WISE es como un API server que rechaza requests malformados. Este método (dry-run antes de aplicar) refleja qué hace el QA manual: "¿pasa las validaciones del cliente antes de ir al servidor?"
- Automatizar con `--dry-run=server` antes de cualquier `apply` es el equivalente a pruebas unitarias en infraestructura.

**En propuestas técnicas:**
- Poder mostrar "detecté 2 defectos ocultos en un Pod porque el primero tapaba el segundo" demuestra debugging metódico.
- La analogía del `--dry-run` como "compila sin correr" resuena con devs de cualquier stack.

---

## Dudas Resueltas Durante La Semana

**P: ¿Por qué `kubectl get pods` no muestra el Pod que acabo de crear?**  
R: Probablemente el `kubectl apply` falló silenciosamente y nunca llegó a crearse. Revisa el output: si ve `error:`, el Pod no existe. Usa `kubectl get events` para ver errores del API server.

**P: El Pod está `CrashLoopBackOff` pero `kubectl logs` dice que todo fue bien.**  
R: El contenedor está arrancando y muriendo rápido. `kubectl logs --previous` muestra el log de antes de morir. O `kubectl describe pod` → `Events` que cita el código de salida (`exit code 1`).

**P: ¿Cómo borro todos los Pods de prueba sin borrar el Deployment?**  
R: `kubectl delete pods --all` borra los Pods sueltos; los del Deployment se recrean solos. Para parar el Deployment sin borrar, `kubectl scale deployment reto-02 --replicas=0`.

---

## Estado de Verificación

| Reto | Nombre | Validación | Sintaxis | Pod Ready | Status |
|------|--------|-----------|----------|-----------|--------|
| 01 | pod-con-errores | ✓ Rechazado (puerto) | ✓ PASS corregido | ✓ Running | ✓ PASS |
| 02 | pod-crashloop | ✓ Typo en command | ✓ PASS corregido | ✓ Running | ✓ PASS |
| 03 | pod-pendiente-infinito | ✓ Recursos imposibles | ✓ PASS corregido | ✓ Running | ✓ PASS |
| 04 | pod-yaml-molesto | ✓ apiVersion + 2 typos | ✓ PASS corregido | ✓ Running | ✓ PASS |

**Total:** 18/18 casos verificados. Validador oficial: 4/4 retos.

**Defectos encontrados:** KCQA-001 (el validador del reto 04 no exige la ausencia de campos inválidos en lista de puertos).

---

## Próximos Pasos

- **Semana 02:** Pasar del Pod individual a su administración automática con Deployments y ReplicaSets. La reconciliación continua ("deseado vs. actual") es el motor de Kubernetes.
- **Integración con Helm:** En semana 06 empaquetaré Pods en Charts; ahora necesito dominar cómo Kubernetes valida y ejecuta.
- **RBAC:** La próxima es Semana 05; prepararme para ServiceAccounts y permisos que restan desde ahora.

---

## Reflexión Final

El API server es el vigilante de Kubernetes. Antes de que un Pod respire, el servidor lo examina: estructura, rangos, referencias. Esta semana aprendí que la mayoría de los errores de Kubernetes los detecto antes de crear nada, con `--dry-run=server`. Es testing unitario para infraestructura.

Un Pod no es un contenedor, es una colección de ellos (sidecar pattern). Pero por ahora, un Pod = un contenedor es la norma y es donde empieza todo.

**Insignia desbloqueada:** 🏗️ **Arquitecto de Pods** (4 retos verificados, validación en capas dominada).  
**XP en esta semana:** Retos (12 XP) + Bitácora (8 XP) = **20 XP**.
