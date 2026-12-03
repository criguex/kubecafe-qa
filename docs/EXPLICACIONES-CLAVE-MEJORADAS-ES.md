# Explicaciones Clave de Kubernetes para Niños de 12+

Una guía clara sin jargón técnico circular. Cada concepto tiene: analogía, explicación técnica, ejemplo y solución.

---

## 1. ¿Qué es PID 1?

### El concepto
El proceso con PID 1 es el **primero que corre** en el contenedor (como el "jefe" del contenedor).

### La analogía
Imagina una cafetería:
- El **gerente es PID 1** (el primero en llegar, el responsable de todo)
- Si el gerente se va → la cafetería **cierra COMPLETO**
- Todos se tienen que ir (meseros, baristas, clientes)

### La técnica
- Si PID 1 se muere → el contenedor se apaga COMPLETO
- Todos los otros procesos también mueren (aunque quieran seguir vivos)
- Analogía técnica: Es como desenchufar la máquina de café directamente

### Ejemplo real
```bash
# MALO: bash es PID 1, app corre en background
docker run mi-imagen bash -c "python app.py &"
# → bash termina rápido → contenedor se apaga → app no tiene tiempo de correr

# BUENO: app es PID 1, ocupa el primer plano
docker run mi-imagen python app.py
# → app es PID 1 → Kubernetes vigila, si se muere reinicia
```

### Cómo arreglarlo
✓ Haz que tu app sea **PID 1** directamente (no la escondas en background)
✓ Si necesitas múltiples procesos, usa **systemd** o **supervisord** como PID 1

---

## 2. ¿Qué es un daemon?

### El concepto
Un "daemon" es un proceso que corre **invisible**, en segundo plano, **SIN ocupar la terminal**.

### La analogía
En una cafetería hay dos tipos de trabajadores:
- **Meseros visibles**: toman órdenes, hablan con clientes → ocupan espacio
- **Personal en la cocina**: cocinan en segundo plano, nadie los ve → son como daemons

### La técnica
- Cuando un proceso es "daemon on" → quiere correr invisible (en segundo plano)
- **Problema en Docker**: Si el proceso es daemon, se va a segundo plano y el contenedor piensa "ya no hay nada que hacer" → contenedor muere
- **Solución**: "daemon off" = mantén el proceso VISIBLE (corriendo en primer plano)

### Ejemplo real
```
Nginx por defecto quiere ser daemon (correr en background)
Pero en Docker lo obligas:
  nginx.conf: daemon off;
              # Ahora Nginx ocupa PID 1 y el contenedor sabe "sigue vivo"
```

### Cómo arreglarlo
✓ Configura "daemon off" en tu app (si es Nginx, MySQL, etc.)
✓ Si tu app no tiene esa opción, usa un "init system" como entrypoint (systemd, supervisord)

---

## 3. ¿Por qué 127.0.0.1 ≠ 0.0.0.0?

### El concepto
Tu app corre **DENTRO del contenedor**. Necesita decidir: "**desde qué dirección IP acepto tráfico**".

### La analogía
Imagina una máquina de café en diferentes escenarios:

**127.0.0.1 = "Hablo SOLO conmigo mismo, en privado"**
- Estoy solo en una habitación cerrada, hablando conmigo mismo
- Nadie de afuera puede entrar
- Resultado: **Nadie puede usar la máquina excepto yo**

**0.0.0.0 = "Acepto CUALQUIER dirección"**
- Puse una puerta abierta en mi habitación, cualquiera puede entrar
- Tráfico desde adentro o afuera, todo bienvenido
- Resultado: **Todos pueden usar la máquina**

### La técnica
En Docker, el mapeo de puertos funciona así:
```
host:3333 → docker run -p 3333:8080 → contenedor:8080
```

Pero:
- Si tu app escucha en **127.0.0.1:8080**, está cerrada. Docker **NO puede entrar**
- Si tu app escucha en **0.0.0.0:8080**, está abierta. Docker **SÍ puede entrar y hacer el mapeo**

### Ejemplo real
```python
# MALO: solo escuchas en localhost (tu propia máquina)
app.run(host='127.0.0.1', port=8080)
# → Docker no puede entrar → Puerto no funciona

# BUENO: escuchas en TODAS las interfaces
app.run(host='0.0.0.0', port=8080)
# → Docker puede entrar → Puerto funciona
```

### Cómo arreglarlo
✓ Siempre escucha en **0.0.0.0** (abierto a todos)
✓ Los firewalls y Networks de Kubernetes filtran el tráfico (no confíes en 127.0.0.1)

---

## 4. ¿Qué es ImagePullBackOff?

### El concepto
"ImagePullBackOff" = Kubernetes intentó **descargar la imagen Docker** y **FALLÓ**.

### La analogía
Analogía de la cafetería:
- Kubernetes: "Me pidieron una máquina de café PINK de Starbucks"
- Kubernetes busca... busca... "No la encuentro"
- Se da por vencido y dice "BackOff" (de espaldas, rechazo)
- Resultado: **Sin máquina, sin café**

### La técnica
"BackOff" = el servidor está de espaldas, no quiso entrar (rechazó la descarga)

Causas comunes:
1. **URL de imagen equivocada**
   - Escribiste: `my-image:latest`
   - Debería ser: `docker.io/my-image:latest` o `gcr.io/project/my-image`

2. **Imagen no existe**
   - Kubernetes busca en Docker Hub pero no la encuentra

3. **Sin permisos para descargar**
   - Es un registro privado y no tienes credenciales

### Ejemplo real
```yaml
# MALO: imagen no existe o URL equivocada
spec:
  containers:
  - name: app
    image: my-app:v1  # ← Error: ¿de dónde? ¿qué registro?

# BUENO: URL completa y válida
spec:
  containers:
  - name: app
    image: docker.io/username/my-app:v1  # ← Claro
```

### Cómo arreglarlo
✓ Chequea el error exacto: `kubectl describe pod <nombre>`
✓ Verifica la URL de la imagen (¿existe? ¿está completa?)
✓ Si es privada, agrega credenciales: `imagePullSecrets`

---

## 5. ¿Qué es CrashLoopBackOff?

### El concepto
"CrashLoopBackOff" = Tu app corre, pero **SE CUELGA INMEDIATAMENTE**, así que Kubernetes intenta reiniciarla. Se cuelga de nuevo. Reinicia. Se cuelga. Se cuelga.

**LOOP INFINITO.**

### La analogía
La máquina de café:
1. Se enciende → ¡BUM! Se quema
2. Se apaga (Kubernetes reinicia)
3. Se enciende → ¡BUM! Se quema de nuevo
4. Se apaga (Kubernetes reinicia)
5. ¡BUM! ¡BUM! ¡BUM! **BOOM BOOM BOOM**

Resultado: **Máquina destrozada, sin café**

### La técnica
Causas comunes:
1. **Bug en el código**
   - Typo, error de lógica, división por cero

2. **Dependencia faltante**
   - Database no está disponible, app necesita conectar
   - Variable de entorno no configurada

3. **Config equivocada**
   - Puerto duplicado, credenciales incorrectas

### Ejemplo real
```python
# MALO: falta conectar a database
app = Flask(__name__)
db = Database('postgres://localhost/mydb')  # ← Error: no existe
app.run()
# → App se cuelga inmediatamente → Loop infinito
```

### Cómo arreglarlo
✓ Lee los logs exactos: `kubectl logs <pod>`
✓ Busca el error en los primeros 50 caracteres
✓ Arregla el bug, reconstruye la imagen y redeploy

---

## 6. ¿Qué es Endpoint?

### El concepto
Un "Endpoint" = la **dirección EXACTA** donde puedes llegar a un Pod.

### La analogía
La dirección física de cada máquina de café:
- Máquina 1: Calle 5 #123, teléfono 300-111
- Máquina 2: Calle 10 #456, teléfono 300-222
- Máquina 3: Calle 15 #789, teléfono 300-333

Cada una es un "Endpoint" (una dirección única).

### La técnica
En Kubernetes:
- Endpoint = IP:puerto de cada Pod
- Ejemplo: `10.0.1.5:8080`, `10.0.1.6:8080`, `10.0.1.7:8080`

El Service ve todos los Endpoints y reparte tráfico entre ellos:
```
Cliente envía: "Quiero café"
Service recibe: "OK, tengo 3 máquinas disponibles (3 Endpoints)"
Service elige: "Máquina 2 (10.0.1.6:8080)"
Máquina 2 sirve: "Aquí está tu café"
```

### Ejemplo real
```bash
# Ver los Endpoints de un Service
kubectl get endpoints mi-service
# Resultado:
# NAME         ENDPOINTS                      AGE
# mi-service   10.0.1.5:8080,10.0.1.6:8080   5m
```

### Cómo arreglarlo
✓ Si falta un Pod en Endpoints: Chequea `kubectl get pods` (¿está vivo?)
✓ Si un Pod falla → se borra de Endpoints → Service ya no le envía tráfico

---

## 7. ¿Qué es OOMKilled?

### El concepto
OOM = "Out Of Memory" = **Se acabó la memoria**.

### La analogía
La máquina de café llena tanto la taza que rebosa y se daña:
1. Normal: llenar hasta el borde
2. Malo: intentar llenar más de lo que cabe
3. Resultado: **¡REBOSA! ¡Se daña la máquina!**

Kubernetes mata la app: "Ya no cabe más, ¡MUERE!"

### La técnica
Qué pasó:
- Kubernetes tiene **LÍMITES**: "Este Pod puede usar máximo 512MB"
- Tu app intentó usar 1GB
- Kubernetes ejecuta: **SIGKILL** (mata la app sin aviso)

### Ejemplo real
```yaml
# MALO: sin límite de memoria
spec:
  containers:
  - name: app
    image: mi-app:v1
    # ← Sin límite → app usa 2GB → OOMKilled

# BUENO: con límite razonable
spec:
  containers:
  - name: app
    image: mi-app:v1
    resources:
      limits:
        memory: "512Mi"  # ← Límite claro
      requests:
        memory: "256Mi"  # ← Mínimo necesario
```

### Cómo arreglarlo
✓ **Opción 1**: Dale más memoria al Pod (aumenta `limits`)
✓ **Opción 2**: Optimiza tu código para usar menos memoria (revisa loops, cachés, queries)
✓ Usa `kubectl top pod <nombre>` para ver cuánta memoria realmente usas

---

## 8. ¿Qué es un Probe?

### El concepto
Un "Probe" = Un **chequeo de salud** que Kubernetes hace **CADA X SEGUNDOS**.

### La analogía
Un médico en la cafetería:
- Cada 10 segundos: "¿Estás vivo? ¿Respondiste?"
- Si respondes: ✓ Vivo
- Si no respondes: ✗ Muerto → lo reviven (reinician)

### La técnica
**3 tipos de Probes:**

1. **StartupProbe**: "¿Ya arrancaste?"
   - Espera a que la app esté lista antes de enviar tráfico
   - Ejemplo: PostgreSQL tarda 5 segundos en iniciar

2. **LivenessProbe**: "¿Sigues vivo?"
   - Si no responde → reinicia la app
   - Detecta apps "congeladas" (zombie processes)

3. **ReadinessProbe**: "¿Listo para servir?"
   - Si no pasa → no recibe tráfico
   - Useful: "Estoy vivo pero descargando datos, espera"

### Ejemplo real
```yaml
spec:
  containers:
  - name: app
    image: mi-app:v1
    
    # Chequeo de salud: Kubernetes hace "curl http://localhost:8080/health" cada 10 seg
    livenessProbe:
      httpGet:
        path: /health
        port: 8080
      initialDelaySeconds: 30  # Espera 30 seg antes del primer chequeo
      periodSeconds: 10         # Chequea cada 10 segundos
      
    # Chequeo de readiness: ¿listo para servir?
    readinessProbe:
      httpGet:
        path: /ready
        port: 8080
      periodSeconds: 5
```

Qué pasa:
- `GET http://localhost:8080/health` retorna **200 OK** → ✓ Vivo
- `GET http://localhost:8080/health` retorna **500 Error** o timeout → ✗ Muerto → Reinicia

### Cómo arreglarlo
✓ Implementa un endpoint `/health` en tu app
✓ Retorna 200 OK si está sano, 500 si no
✓ Ajusta `initialDelaySeconds` si tu app tarda en arrancar

---

## 9. ¿Qué es Namespace?

### El concepto
Un "Namespace" = Un **"mundo separado"** dentro de Kubernetes.

### La analogía
Tienes 3 cafeterías:
- Cafetería 1 (dev): pruebas con clientes "fake", máquinas nuevas
- Cafetería 2 (staging): casi real, clientes reales pero controlados
- Cafetería 3 (production): REAL, clientes reales, dinero real

Cada cafetería es su propio "mundo":
- Sus propios empleados
- Sus propias máquinas
- Su propio dinero
- **NO se ven una a la otra**

### La técnica
Dentro de cada Namespace:
- Sus propios **Pods**
- Sus propios **Services**
- Sus propias **Configuraciones**
- Se **AÍSLAN uno del otro** (no pueden comunicarse)

Analogía técnica:
- Namespace = VPC (Virtual Private Cloud) de Kubernetes
- Pods en diferentes Namespaces NO pueden hablar directamente

### Ejemplo real
```bash
# Ver todos los Namespaces
kubectl get namespaces

# Crear un Namespace nuevo
kubectl create namespace dev

# Desplegar app en Namespace específico
kubectl apply -f deployment.yaml --namespace dev

# Ver Pods en 'dev' (no en 'default')
kubectl get pods --namespace dev

# Service en 'dev' → dirección: mi-service.dev.svc.cluster.local
# Service en 'default' → dirección: mi-service.default.svc.cluster.local
```

### Cómo arreglarlo
✓ Usa Namespaces para **aislar ambientes** (dev, staging, prod)
✓ Usa Namespaces para **aislar equipos** (Team A, Team B)
✓ Si necesitas comunicación entre Namespaces, usa DNS completo: `service.namespace.svc.cluster.local`

---

## 10. ¿Qué es Deployment?

### El concepto
Un "Deployment" = Una **"receta"** que Kubernetes sigue automáticamente.

### La analogía
Le dices al **gerente de la cafetería**:
- "Quiero **SIEMPRE 5 máquinas de café** corriendo"
- El gerente: "OK, compro 5, y si una se daña, compro otra"
- Resultado: Siempre 5 máquinas (aunque algunas fallen)

### La técnica
El Deployment dice a Kubernetes:
```
Mantén 5 Pods corriendo TODO EL TIEMPO
Si uno muere → crea otro para reemplazarlo
Si necesito actualizar → actualiza de forma segura
```

Qué hace un Deployment:
1. **Réplicas**: "Crea N copias de mi app"
2. **Self-healing**: "Si una muere, crea otra"
3. **Rolling updates**: "Actualiza sin parar el servicio"
4. **Rollback**: "Volver a versión anterior si falla"
5. **Scaling**: "Aumentar/disminuir réplicas en vivo"

### Ejemplo real
```yaml
# deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: mi-app
spec:
  replicas: 5  # ← "Quiero 5 máquinas (Pods) siempre"
  
  selector:
    matchLabels:
      app: mi-app
  
  template:
    metadata:
      labels:
        app: mi-app
    spec:
      containers:
      - name: app
        image: mi-app:v1
        ports:
        - containerPort: 8080
```

Qué pasa:
```bash
kubectl apply -f deployment.yaml
# Kubernetes crea 5 Pods de mi-app
# Si uno muere → Kubernetes crea otro inmediatamente
# kubectl get pods
# mi-app-5f8c9-abc12   Running
# mi-app-5f8c9-def45   Running
# mi-app-5f8c9-ghi78   Running
# mi-app-5f8c9-jkl90   Running
# mi-app-5f8c9-mno34   Running
# (Siempre 5)
```

### Cómo arreglarlo
✓ Define `replicas` según demanda
✓ Usa `kubectl scale deployment mi-app --replicas 10` para cambiar en vivo
✓ Usa `kubectl rollout undo` si algo falla en la actualización

---

## Resumen Rápido (Cheat Sheet)

| Concepto | Analogía | Solución |
|----------|----------|----------|
| **PID 1** | Gerente de la cafetería | Haz que tu app sea PID 1 |
| **Daemon** | Personal invisible en la cocina | Configura "daemon off" |
| **127.0.0.1 vs 0.0.0.0** | Puerta cerrada vs puerta abierta | Escucha en 0.0.0.0 |
| **ImagePullBackOff** | No encuentro la máquina de café | Verifica la URL de imagen |
| **CrashLoopBackOff** | Máquina se quema una y otra vez | Lee logs y arregla el bug |
| **Endpoint** | Dirección física de cada máquina | Chequea `kubectl get endpoints` |
| **OOMKilled** | Máquina llena más de lo que cabe | Aumenta memoria o optimiza código |
| **Probe** | Médico que chequea cada 10 seg | Implementa `/health` endpoint |
| **Namespace** | Cafeterías separadas (dev, prod) | Aísla ambientes con Namespaces |
| **Deployment** | Receta del gerente: "5 máquinas siempre" | Define replicas y deja que Kubernetes las mantenga |

---

## Próximos pasos

✓ Cada explicación tiene: Analogía café + Técnico + Ejemplo
✓ Lenguaje para niños 12+ (sin jargón circular)
✓ Práctico: puedes copy-paste y entender inmediatamente

**Próxima lectura:** `README-ES.md` (guía completa del taller)
