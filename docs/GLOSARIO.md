# Glosario Kubernetes Interactivo - KubeCafé

**Última actualización:** 2 de diciembre de 2024
**Versión:** 1.0
**Idiomas:** Español | English

---

## 📋 Tabla de Contenidos

1. [Conceptos Básicos](#conceptos-básicos) - Pod, Service, Deployment
2. [Configuración](#configuración) - ConfigMap, Secret, Namespace
3. [Monitoreo y Estados](#monitoreo-y-estados) - Probes, Labels, Selectors
4. [Errores y Fallos](#errores-y-fallos) - Estados de Pod problemáticos
5. [Almacenamiento](#almacenamiento) - Volúmenes y Persistencia
6. [Contenedores Avanzados](#contenedores-avanzados) - StatefulSet, DaemonSet, Job
7. [Red y Acceso](#red-y-acceso) - Ingress, Endpoints, Networking
8. [Seguridad](#seguridad) - RBAC, Secrets, Policies
9. [Ecosistema](#ecosistema) - Helm, Rollback

---

## 🌟 Conceptos Básicos

| Término | Español | Categoría | Dificultad | Frecuencia | Definición Técnica | Analogía Café | Código Ejemplo |
|---------|---------|-----------|-----------|-----------|-------------------|---------------|----------------|
| **Pod** | Pod | Contenedor | Básico | ⭐⭐⭐ | La unidad más pequeña en Kubernetes. Un pod contiene uno o más contenedores (generalmente uno) que corren juntos. | Como la máquina de café: es la unidad mínima que necesitas para hacer un café. No puedes partir una máquina en piezas más pequeñas y esperar que funcione sola. | `kubectl get pods` |
| **Service** | Servicio | Red | Básico | ⭐⭐⭐ | Un proxy de red que expone pods y les da una dirección IP estable, aunque los pods cambien. | Como la bandeja de espera del café: aunque los baristas (pods) cambien de turno, el cliente siempre pide en el mismo mostrador (IP estable). | `kubectl expose pod mypod --type=ClusterIP --port=80` |
| **Deployment** | Implementación | Contenedor | Básico | ⭐⭐⭐ | Un controlador que administra la creación y actualización de múltiples réplicas de pods. | Como un gerente que asegura que siempre hay 3 baristas en el turno: si uno falta, busca otro automáticamente. | `kubectl apply -f deployment.yaml` |

### 📌 Pod en Detalle

Un Pod es el concepto más fundamental en Kubernetes. Representa:

- **Unidad mínima de despliegue**: No puedes desplegar contenedores sueltos, siempre van dentro de un Pod
- **Red compartida**: Todos los contenedores dentro del Pod comparten la misma dirección IP
- **Almacenamiento compartido**: Pueden compartir volúmenes de datos

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: mi-pod
  labels:
    app: mi-app
spec:
  containers:
  - name: mi-contenedor
    image: nginx:latest
    ports:
    - containerPort: 80
```

### 📌 Service en Detalle

Los Services resuelven un problema crítico: **los Pods son efímeros (pueden desaparecer)**. 

```yaml
apiVersion: v1
kind: Service
metadata:
  name: mi-servicio
spec:
  type: ClusterIP
  selector:
    app: mi-app
  ports:
  - port: 80
    targetPort: 8080
```

**Tipos de Service:**
- `ClusterIP`: Acceso solo dentro del cluster (default)
- `NodePort`: Acceso desde fuera del cluster
- `LoadBalancer`: Con balanceador de carga externo

### 📌 Deployment en Detalle

Los Deployments son la forma estándar de desplegar aplicaciones. Manejan:

- **Réplicas**: "Siempre corre 3 instancias"
- **Actualizaciones**: Roll-outs progresivos
- **Rollbacks**: Volver a versión anterior si hay problemas

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-deployment
spec:
  replicas: 3
  selector:
    matchLabels:
      app: nginx
  template:
    metadata:
      labels:
        app: nginx
    spec:
      containers:
      - name: nginx
        image: nginx:1.14.2
        ports:
        - containerPort: 80
```

---

## ⚙️ Configuración

| Término | Español | Categoría | Dificultad | Frecuencia | Definición Técnica | Analogía Café |
|---------|---------|-----------|-----------|-----------|-------------------|---------------|
| **ConfigMap** | Mapa de Configuración | Configuración | Básico | ⭐⭐ | Almacena datos de configuración no sensibles (archivos, variables de entorno) que los pods pueden leer. | Como la receta pegada en la pared de la cafetería: todos los baristas pueden leerla sin que sea un secreto. |
| **Secret** | Secreto | Seguridad | Básico | ⭐⭐ | Almacena datos sensibles (contraseñas, tokens, llaves) que los pods pueden leer de manera segura. | Como la caja fuerte de la cafetería: solo los gerentes autorizados pueden abrir y saber la combinación. |
| **Namespace** | Espacio de Nombres | Configuración | Básico | ⭐⭐ | Divide el cluster en subclusters virtuales para aislar proyectos, equipos o ambientes. | Como los pisos de un edificio de cafés: cada piso es independiente, pero comparten el mismo edificio. |

### 📌 ConfigMap vs Secret

**ConfigMap**: Para datos públicos, no sensibles

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: app-config
data:
  LOG_LEVEL: "DEBUG"
  DB_HOST: "postgres.default.svc.cluster.local"
  APP_ENV: "production"
```

**Secret**: Para datos sensibles (codificados en base64)

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: db-credentials
type: Opaque
data:
  username: YWRtaW4=  # base64 encoded "admin"
  password: cGFzc3dvcmQxMjM=  # base64 encoded "password123"
```

### 📌 Namespaces

Aislan recursos, permisos y cuotas:

```bash
# Crear namespaces
kubectl create namespace desarrollo
kubectl create namespace producción

# Usar un namespace
kubectl apply -f pod.yaml -n desarrollo

# Cambiar namespace por defecto
kubectl config set-context --current --namespace=desarrollo
```

---

## 📊 Monitoreo y Estados

| Término | Español | Categoría | Dificultad | Frecuencia | Definición Técnica | Analogía Café |
|---------|---------|-----------|-----------|-----------|-------------------|---------------|
| **Liveness Probe** | Sonda de Vida | Estado | Intermedio | ⭐⭐ | Verifica si un contenedor está vivo. Si falla, Kubernetes reinicia el pod. | Como un dispositivo de ritmo cardíaco: si detecta que el corazón no late, llama a la ambulancia (reinicia). |
| **Readiness Probe** | Sonda de Preparación | Estado | Intermedio | ⭐⭐ | Verifica si un contenedor está listo para recibir tráfico. Si falla, Kubernetes no envía solicitudes. | Como preguntar "¿está listo el café?" antes de servir al cliente: si no está listo, espera. |
| **Startup Probe** | Sonda de Inicio | Estado | Intermedio | ⭐ | Verifica si una aplicación ha iniciado. Desactiva Liveness/Readiness hasta que suceda. | Como verificar que la máquina de café ha calentado completamente antes de permitir órdenes. |
| **Label** | Etiqueta | Configuración | Básico | ⭐⭐⭐ | Metadatos clave-valor que identifican y organizan recursos de Kubernetes. | Como etiquetas en bolsas de café: "tipo=arabica", "origen=Colombia", "tostado=oscuro". |
| **Selector** | Selector | Configuración | Básico | ⭐⭐⭐ | Encuentra recursos por sus labels. Es como una consulta para buscar pods específicos. | Como buscar todas las bolsas de café colombiano en la tienda: "app=nginx AND tier=backend". |

### 📌 Probes en Acción

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: app-con-probes
spec:
  containers:
  - name: app
    image: myapp:1.0
    
    # ¿Está el contenedor vivo?
    livenessProbe:
      httpGet:
        path: /health
        port: 8080
      initialDelaySeconds: 30
      periodSeconds: 10
      timeoutSeconds: 5
      failureThreshold: 3
    
    # ¿Está listo para recibir tráfico?
    readinessProbe:
      tcpSocket:
        port: 5432
      initialDelaySeconds: 5
      periodSeconds: 5
      failureThreshold: 3
    
    # ¿Ha inicializado?
    startupProbe:
      httpGet:
        path: /startup
        port: 8080
      failureThreshold: 30
      periodSeconds: 10
```

### 📌 Labels y Selectors

```bash
# Crear pod con labels
kubectl run mypod --image=nginx -l app=web,tier=frontend

# Buscar pods por label
kubectl get pods -l app=web
kubectl get pods -l app=web,tier=frontend
kubectl get pods -l env!=production  # NOT selector
```

---

## 🚨 Errores y Fallos

| Término | Español | Categoría | Dificultad | Frecuencia | Qué significa | Causas Comunes | Solución |
|---------|---------|-----------|-----------|-----------|---------------|----------------|----------|
| **ImagePullBackOff** | Error al Descargar Imagen | Estado | Básico | ⭐⭐ | Kubernetes no puede descargar la imagen del contenedor. | URL incorrecta, imagen no existe, credenciales falsas, registry privado. | Verificar nombre de imagen: `kubectl describe pod` y buscar "Failed to pull image" |
| **CrashLoopBackOff** | Bucle de Reinicio por Fallo | Estado | Básico | ⭐⭐ | El contenedor falla, se reinicia, falla de nuevo. Ciclo infinito. | Aplicación con error, configuración inválida, credenciales faltantes, memoria insuficiente. | Ver logs: `kubectl logs mypod` y `kubectl logs mypod --previous` |
| **CreateContainerConfigError** | Error de Configuración | Estado | Básico | ⭐ | Error en la definición del pod (typo, montura faltante, referencia inválida). | YAML malformado, volume no existe, ConfigMap/Secret referenciado no existe. | `kubectl describe pod` para ver el error exacto |
| **OOMKilled** | Asesinado por Falta de Memoria | Estado | Intermedio | ⭐ | El pod usa más memoria de la permitida y Kubernetes lo mata. | Proceso con memory leak, límites configurados muy bajos, aplicación con alto consumo. | Aumentar límites o depurar fugas: `kubectl top pod` y analizar logs |

### 📌 Debug de Errores

```bash
# Ver estado del pod
kubectl describe pod <nombre>

# Ver logs (stdout/stderr)
kubectl logs <nombre>

# Ver logs del contenedor anterior (si crashed)
kubectl logs <nombre> --previous

# Ver eventos del cluster
kubectl get events --sort-by='.lastTimestamp'

# Ver métricas de uso
kubectl top pod <nombre>

# Ver configuración YAML del pod actual
kubectl get pod <nombre> -o yaml
```

### 📌 Estados Posibles de Pod

```
Pending      → Esperando recursos (nodo sin espacio, imagen descargando)
Running      → Pod activo
Succeeded    → Completó correctamente (Jobs, CronJobs)
Failed       → Terminó con error
Unknown      → Kubernetes perdió contacto
CrashLoop    → Reinicia continuamente
ImagePull*   → Descargando imagen
ContainerCreating → Creando contenedor
```

---

## 💾 Almacenamiento

| Término | Español | Categoría | Dificultad | Frecuencia | Definición Técnica | Analogía Café |
|---------|---------|-----------|-----------|-----------|-------------------|---------------|
| **Volume** | Volumen | Storage | Intermedio | ⭐⭐ | Almacenamiento que pueden compartir contenedores dentro del mismo pod. | Como la bandeja de pastelería compartida: todos los contenedores pueden acceder a los mismos pasteles. |
| **PersistentVolume (PV)** | Volumen Persistente | Storage | Avanzado | ⭐⭐ | Almacenamiento de cluster que persiste incluso cuando el pod muere. | Como una bóveda de seguridad de la cafetería: los datos permanecen aunque cierren temporalmente. |
| **PersistentVolumeClaim (PVC)** | Reclamación de Volumen Persistente | Storage | Avanzado | ⭐⭐ | Request de un pod pidiendo acceso a un volumen persistente. | Como llenar un formulario para acceder a la bóveda: "necesito 10GB". |
| **StorageClass** | Clase de Almacenamiento | Storage | Avanzado | ⭐ | Define tipos de almacenamiento disponibles y cómo provisionar dinámicamente PVs. | Como los tipos de servicios de entrega: "rápida", "estándar", "económica". |

### 📌 Volúmenes Locales (dentro del Pod)

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: pod-con-volumen
spec:
  containers:
  - name: app
    image: alpine
    volumeMounts:
    - name: shared-data
      mountPath: /data
  
  volumes:
  - name: shared-data
    emptyDir: {}  # Se pierde cuando pod muere
```

### 📌 Almacenamiento Persistente

```yaml
# 1. Crear PersistentVolume (PV) - Administrador
apiVersion: v1
kind: PersistentVolume
metadata:
  name: pv-database
spec:
  capacity:
    storage: 50Gi
  accessModes:
    - ReadWriteOnce
  hostPath:
    path: "/mnt/data"

---

# 2. Pod pide acceso (PVC) - Usuario
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: db-pvc
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 50Gi

---

# 3. Pod usa el PVC
apiVersion: v1
kind: Pod
metadata:
  name: database
spec:
  containers:
  - name: postgres
    image: postgres:12
    volumeMounts:
    - name: db-storage
      mountPath: /var/lib/postgresql/data
  
  volumes:
  - name: db-storage
    persistentVolumeClaim:
      claimName: db-pvc
```

### 📌 StorageClass (Provisión Dinámica)

```yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: fast-ssd
provisioner: kubernetes.io/aws-ebs
parameters:
  type: gp2
  iops: "3000"
  throughput: "125"

---

# Ahora PVC se crea automáticamente sin PV manual
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: app-pvc
spec:
  storageClassName: fast-ssd
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 100Gi
```

---

## 🚀 Contenedores Avanzados

| Término | Español | Categoría | Dificultad | Frecuencia | Definición Técnica | Analogía Café |
|---------|---------|-----------|-----------|-----------|-------------------|---------------|
| **ReplicaSet** | Conjunto de Réplicas | Contenedor | Intermedio | ⭐⭐ | Asegura que un número específico de pods idénticos estén ejecutándose. | Como tener 3 máquinas de café idénticas: si una se daña, automáticamente aparece otra. |
| **StatefulSet** | Conjunto Estadístico | Contenedor | Avanzado | ⭐ | Gestiona pods stateful con identidades estables (nombres, almacenamiento permanente). | Como un grupo de camareros con nombres: "Juan", "María", "Pedro". Siempre en el mismo orden. |
| **DaemonSet** | Conjunto de Demonios | Contenedor | Intermedio | ⭐ | Ejecuta un pod en cada nodo del cluster (como un servicio de fondo). | Como un gerente que visita TODAS las sucursales cada día para auditoria. |
| **Job** | Trabajo | Contenedor | Intermedio | ⭐ | Ejecuta una tarea hasta que se complete (no repite automáticamente). | Como contratar a alguien para limpiar la cafetería después del cierre: termina y se va. |
| **CronJob** | Trabajo Cronometrado | Contenedor | Intermedio | ⭐ | Ejecuta un job en un horario específico (como cron en Linux). | Como programar el limpiador automático para limpiar cada noche a las 10 PM. |

### 📌 ReplicaSet

```yaml
apiVersion: apps/v1
kind: ReplicaSet
metadata:
  name: nginx-rs
spec:
  replicas: 3
  selector:
    matchLabels:
      app: nginx
  template:
    metadata:
      labels:
        app: nginx
    spec:
      containers:
      - name: nginx
        image: nginx:latest

# En la práctica, usa Deployment (que crea ReplicaSets automáticamente)
```

### 📌 StatefulSet

```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: mysql
spec:
  serviceName: mysql  # Headless Service necesario
  replicas: 3
  selector:
    matchLabels:
      app: mysql
  template:
    metadata:
      labels:
        app: mysql
    spec:
      containers:
      - name: mysql
        image: mysql:5.7
        ports:
        - containerPort: 3306
        volumeMounts:
        - name: data
          mountPath: /var/lib/mysql
  
  volumeClaimTemplates:
  - metadata:
      name: data
    spec:
      accessModes: [ "ReadWriteOnce" ]
      storageClassName: fast-ssd
      resources:
        requests:
          storage: 100Gi

# Resultado: mysql-0, mysql-1, mysql-2 con sus propios volúmenes
```

### 📌 DaemonSet

```yaml
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: logging-agent
spec:
  selector:
    matchLabels:
      name: fluentd
  template:
    metadata:
      labels:
        name: fluentd
    spec:
      containers:
      - name: fluentd
        image: fluent/fluentd:latest
        volumeMounts:
        - name: varlog
          mountPath: /var/log
      
      volumes:
      - name: varlog
        hostPath:
          path: /var/log

# Se crea un pod en CADA nodo automáticamente
```

### 📌 Job

```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: backup-job
spec:
  backoffLimit: 3  # Reintentos antes de fallar
  template:
    spec:
      containers:
      - name: backup
        image: backup:latest
        command: ["./backup.sh"]
      restartPolicy: Never

# Ver jobs
kubectl get jobs
kubectl describe job backup-job
kubectl logs job/backup-job
```

### 📌 CronJob

```yaml
apiVersion: batch/v1
kind: CronJob
metadata:
  name: backup-daily
spec:
  schedule: "0 2 * * *"  # 2 AM todos los días
  jobTemplate:
    spec:
      template:
        spec:
          containers:
          - name: backup
            image: backup:latest
            command: ["./backup.sh"]
          restartPolicy: OnFailure

# Ver cron jobs
kubectl get cronjobs
kubectl describe cronjob backup-daily
```

---

## 🌐 Red y Acceso

| Término | Español | Categoría | Dificultad | Frecuencia | Definición Técnica | Analogía Café |
|---------|---------|-----------|-----------|-----------|-------------------|---------------|
| **Ingress** | Entrada | Red | Intermedio | ⭐⭐ | Gestiona acceso HTTP/HTTPS externo a servicios dentro del cluster. | Como la puerta principal de la cafetería: controla quién entra y dirige a cada visitante al lugar correcto. |
| **Endpoint** | Punto Final | Red | Intermedio | ⭐⭐ | La dirección IP:puerto real de un pod. Los servicios usan endpoints para saber dónde enviar tráfico. | Como la dirección postal real de cada barista en la cafetería. |

### 📌 Ingress

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: web-ingress
  annotations:
    cert-manager.io/cluster-issuer: letsencrypt-prod
spec:
  ingressClassName: nginx
  tls:
  - hosts:
    - example.com
    - www.example.com
    secretName: example-tls
  
  rules:
  - host: example.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: web-service
            port:
              number: 80
  
  - host: api.example.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: api-service
            port:
              number: 8080

# Ver ingress
kubectl get ingress
kubectl describe ingress web-ingress
```

### 📌 Endpoints

```bash
# Los endpoints se crean automáticamente cuando Service tiene pods que matchean
kubectl get endpoints
kubectl describe endpoints web-service

# Formato: IP:PUERTO -> PODS
# 10.244.0.5:8080,10.244.1.7:8080 -> web-deployment-xyz-abc, web-deployment-xyz-def
```

---

## 🔒 Seguridad

| Término | Español | Categoría | Dificultad | Frecuencia | Definición Técnica | Analogía Café |
|---------|---------|-----------|-----------|-----------|-------------------|---------------|
| **NetworkPolicy** | Política de Red | Seguridad | Avanzado | ⭐ | Define reglas de tráfico de red entre pods (firewall interno). | Como las reglas de quién puede hablar con quién en la cafetería: "solo gerentes pueden acceder a caja". |
| **RBAC** | Control de Acceso Basado en Roles | Seguridad | Avanzado | ⭐ | Define permisos: quién puede hacer qué en el cluster (crear pods, ver secretos, etc.). | Como las llaves de la cafetería: gerente tiene llave maestra, barista solo abre el turno. |

### 📌 NetworkPolicy

```yaml
# Negar TODO el tráfico excepto lo permitido explícitamente
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny-all
spec:
  podSelector: {}
  policyTypes:
  - Ingress
  - Egress

---

# Permitir tráfico entre aplicación web y base de datos
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-web-to-db
spec:
  podSelector:
    matchLabels:
      tier: database
  policyTypes:
  - Ingress
  ingress:
  - from:
    - podSelector:
        matchLabels:
          tier: frontend
    ports:
    - protocol: TCP
      port: 5432
```

### 📌 RBAC

```yaml
# 1. Rol (permisos)
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: pod-reader
  namespace: default
rules:
- apiGroups: [""]
  resources: ["pods"]
  verbs: ["get", "list"]

---

# 2. ServiceAccount (identidad)
apiVersion: v1
kind: ServiceAccount
metadata:
  name: app-sa
  namespace: default

---

# 3. RoleBinding (conectar Rol + ServiceAccount)
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: pod-reader-binding
  namespace: default
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: pod-reader
subjects:
- kind: ServiceAccount
  name: app-sa
  namespace: default

---

# 4. Pod usa ServiceAccount
apiVersion: v1
kind: Pod
metadata:
  name: app
spec:
  serviceAccountName: app-sa
  containers:
  - name: app
    image: myapp:latest
```

---

## 🎯 Ecosistema

| Término | Español | Categoría | Dificultad | Frecuencia | Definición Técnica | Analogía Café |
|---------|---------|-----------|-----------|-----------|-------------------|---------------|
| **Helm** | Helm | Ecosistema | Intermedio | ⭐⭐ | Package manager para Kubernetes: instala, actualiza y gestiona aplicaciones complejas. | Como apt/brew: "helm install wordpress" en lugar de escribir 20 archivos YAML a mano. |
| **Rollback** | Reversión | Contenedor | Intermedio | ⭐ | Vuelve a la versión anterior de una aplicación si la nueva tiene problemas. | Como volver a la receta vieja de café porque la nueva sale terrible. |

### 📌 Helm

```bash
# Agregar repositorio
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update

# Buscar charts
helm search repo mysql

# Instalar
helm install my-mysql bitnami/mysql --values values.yaml

# Ver instalaciones
helm list

# Ver valores usados
helm get values my-mysql

# Actualizar
helm upgrade my-mysql bitnami/mysql --values values.yaml

# Desinstalar
helm uninstall my-mysql

# Ver historial
helm history my-mysql

# Rollback
helm rollback my-mysql 1  # Volver a release 1
```

### 📌 Rollback en Deployment

```bash
# Ver historial de cambios
kubectl rollout history deployment/nginx

# Ver detalles de una revisión
kubectl rollout history deployment/nginx --revision=2

# Volver a la revisión anterior
kubectl rollout undo deployment/nginx

# Volver a una revisión específica
kubectl rollout undo deployment/nginx --to-revision=2

# Ver estado del rollout
kubectl rollout status deployment/nginx
```

---

## 🔧 Conceptos Adicionales

### PID 1 (Proceso Iniciador)

En Docker/Kubernetes, el primer proceso que corre en un contenedor es PID 1. Es importante porque:

- **Gestiona señales**: Recibe SIGTERM (apagado), SIGKILL (forzado)
- **Limpieza de procesos huérfanos**: Si PID 1 no es el correcto, pueden quedar procesos vivos
- **Mejor práctica**: Usar `exec` en entrypoint para que tu aplicación sea PID 1

```bash
# ✗ Malo: bash es PID 1, tu app es PID 2
docker run myimage bash -c "my-app"

# ✓ Bueno: my-app es PID 1
docker run myimage my-app

# En Dockerfile
ENTRYPOINT ["my-app"]
CMD ["--port", "8080"]
```

### Daemon

Un daemon es un proceso que corre en segundo plano continuamente. En Kubernetes:

- `DaemonSet`: Ejecuta daemons en cada nodo
- Ejemplos: agents de monitoreo, logging, networking

---

## 📚 Tabla de Consulta Rápida

| Acción | Comando |
|--------|---------|
| Ver todos los pods | `kubectl get pods` |
| Ver pods en namespace específico | `kubectl get pods -n producción` |
| Ver pods de todos los namespaces | `kubectl get pods --all-namespaces` |
| Ver detalles de un pod | `kubectl describe pod nombre` |
| Ver logs del pod | `kubectl logs nombre` |
| Ver logs en tiempo real | `kubectl logs -f nombre` |
| Ejecutar comando en pod | `kubectl exec -it nombre -- bash` |
| Crear desde YAML | `kubectl apply -f archivo.yaml` |
| Eliminar pod | `kubectl delete pod nombre` |
| Ver deployments | `kubectl get deployment` |
| Ver services | `kubectl get svc` |
| Ver namespaces | `kubectl get namespace` |
| Ver recursos de cluster | `kubectl top nodes` |
| Ver métricas de pods | `kubectl top pods` |

---

## 🎓 Reglas de Oro

1. **Siempre usa Deployments**, no Pods directamente (Pods son efímeros)
2. **Sempre define Liveness + Readiness Probes** (sin ellas, Kubernetes no sabe si tu app está bien)
3. **Usa ConfigMaps para config, Secrets para sensible** (nunca hardcodees credenciales)
4. **Nombre tus recursos significativamente** (no "pod1", "pod2", usa "web-frontend", "db-primary")
5. **Setea límites de recursos** (CPU, memoria) para evitar comportamientos impredecibles
6. **Usa Labels** para organizar todo (facilita búsquedas y operaciones automáticas)
7. **Documenta tu intención** con annotations y comentarios en YAML

---

## 📖 Referencias

- [Documentación oficial Kubernetes](https://kubernetes.io/docs/)
- [Helm Charts](https://artifacthub.io/)
- [Best Practices Kubernetes](https://kubernetes.io/docs/concepts/configuration/overview/)

---

**KubeCafé QA Suite** | Glosario versión 1.0 | Últma actualización: 2 de diciembre de 2024
