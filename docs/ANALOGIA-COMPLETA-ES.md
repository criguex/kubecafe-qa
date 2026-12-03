# La Analogía Completa: Café ↔ Kubernetes

Este documento mapea **cada cosa en Kubernetes a algo en una cafetería de verdad**. Si entiendes cómo funciona una cafetería, entiendes Kubernetes.

## El Viaje del Café (desde el grano hasta tu taza)

Imagina que tú eres el **dueño de una cafetería**. Aquí está cómo funciona, paso a paso:

### 1. El Grano de Café → Container Image

**En la cafetería:** Tienes un grano de café especial. Otros cafeteros quieren usarlo, así que lo empaquetas en bolsas selladas.

**En Kubernetes:** Tu código es como el grano. Lo empaquetas en una imagen Docker (como una bolsa sellada). Esa imagen tiene todo lo que tu app necesita: Python, librerías, archivos de configuración.

```dockerfile
# Esta "bolsa" contiene todo lo que necesita la app
FROM python:3.12-alpine
COPY app.py /app.py
CMD ["python", "app.py"]
```

**¿Por qué?** Porque cuando alguien necesita tu app, no quiere instalar todo manualmente. Recibe la bolsa, la abre, y listo.

---

### 2. El Moledor → Dockerfile

**En la cafetería:** Necesitas un moledor. Le dices: "Muele los granos, ponles agua caliente, cuela". El moledor sigue tus instrucciones exactas.

**En Kubernetes:** El Dockerfile es tu "receta de molido". Dice paso a paso cómo preparar el contenedor:

```dockerfile
FROM ubuntu:22.04              # Empezar desde este sistema operativo
RUN apt-get install python     # Instalar Python
COPY app.py /app.py            # Copiar el código
ENV APP_SECRET="xyz"           # Declarar una variable secreta
CMD ["python", "app.py"]       # Qué correr cuando arranque
```

Cuando ejecutas `docker build`, el moledor sigue cada paso y crea una bolsa (imagen) perfecta.

**¿Por qué es importante?** Si la receta es mala, la bolsa sale mala. Por eso probamos que el Dockerfile funciona (Semana 00).

---

### 3. La Máquina de Café → Pod

**En la cafetería:** Tienes máquinas de café en mostrador. Cada máquina:
- Funciona por sí sola
- Puede descomponerse
- Puedes reemplazarla por otra igual
- Puede tener un contenedor grande o pequeño

**En Kubernetes:** Un Pod es una máquina de café. Puede correr uno o más contenedores (procesos). La mayoría de Pods corren 1 contenedor.

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: cafe-01
spec:
  containers:
  - name: nginx
    image: nginx:alpine
    ports:
    - containerPort: 80
```

Esto dice: "Levanta una máquina llamada 'cafe-01', adentro corre Nginx en puerto 80".

**¿Por qué?** Porque Kubernetes necesita algo que pueda crear, destruir y reemplazar. El Pod es lo más pequeño que puedes hacer eso.

---

### 4. El Barista → kubelet

**En la cafetería:** El barista está de pie en la máquina. Vigila que:
- Tenga agua
- El café no queme
- Si falla, avisa al jefe
- Recibe órdenes del jefe

**En Kubernetes:** El kubelet es el barista de cada nodo. Es un proceso que:
- Corre el contenedor
- Lo vigila
- Si se apaga, lo reinicia
- Recibe órdenes del Scheduler

No interactúas con kubelet directamente, pero sin él, nada funciona.

---

### 5. El Mostrador → Service

**En la cafetería:** El mostrador es donde los clientes compran café. No les importa cuál máquina se lo hace, solo saben: "Voy al mostrador, pido un café, recibo un café".

**En Kubernetes:** El Service es el mostrador. Los clientes (otras apps) no hablan directamente con Pods. Hablan con el Service, que redistribuye el pedido a cualquier Pod disponible.

```yaml
apiVersion: v1
kind: Service
metadata:
  name: cafe-mostrador
spec:
  selector:
    app: cafe
  ports:
  - port: 80
    targetPort: 8080
  type: ClusterIP
```

Esto dice: "Levanta un mostrador. Cuando alguien llegue al puerto 80, envía el tráfico a cualquier Pod con etiqueta 'app: cafe' en puerto 8080".

**¿Por qué?** Porque los Pods van y vienen. El Service es estable. Es el "nombre" que los clientes conocen.

---

### 6. La Carta del Día → ConfigMap

**En la cafetería:** Cada mañana escribes una carta: qué cafés ofreces, precios, promociones. Los clientes la leen.

**En Kubernetes:** Un ConfigMap es la carta. Almacena información que tu app necesita:

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: cafe-menu
data:
  CAFE_TIPO: "espresso"
  CAFE_PRECIO: "5000"
  CAFE_TAMAÑO: "pequeño"
```

Tu app lee esto: "¿Hoy qué café ofreces?" Respuesta: espresso pequeño.

**¿Por qué?** Porque no quieres que el café cambie solo porque modificaste el Dockerfile. ConfigMap es el "cambio de configuración sin redibujar la bolsa".

---

### 7. La Receta Secreta → Secret

**En la cafetería:** Tienes una receta secreta que no quieres que nadie vea. La guardas en una caja cerrada con llave.

**En Kubernetes:** Un Secret es como esa caja. Almacena información sensible:

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: cafe-secreto
type: Opaque
data:
  API_KEY: YWJjZGVmZ2hpams=    # Base64 encodado (no es encriptación, solo ofuscación)
  DB_PASSWORD: cGFzc3dvcmQxMjM=
```

Tu app lee el Secret: "Dame la contraseña de la DB". Se la das sin que nadie la vea en logs.

**¿Por qué?** Porque passwords, tokens de API, certificados no deben estar en plain text. Secret es el "guardián de los datos sensibles".

---

### 8. Los Estantes → PersistentVolume

**En la cafetería:** Tienes estantes donde guardas tazas, café molido, azúcar. Los estantes están ahí aunque cambies de barista.

**En Kubernetes:** Un PersistentVolume es el almacenamiento. Cuando un contenedor muere, el PersistentVolume sigue ahí con los datos.

```yaml
apiVersion: v1
kind: PersistentVolume
metadata:
  name: cafe-estantes
spec:
  capacity:
    storage: 10Gi
  accessModes:
  - ReadWriteOnce
  hostPath:
    path: /data/cafe
```

Tu app dice: "Necesito guardar un archivo". El PersistentVolume lo guarda. Si la máquina de café se apaga, el archivo sigue ahí.

**¿Por qué?** Porque contenedores son efímeros. Si los datos desaparecen cuando muere, pierdes todo. PersistentVolume es "la memoria que no olvida".

---

### 9. El Jefe de Cocina → Deployment

**En la cafetería:** El jefe dice: "Quiero 5 máquinas de café corriendo. Si una se daña, levanta otra. Hoy actualizo el modelo de máquina; hazlo gradualmente para no interrumpir a los clientes".

**En Kubernetes:** Un Deployment es el jefe. Dice:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cafe-deployment
spec:
  replicas: 5              # 5 máquinas (Pods)
  selector:
    matchLabels:
      app: cafe
  template:
    metadata:
      labels:
        app: cafe
    spec:
      containers:
      - name: nginx
        image: nginx:1.20   # Versión 1.20
```

El Deployment:
- Levanta 5 Pods idénticos
- Si uno muere, levanta otro automáticamente
- Si cambias la imagen a `nginx:1.21`, reemplaza Pods gradualmente (rolling update)
- Si algo sale mal, puede rollback a la versión anterior

**¿Por qué?** Porque una sola máquina de café se daña. Necesitas múltiples. El Deployment es "el jefe que arregla solo los problemas".

---

### 10. El Dueño de la Franquicia → Helm

**En la cafetería:** Eres dueño de 100 cafeterías. Cada una tiene:
- 5 máquinas (Deployment)
- Un mostrador (Service)
- Una carta (ConfigMap)
- Una receta secreta (Secret)
- Estantes (PersistentVolume)

¿Vas a crear esto manualmente en cada cafetería? No. Usas un **template**.

**En Kubernetes:** Helm es el empaquetador. Dice: "Aquí está el template de una cafetería. Para levantarla en Ciudad A, usa valores de la Ciudad A. Para la Ciudad B, usa valores de la Ciudad B".

```yaml
# helm/values.yaml
cafe:
  replicas: 5
  imagen: nginx:1.20
  puerto: 80
  
mostrador:
  nombre: cafe-mostrador
  puerto: 80
```

Luego corres:
```bash
helm install cafe-bogota ./cafe-helm --values bogota-values.yaml
helm install cafe-medellin ./cafe-helm --values medellin-values.yaml
```

Ambas cafeterías funcionan, pero con valores diferentes.

**¿Por qué?** Porque copiar/pegar YAML 100 veces es error-prone. Helm es "el constructor de cafeterías".

---

## Tabla Resumida: Desde lo Real hasta Kubernetes

| Elemento Real | Concepto KubeCafé | En Kubernetes | Qué Hace | Archivo YAML |
|---|---|---|---|---|
| Grano de café | Grano (receta) | Container image | El "qué" hacemos | Dockerfile |
| Moledor | Moledor | Build system | Cómo lo preparamos | Dockerfile |
| Máquina | Máquina | Pod | Dónde corre | pod.yaml |
| Barista | Barista | kubelet | Quién lo cuida | (interno) |
| Mostrador | Mostrador | Service | Dónde lo sirven | service.yaml |
| Carta | Carta | ConfigMap | Qué ofrecemos | configmap.yaml |
| Receta secreta | Caja cerrada | Secret | Qué guardamos | secret.yaml |
| Estantes | Estantes | PersistentVolume | Dónde lo almacenamos | pv.yaml |
| Jefe de cocina | Jefe | Deployment | Quién organiza | deployment.yaml |
| Dueño de franquicia | Dueño | Helm | Quién empaqueta | Helm chart |

---

## El Flujo Completo: De la Idea al Cliente

```
1. Tienes una idea (hacer café)
   ↓
2. Escribes una receta (app.py)
   ↓
3. La empaques (Dockerfile) → imagen Docker
   ↓
4. Levantes una máquina (Pod) con esa imagen
   ↓
5. Cuelgues un mostrador (Service) enfrente
   ↓
6. Algunos clientes pidan café especial (ConfigMap)
   ↓
7. Otros necesiten acceso a datos secretos (Secret)
   ↓
8. Tus datos persisten en estantes (PersistentVolume)
   ↓
9. El jefe replica máquinas (Deployment) si una falla
   ↓
10. Empaquetas todo para otras ciudades (Helm)
   ↓
11. ¡Los clientes toman café! ✓
```

---

## Ejemplos Reales por Semana

### Semana 00: Docker (Moledor)

El reto: "El Dockerfile está roto". Significa que el moledor tiene una orden incorrecta.

**Dockerfile roto:**
```dockerfile
FROM nginx:alpine
CMD ["nginx"]  # ERROR: Nginx se va a segundo plano, contenedor muere
```

**Dockerfile arreglado:**
```dockerfile
FROM nginx:alpine
CMD ["nginx", "-g", "daemon off;"]  # Nginx en primer plano, contenedor vive
```

**Analogía:** Es como decirle al moledor "procesa el café en background". El moledor se va, ya no hay máquina funcionando.

---

### Semana 01: Pods (Máquina de Café)

El reto: "El Pod no arranca porque la imagen no existe".

**Pod roto:**
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: cafe-01
spec:
  containers:
  - name: app
    image: miapp:v99  # Imagen que no existe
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
    image: nginx:alpine  # Imagen que sí existe
```

**Analogía:** Es como pedirle al barista que levante una máquina modelo XYZ que no existe. No puede.

---

### Semana 02: Deployments (Jefe de Cocina)

El reto: "El Deployment dice que quiere 5 máquinas pero solo levanta 3".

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
        app: cafe-otra  # ERROR: La etiqueta no coincide con el selector
    spec:
      containers:
      - name: app
        image: nginx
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
        app: cafe  # OK: Coincide con selector
    spec:
      containers:
      - name: app
        image: nginx
```

**Analogía:** Es como el jefe dice "quiero 5 máquinas con etiqueta roja" pero levanta máquinas con etiqueta azul. No las cuenta.

---

### Semana 03: Services (Mostrador)

El reto: "El Service existe pero los clientes no llegan a los Pods".

**Service roto:**
```yaml
apiVersion: v1
kind: Service
metadata:
  name: cafe-mostrador
spec:
  selector:
    app: cafe-otra  # ERROR: No hay Pods con esta etiqueta
  ports:
  - port: 80
    targetPort: 8080
```

**Service arreglado:**
```yaml
apiVersion: v1
kind: Service
metadata:
  name: cafe-mostrador
spec:
  selector:
    app: cafe  # OK: Hay Pods con esta etiqueta
  ports:
  - port: 80
    targetPort: 8080
```

**Analogía:** Es como el mostrador redirige a máquinas que no existen. Los clientes se pierden.

---

### Semana 04: ConfigMap (Carta del Día)

El reto: "La app necesita saber qué café ofrecer hoy".

**ConfigMap:**
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: cafe-menu
data:
  CAFE_TIPO: "espresso"
  CAFE_PRECIO: "5000"
```

**Pod que lo usa:**
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: cafe-01
spec:
  containers:
  - name: app
    image: miapp:v1
    env:
    - name: CAFE_TIPO
      valueFrom:
        configMapKeyRef:
          name: cafe-menu
          key: CAFE_TIPO
```

**Analogía:** La app lee la carta y sirve lo que toca. Si cambias la carta, la app sirve algo diferente sin redibujar.

---

### Semana 05: Health (Doctor de la Cafetería)

El reto: "¿Cómo sabe Kubernetes si la máquina de café está realmente lista?"

**Pod con health checks:**
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: cafe-01
spec:
  containers:
  - name: app
    image: nginx
    livenessProbe:        # "¿Estás vivo?"
      httpGet:
        path: /
        port: 80
      initialDelaySeconds: 5
      periodSeconds: 10
    readinessProbe:       # "¿Estás listo para servir?"
      httpGet:
        path: /health
        port: 80
      initialDelaySeconds: 2
      periodSeconds: 5
```

**Analogía:** Es como el doctor chequea: "¿La máquina responde? ¿El agua calienta?" Si falla, llamamos al barista para que la repare.

---

### Semana 06: Helm (Franquicia)

El reto: "Levanta 10 cafeterías idénticas pero con valores diferentes".

**Helm values-bogota.yaml:**
```yaml
replicas: 10
imagen: cafe:v1.0
ciudad: bogota
puertoCafe: 80
```

**Helm values-medellin.yaml:**
```yaml
replicas: 15
imagen: cafe:v1.0
ciudad: medellin
puertoCafe: 8080
```

**Correr:**
```bash
helm install cafe-bog ./cafe --values values-bogota.yaml
helm install cafe-med ./cafe --values values-medellin.yaml
```

**Analogía:** Mismo template, diferentes ciudades, diferentes valores.

---

## Resumen: Las Reglas del Café ☕

1. **Grano (image):** Todos los ingredientes que necesitas
2. **Moledor (Dockerfile):** Receta para preparar
3. **Máquina (Pod):** Dónde corre
4. **Barista (kubelet):** Quién lo vigila
5. **Mostrador (Service):** Cómo acceden los clientes
6. **Carta (ConfigMap):** Qué ofreces hoy
7. **Secreto (Secret):** Qué guardas seguro
8. **Estantes (PersistentVolume):** Dónde guardas todo
9. **Jefe (Deployment):** Quién organiza las máquinas
10. **Franquicia (Helm):** Cómo replicas a otras ciudades

**Si entiendes el café, entiendes Kubernetes. ✓**

---

**Lectura recomendada:**
- Próximo: `/docs/ESCENARIOS-CON-EJEMPLOS-ES.md` (retos reales por semana)
- Luego: `/docs/ARQUITECTURA-VISUAL-ES.md` (cómo testamos esto)
