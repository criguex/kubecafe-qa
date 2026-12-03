# Los 7 Retos de KubeCafé — Escenarios Reales con Ejemplos

Este documento explica cada semana del curso con ejemplos reales de lo que pasa cuando algo está roto.

## Semana 00: Docker — De Código a Caja (Moledor)

### ¿Qué problema resolvemos?

Tienes código Python que funciona en tu máquina. ¿Cómo lo empaques para que funcione en cualquier máquina?

### Reto 1: Dockerfile sin `daemon off;`

**Síntoma:** Levantamos un contenedor Nginx y... se apaga inmediatamente.

**Dockerfile roto:**
```dockerfile
FROM nginx:alpine
CMD ["nginx"]
```

**¿Por qué falla?** Nginx intenta ir a segundo plano (`daemon on` es el default). Cuando un proceso va a segundo plano en PID 1, el contenedor cree que no hay nada que hacer y se detiene.

**Dockerfile arreglado:**
```dockerfile
FROM nginx:alpine
CMD ["nginx", "-g", "daemon off;"]
```

**¿Por qué funciona?** Nginx ahora corre en primer plano (PID 1). El contenedor sigue vivo.

**Qué aprende:** PID 1 no puede irse a segundo plano o el contenedor muere.

---

### Reto 2: Variable de entorno faltante

**Síntoma:** La app empieza pero falla cuando intenta usar `API_KEY`.

**Dockerfile roto:**
```dockerfile
FROM python:3.12-alpine
COPY app.py /app.py
CMD ["python", "app.py"]
```

**¿Por qué falla?** `app.py` hace `api_key = os.getenv("API_KEY")` y obtiene `None`. Luego falla cuando intenta usarla.

**Dockerfile arreglado:**
```dockerfile
FROM python:3.12-alpine
COPY app.py /app.py
ENV API_KEY="secret123"
CMD ["python", "app.py"]
```

**¿Por qué funciona?** Ahora `API_KEY` existe. `os.getenv("API_KEY")` retorna `"secret123"`.

**Qué aprende:** Variables de entorno deben estar declaradas (ENV) o pasadas al correr (`docker run -e`).

---

### Reto 3: Puerto y host desalineados

**Síntoma:** Dentro del contenedor escucho en `127.0.0.1:5000`. Docker mapea `5000:5000`. Pero desde afuera no puedo conectar.

**app.py roto:**
```python
app.run(host="127.0.0.1", port=5000)  # Solo escucha en localhost
```

**¿Por qué falla?** Cuando haces `docker run -p 5000:5000`, Docker mapea el puerto pero desde afuera envías a `localhost:5000`. La máquina host no puede alcanzar `127.0.0.1` dentro del contenedor.

**app.py arreglado:**
```python
app.run(host="0.0.0.0", port=5000)  # Escucha en todas las interfaces
```

**¿Por qué funciona?** `0.0.0.0` significa "escucha en todos los puertos de la máquina". Ahora Docker puede redirigir tráfico desde afuera.

**Qué aprende:** Escuchar en `127.0.0.1` dentro de un contenedor no funciona para tráfico externo.

---

## Semana 01: Pods — Máquina de Café Individual

### ¿Qué problema resolvemos?

Ya tienes una imagen Docker. ¿Cómo la ejecutas en Kubernetes?

### Reto 1: Imagen que no existe

**Pod roto:**
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: cafe-01
spec:
  containers:
  - name: app
    image: miapp:v99  # Esta imagen no existe
```

**Síntoma:** `kubectl get pods` muestra estado `ImagePullBackOff`.

**Diagnóstico:**
```bash
kubectl describe pod cafe-01
# "Failed to pull image "miapp:v99": rpc error: code = Unknown"
```

**Pod arreglado:**
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: cafe-01
spec:
  containers:
  - name: app
    image: nginx:alpine  # Imagen que existe
```

**Qué aprende:** Kubernetes descarga la imagen. Si no existe, el Pod nunca arranca.

---

### Reto 2: Puerto conflictuado

**Pod roto:**
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: cafe-01
spec:
  containers:
  - name: app
    image: nginx:alpine
    ports:
    - containerPort: 80  # Declaro pero no es suficiente
```

**Síntoma:** El Pod arranca pero otro Pod en el mismo nodo también intenta usar puerto 80. Conflicto.

**Pod arreglado:**
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: cafe-01
spec:
  containers:
  - name: app
    image: nginx:alpine
    ports:
    - containerPort: 8080  # Uso puerto diferente
```

**Qué aprende:** Dentro de un nodo, dos Pods no pueden usar el mismo puerto.

---

## Semana 02: Deployments — Jefe de Cocina

### ¿Qué problema resolvemos?

¿Cómo replicamos máquinas? ¿Qué pasa si una se daña?

### Reto 1: Selector no coincide

**Deployment roto:**
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cafe
spec:
  replicas: 5
  selector:
    matchLabels:
      app: cafe
  template:
    metadata:
      labels:
        app: cafe-otra  # ERROR: No coincide con selector
    spec:
      containers:
      - name: app
        image: nginx
```

**Síntoma:** `kubectl get pods` muestra 0 Pods. `kubectl get deployment cafe` muestra `0/5 ready`.

**Diagnóstico:**
```bash
kubectl describe deployment cafe
# "0 Pods match selector. Expected 5."
```

**Deployment arreglado:**
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cafe
spec:
  replicas: 5
  selector:
    matchLabels:
      app: cafe
  template:
    metadata:
      labels:
        app: cafe  # OK: Coincide
    spec:
      containers:
      - name: app
        image: nginx
```

**Qué aprende:** El selector debe coincidir exactamente con las etiquetas (labels) de los Pods.

---

### Reto 2: Imagen que no existe

**Deployment roto:**
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cafe
spec:
  replicas: 5
  selector:
    matchLabels:
      app: cafe
  template:
    metadata:
      labels:
        app: cafe
    spec:
      containers:
      - name: app
        image: miapp:v99  # No existe
```

**Síntoma:** Pods en estado `ImagePullBackOff`.

**Deployment arreglado:**
```yaml
        image: nginx:latest  # Imagen válida
```

**Qué aprende:** Un Deployment es solo un "orquestador". Si la imagen es mala, los Pods fallan.

---

## Semana 03: Services — Mostrador

### ¿Qué problema resolvemos?

¿Cómo acceden los clientes (otras apps) a nuestros Pods?

### Reto 1: Selector no coincide

**Service roto:**
```yaml
apiVersion: v1
kind: Service
metadata:
  name: cafe-svc
spec:
  selector:
    app: cafe-otra  # ERROR: No hay Pods con esta etiqueta
  ports:
  - port: 80
    targetPort: 8080
```

**Síntoma:** Service existe pero `kubectl get endpoints cafe-svc` muestra lista vacía.

**Service arreglado:**
```yaml
apiVersion: v1
kind: Service
metadata:
  name: cafe-svc
spec:
  selector:
    app: cafe  # OK: Coincide con Pods
  ports:
  - port: 80
    targetPort: 8080
```

**Qué aprende:** Service sin Endpoints = nadie recibe el tráfico.

---

## Semana 04: ConfigMap — Carta del Día

### ¿Qué problema resolvemos?

¿Cómo cambiamos configuración sin redibujar la imagen?

### Reto 1: ConfigMap no creado

**Pod que lo usa:**
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: cafe
spec:
  containers:
  - name: app
    image: nginx
    env:
    - name: CAFE_TIPO
      valueFrom:
        configMapKeyRef:
          name: cafe-menu  # ConfigMap no existe
          key: CAFE_TIPO
```

**Síntoma:** Pod en estado `CreateContainerConfigError`.

**Arreglo 1: Crear el ConfigMap**
```bash
kubectl create configmap cafe-menu --from-literal=CAFE_TIPO=espresso
```

**Pod arreglado:**
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: cafe-menu
data:
  CAFE_TIPO: "espresso"
---
apiVersion: v1
kind: Pod
metadata:
  name: cafe
spec:
  containers:
  - name: app
    image: nginx
    env:
    - name: CAFE_TIPO
      valueFrom:
        configMapKeyRef:
          name: cafe-menu
          key: CAFE_TIPO
```

**Qué aprende:** ConfigMap debe existir antes que el Pod que lo usa.

---

## Semana 05: Health — Doctor de la Cafetería

### ¿Qué problema resolvemos?

¿Cómo sabe Kubernetes si un Pod está realmente listo?

### Reto 1: Sin probes

**Pod sin probes:**
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: cafe
spec:
  containers:
  - name: app
    image: nginx
```

**Síntoma:** Service lo envía tráfico incluso si Nginx está crasheando.

**Pod arreglado:**
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: cafe
spec:
  containers:
  - name: app
    image: nginx
    livenessProbe:
      httpGet:
        path: /
        port: 80
      periodSeconds: 10
      failureThreshold: 3
    readinessProbe:
      httpGet:
        path: /
        port: 80
      periodSeconds: 5
      failureThreshold: 2
```

**Qué aprende:** Liveness = "¿estás vivo?" (si no, reinicia). Readiness = "¿estás listo?" (si no, no envíes tráfico).

---

## Semana 06: Helm — Franquicia

### ¿Qué problema resolvemos?

¿Cómo replicamos la misma infraestructura en 100 ciudades con valores diferentes?

### Reto 1: Template incompleto

**values.yaml:**
```yaml
replicas: 5
image: nginx:1.20
puerto: 80
```

**template deployment.yaml:**
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cafe-{{ .Values.ciudad }}
spec:
  replicas: {{ .Values.replicas }}
  selector:
    matchLabels:
      app: cafe
  template:
    metadata:
      labels:
        app: cafe
    spec:
      containers:
      - name: app
        image: {{ .Values.image }}
        ports:
        - containerPort: {{ .Values.puerto }}
```

**Reto:** `ciudad` no está en values.yaml.

**values.yaml arreglado:**
```yaml
ciudad: bogota
replicas: 5
image: nginx:1.20
puerto: 80
```

**Para otra ciudad:**
```bash
helm install cafe-med ./helm --set ciudad=medellin --set replicas=10
```

**Qué aprende:** Helm reutiliza templates con valores diferentes.

---

## Tabla Resumen: Los 7 Retos Principales

| Semana | Reto | Síntoma | Causa | Arreglo |
|---|---|---|---|---|
| 00 | PID 1 en background | Contenedor muere | `nginx` sin flags | `nginx -g daemon off;` |
| 00 | ENV faltante | App falla | `ENV API_KEY` no existe | Agregar `ENV` en Dockerfile |
| 00 | Host desalineado | Conexión rechazada | Escucha en `127.0.0.1` | `0.0.0.0` |
| 01 | Imagen no existe | ImagePullBackOff | Typo en nombre | Corregir nombre |
| 02 | Selector no coincide | 0/5 Pods | Label ≠ selector | Que coincidan |
| 03 | Service sin Endpoints | Tráfico perdido | Selector no coincide | Corregir selector |
| 04 | ConfigMap no existe | CreateContainerConfigError | Falta crear | `kubectl create configmap` |
| 05 | Sin probes | Tráfico a Pods muertos | No hay chequeos | Agregar livenessProbe |
| 06 | Template incompleto | Falta valor | Variable no definida | Completar values.yaml |

---

## Cómo Probamos Esto

Para cada reto hacemos **3 pruebas:**

1. **Negativa:** El archivo roto debe fallar
2. **Positiva:** El archivo arreglado debe funcionar
3. **Mutante:** Rompemos el arreglado y debe fallar

**Ejemplo para Reto 00-01:**

```bash
# Negativa: Dockerfile roto, contenedor debe morir
docker run -d kcqa-00-01-orig && sleep 2 && docker inspect --format "{{.State.Running}}"
# Esperado: false (muere)

# Positiva: Dockerfile arreglado, contenedor vive
docker run -d kcqa-00-01-fix && sleep 2 && docker inspect --format "{{.State.Running}}"
# Esperado: true (vive)

# Mutante: Volvemos CMD a ["nginx"], debe morir
docker run -d kcqa-00-01-mut && sleep 2 && docker inspect --format "{{.State.Running}}"
# Esperado: false (muere) — ¡Nuestra prueba detectó el cambio!
```

---

**Lectura recomendada:**
- Vuelve a: `/docs/ANALOGIA-COMPLETA-ES.md` (entender conceptos)
- Próximo: `/docs/ARQUITECTURA-VISUAL-ES.md` (cómo testamos esto formalmente)
