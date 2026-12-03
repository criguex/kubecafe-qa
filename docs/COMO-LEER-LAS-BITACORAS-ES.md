# Cómo Leer las Bitácoras — Guía Principiante

Una **bitácora** es un diario técnico. Registra qué pasó, cuándo pasó, y por qué.

## ¿Qué es una Bitácora?

Una bitácora es un **documento donde registramos hallazgos**. Tiene:

1. **Cuándo:** Fecha y hora exacta
2. **Qué:** Qué problema encontramos
3. **Por qué:** La causa raíz
4. **Qué significa:** La lección

## Las 3 Secciones Principales

### Sección 1: El Resumen (Párrafo Corto)

```markdown
# Bitácora — Semana 00

Hallazgo: El validador oficial del curso pasa un Dockerfile roto.

Reto: 01-dockerfile-sin-daemon-off
Versión: nginx:alpine, Dockerfile sin "daemon off;"
Comportamiento: El contenedor arranca pero muere inmediatamente.
```

**¿Qué significa?**
- El validador dice "pasa" pero NO debería pasar
- El Dockerfile está roto
- El contenedor muere

### Sección 2: La Evidencia (Lo Que Vimos)

```markdown
## Evidencia

### Paso 1: Build
```bash
$ docker build -t test-01 .
...
Successfully built abc123
```

### Paso 2: Run
```bash
$ docker run -d test-01
c5f4e8b2a1
$ sleep 2
$ docker inspect --format='{{.State.Running}}' c5f4e8b2a1
false  ← PROBLEMA: Container muere
```

### Paso 3: Logs
```bash
$ docker logs c5f4e8b2a1
(sin salida = nginx se fue)
```
```

**¿Qué significa?**
- Levantamos la imagen
- El contenedor corre (ID: c5f4e8b2a1)
- Esperamos 2 segundos
- Preguntamos: "¿Estás corriendo?" Respuesta: **false** (muerto)
- Los logs están vacíos (Nginx nunca escribió nada)

### Sección 3: La Causa Raíz (Por Qué Pasó)

```markdown
## Causa Raíz

El Dockerfile tiene:
```dockerfile
CMD ["nginx"]
```

Nginx por defecto va a segundo plano (`daemon on`).
En Docker, si PID 1 muere, el contenedor muere.
```

**¿Qué significa?**
- Nginx intenta hacer: `daemon on`
- Cuando un proceso es daemon, se detiene (exit)
- El contenedor cree: "No hay nada que hacer" → muere

### Sección 4: La Lección (Qué Aprendemos)

```markdown
## Lección

Regla de Oro: PID 1 NO puede irse a segundo plano.

Si necesitas un proceso que se quede vivo:
```dockerfile
CMD ["nginx", "-g", "daemon off;"]
```

Ahora Nginx corre en FOREGROUND. El contenedor vive.
```

**¿Qué significa?**
- Para que un contenedor viva, el proceso principal debe correr en foreground
- Nginx tiene un flag especial: `-g "daemon off;"`
- Con eso, Nginx NO se va a background

---

## Leer una Bitácora Real: Paso a Paso

### Bitácora Semana 02

```markdown
# Bitácora — Semana 02 (Deployments)

Hallazgo: Un Deployment dice replicas: 5 pero solo levanta 3 Pods.

Reto: 02-deployment-sin-selector
Versión: nginx:latest
Comportamiento: Deployment stuck. 0/5 ready.
```

**Paso 1: ¿Cuál es el Problema?**
- Levanto un Deployment
- Digo "quiero 5 máquinas"
- Kubernetes dice "OK" pero solo levanta 3
- Las 5 nunca aparecen

**Paso 2: La Evidencia**

```bash
$ kubectl get deployment
NAME   READY   UP-TO-DATE   AVAILABLE
cafe   3/5     3            3

$ kubectl describe deployment cafe
Selector: app=cafe
...
Pods Status: 3 Active, 0 Waiting, 0 Succeeded, 0 Failed
```

**¿Qué significa?**
- Esperado: 5 Pods
- Real: 3 Pods
- El Deployment está "stuck"

**Paso 3: Buscar la Causa**

```bash
$ kubectl get pods -L app
NAME                  READY   STATUS    APP
cafe-abc123           1/1     Running   cafe       ← Levantado
cafe-def456           1/1     Running   cafe       ← Levantado
cafe-ghi789           1/1     Running   cafe       ← Levantado
```

Pregunta: "¿Por qué solo 3?" Miro el Deployment YAML:

```yaml
spec:
  replicas: 5
  selector:
    matchLabels:
      app: cafe
  template:
    metadata:
      labels:
        app: cafe-otra  ← PROBLEMA: No coincide
```

**¿Qué significa?**
- El Deployment busca Pods con etiqueta `app=cafe`
- Pero levanta Pods con etiqueta `app=cafe-otra`
- Encuentra 0 que coincidan
- Levanta 5 nuevos
- Pero luego ve que el selector no coincide con nada
- Se queda confundido
- Solo 3 Pods quedan vivos por coincidencia (antigua versión que sí tenía `app=cafe`)

**Paso 4: La Lección**

```markdown
Regla de Oro: Selector DEBE coincidir exactamente con labels.

Correcto:
```yaml
selector:
  matchLabels:
    app: cafe
template:
  labels:
    app: cafe  ← Mismo
```
```

---

## Las 7 Hallazgos Más Comunes

| Semana | Hallazgo | Síntoma | Causa |
|---|---|---|---|
| 00 | PID 1 en background | Contenedor muere | `nginx` sin `-g daemon off;` |
| 00 | ENV faltante | App falla | `ENV API_KEY` no existe |
| 01 | Imagen no existe | ImagePullBackOff | Typo |
| 02 | Selector ≠ label | 0/5 Pods | Mismatch |
| 03 | Service sin Endpoints | Tráfico perdido | Selector ≠ label |
| 04 | ConfigMap no existe | CreateContainerConfigError | No creado |
| 05 | Sin probes | Pods muertos reciben tráfico | Falta healthcheck |

---

## Cómo Leer Timestamps

Cada bitácora tiene timestamps (fechas y horas exactas):

```
2024-12-02T14:30:22Z — Negativa empieza
2024-12-02T14:30:35Z — Negativa termina (13 segundos)
2024-12-02T14:30:35Z — Positiva empieza
2024-12-02T14:30:49Z — Positiva termina (14 segundos)
2024-12-02T14:30:49Z — Mutante empieza
2024-12-02T14:31:02Z — Mutante termina (13 segundos)
```

**¿Por qué importa?**
- Cada ciclo debe ser rápido (< 20 segundos)
- Si tarda mucho, algo está lento
- Si faltan ciclos, algo se rompió

---

## Qué Hacer Si No Entiendes Una Bitácora

1. **Lee el Resumen** — ¿Cuál es el problema?
2. **Lee la Evidencia** — ¿Qué comandos se ejecutaron?
3. **Lee la Causa** — ¿Por qué pasó?
4. **Lee la Lección** — ¿Qué no debo hacer?

Si aún no entiendes, pregunta. Las bitácoras deben ser claras.

---

**Lectura recomendada:**
- Vuelve a: `/docs/ESCENARIOS-CON-EJEMPLOS-ES.md` (retos reales)
- Ver: `/vault/bitacoras/` (bitácoras completas del proyecto)
