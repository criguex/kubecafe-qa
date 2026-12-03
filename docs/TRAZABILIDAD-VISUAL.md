# Trazabilidad Visual — Reto → Síntoma → Causa → Arreglo → Lección
# Visual Traceability — Challenge → Symptom → Cause → Fix → Lesson

## Semana 00: Docker / Week 00: Docker

| Reto/Challenge | Síntoma/Symptom | Causa/Cause | Arreglo/Fix | Lección/Lesson |
|---|---|---|---|---|
| 01: Dockerfile sin daemon off | Contenedor muere / Container dies | PID 1 va a background / PID 1 goes to background | `CMD ["nginx", "-g", "daemon off;"]` | PID 1 nunca puede background / PID 1 must stay foreground |
| 02: ENV faltante / Missing ENV | App falla / App fails | Variable no existe / Variable doesn't exist | `ENV API_KEY="value"` | Variables deben declararse / Variables must be declared |
| 03: Puerto desalineado / Port misaligned | Conexión rechazada / Connection refused | Escucha en 127.0.0.1 / Listens on 127.0.0.1 | `app.run(host="0.0.0.0")` | Escucha en 0.0.0.0 / Listen on 0.0.0.0 |
| 04: Archivo no copiado / File not copied | Archivo falta / File missing | COPY no incluye / COPY doesn't include | `COPY . /app` | Copia explícita / Explicit copy |
| 05: Permisos incorrectos / Wrong permissions | Falta acceso / Access denied | Usuario sin permisos / User without permissions | `RUN chmod +x /app.sh` | Permisos deben ser explícitos / Permissions must be explicit |

---

## Semana 01: Pods / Week 01: Pods

| Reto/Challenge | Síntoma/Symptom | Causa/Cause | Arreglo/Fix | Lección/Lesson |
|---|---|---|---|---|
| 01: Imagen no existe / Image doesn't exist | ImagePullBackOff | Typo en nombre / Typo in name | Corregir nombre / Fix name | Nombres de imagen exactos / Exact image names |
| 02: Puerto conflictuado / Port conflict | Pod no arranca / Pod won't start | Dos Pods en mismo puerto / Two Pods on same port | Puerto diferente / Different port | Un puerto por Pod en nodo / One port per Pod per node |
| 03: Volumes sin montar / Volumes not mounted | Datos desaparecen / Data disappears | Falta volumeMount / Missing volumeMount | Añadir volumeMount / Add volumeMount | Volumes deben mountarse / Volumes must be mounted |
| 04: Recursos no suficientes / Insufficient resources | Pending / OOMKilled | Requests > disponibles / Requests > available | Bajar requests / Lower requests | Especificar recursos / Specify resources |

---

## Semana 02: Deployments / Week 02: Deployments

| Reto/Challenge | Síntoma/Symptom | Causa/Cause | Arreglo/Fix | Lección/Lesson |
|---|---|---|---|---|
| 01: Selector no coincide / Selector mismatch | 0/N Pods ready | Label ≠ selector | Label = selector | Selector debe coincidir / Selector must match |
| 02: Imagen no existe / Image doesn't exist | ImagePullBackOff en Pods | Typo en imagen / Image typo | Corregir imagen / Fix image | Validar imágenes / Validate images |
| 03: Rolling update mal / Bad rolling update | Downtime | maxSurge/maxUnavailable mal / Misconfigured | Ajustar valores / Adjust values | Configurar estrategia / Configure strategy |
| 04: Rollback no funciona / Rollback fails | Pods en error / Pods in error | Historial vacío / Empty history | Revisar revisión anterior / Check previous revision | Mantener historial / Keep history |

---

## Semana 03: Services / Week 03: Services

| Reto/Challenge | Síntoma/Symptom | Causa/Cause | Arreglo/Fix | Lección/Lesson |
|---|---|---|---|---|
| 01: Selector no coincide / Selector mismatch | Service sin Endpoints | Label Pod ≠ selector / Pod label ≠ selector | Label = selector | Service necesita Endpoints / Service needs Endpoints |
| 02: Puerto targetPort mal / Wrong targetPort | Tráfico perdido / Traffic lost | targetPort ≠ containerPort | targetPort = containerPort | Puerto destino debe ser correcto / Target port must match |
| 03: ClusterIP vs NodePort / Type mismatch | No puedo acceder / Can't access | Type: ClusterIP (solo interno) / Only internal | Type: NodePort / LoadBalancer | Tipo correcto por caso / Right type per case |
| 04: Ningún Endpoint / No Endpoints | Service existe pero aislado / Service is isolated | Selector vacío / Empty selector | Selector correcto / Correct selector | Service sin Endpoints = inútil / Service without Endpoints = useless |

---

## Semana 04: Configuración / Week 04: Configuration

| Reto/Challenge | Síntoma/Symptom | Causa/Cause | Arreglo/Fix | Lección/Lesson |
|---|---|---|---|---|
| 01: ConfigMap no existe / ConfigMap missing | CreateContainerConfigError | Olvidé crear ConfigMap / Forgot ConfigMap | `kubectl create configmap` | ConfigMap debe existir primero / ConfigMap must exist first |
| 02: Clave mal / Wrong key | Env var vacía / Env var empty | Nombre de clave incorrecto / Wrong key name | Clave correcta / Correct key | Claves son case-sensitive / Keys are case-sensitive |
| 03: Secret no existe / Secret missing | CreateContainerConfigError | Olvidé crear Secret / Forgot Secret | Crear Secret / Create Secret | Secret debe existir / Secret must exist |
| 04: Volumen mal montado / Volume mounted wrong | Archivo no existe / File doesn't exist | mountPath incorrecto / Wrong mountPath | mountPath correcto / Correct mountPath | mountPath debe ser absoluto / mountPath must be absolute |
| 05: Permisos de archivo / File permissions | Falta acceso / Access denied | permisos incorrectos / Wrong permissions | Chmod en Pod o container / Chmod in Pod/container | Permisos heredados de imagen / Permissions from image |

---

## Semana 05: Salud / Week 05: Health

| Reto/Challenge | Síntoma/Symptom | Causa/Cause | Arreglo/Fix | Lección/Lesson |
|---|---|---|---|---|
| 01: Sin livenessProbe / No liveness | Pods muertos siguen recibiendo tráfico / Dead Pods get traffic | No hay chequeo / No check | Agregar livenessProbe / Add livenessProbe | Liveness = ¿estás vivo? / Liveness = alive? |
| 02: Sin readinessProbe / No readiness | Tráfico en startup / Traffic during startup | No hay chequeo de listo / No readiness check | Agregar readinessProbe / Add readinessProbe | Readiness = ¿listo para tráfico? / Ready for traffic? |
| 03: Probe timeout / Timeout | Pods CrashLoopBackOff | Probe demasiado larga / Probe too long | Bajar timeoutSeconds / Lower timeout | Probes deben ser rápidas / Probes must be fast |
| 04: initialDelaySeconds bajo / Delay too short | Fallas iniciales / Initial failures | App no está lista / App not ready yet | Aumentar initialDelaySeconds / Increase delay | Esperar a que app esté lista / Wait for app readiness |

---

## Semana 06: Helm / Week 06: Helm

| Reto/Challenge | Síntoma/Symptom | Causa/Cause | Arreglo/Fix | Lección/Lesson |
|---|---|---|---|---|
| 01: Template incompleto / Incomplete template | Falta variable / Variable missing | Variable no en values / Variable not in values | Agregar a values.yaml / Add to values.yaml | Todas las variables en values / All variables in values |
| 02: values.yaml mal / Wrong values | Valores incorrectos / Wrong values | Typo o formato / Typo or format | Corregir formato / Fix format | YAML requiere formato correcto / YAML needs correct format |
| 03: Dependencias no satisfechas / Unmet deps | Falla instalación / Install fails | Dependencia faltante / Missing dependency | Satisfacer dependencia / Satisfy dependency | Dependencias deben existir / Dependencies must exist |
| 04: Release no actualiza / Release doesn't update | Cambios no reflejados / Changes not reflected | Olvidé hacer `helm upgrade` / Forgot upgrade | `helm upgrade` en lugar de install / Use upgrade not install | Upgrade vs Install / Upgrade vs Install |
| 05: Valores por defecto mal / Bad defaults | Comportamiento inesperado / Unexpected behavior | Valor default incorrecto / Wrong default | Valor correcto / Correct value | Defaults deben ser seguros / Defaults must be safe |
| 06: Namespace no especificado / No namespace | Instala en default / Installs in default | Olvidé `--namespace` / Forgot namespace | `helm install --namespace my-ns` | Especificar namespace siempre / Always specify namespace |

---

## Resumen: Las 7 Lecciones Universales
## Summary: The 7 Universal Lessons

| # | Lección/Lesson | Se Aplica A/Applies To | Riesgo Si No/Risk If Not |
|---|---|---|---|
| 1 | PID 1 no background / PID 1 no background | Docker, Pod | Contenedor muere / Container dies |
| 2 | Variables deben existir / Variables must exist | Docker, Pod, ConfigMap | App falla / App fails |
| 3 | Nombres exactos / Exact names | Imagen, Selector, Clave | No encuentra / Not found |
| 4 | Selector = Label / Selector = Label | Deployment, Service | 0 Pods, sin Endpoints / No Pods, no Endpoints |
| 5 | Configuración antes de Pod / Config before Pod | ConfigMap, Secret | CreateContainerConfigError |
| 6 | Probes requieren rápido / Probes need speed | Liveness, Readiness | CrashLoopBackOff, tráfico a Pods muertos / Dead Pod traffic |
| 7 | Especificar siempre / Always specify | Recursos, Namespace, Puertos | Comportamiento impredecible / Unpredictable behavior |

---

## Lectura Visual

**¿Cómo usar esta tabla?**

1. Encuentra tu síntoma en la columna "Síntoma/Symptom"
2. Lee la causa en "Causa/Cause"
3. Aplica el arreglo en "Arreglo/Fix"
4. Recuerda la lección en "Lección/Lesson"

**Ejemplo:**

- **Síntoma:** Contenedor muere / Container dies
- **Tabla:** Semana 00, Reto 01
- **Causa:** PID 1 va a background
- **Arreglo:** `daemon off;`
- **Lección:** PID 1 nunca background

---

**Recommended reading / Lectura recomendada:**
- Back / Vuelve a: `/docs/ESCENARIOS-CON-EJEMPLOS-ES.md` / `/docs/ESCENARIOS-CON-EJEMPLOS-EN.md`
- Reference / Referencia: `/docs/METRICAS-Y-EVIDENCIA-ES.md` / `/docs/METRICAS-Y-EVIDENCIA-EN.md`
