# The 7 KubeCafé Challenges — Real Scenarios with Examples

This document explains each week of the course with real examples of what happens when things go wrong.

## Week 00: Docker — From Code to Box (Grinder)

### What problem do we solve?

You have Python code that works on your machine. How do you pack it so it works on any machine?

### Challenge 1: Dockerfile without `daemon off;`

**Symptom:** We start an Nginx container and... it stops immediately.

**Broken Dockerfile:**
```dockerfile
FROM nginx:alpine
CMD ["nginx"]
```

**Why does it fail?** Nginx tries to go to background (`daemon on` is the default). When a process goes to background in PID 1, the container thinks there's nothing to do and stops.

**Fixed Dockerfile:**
```dockerfile
FROM nginx:alpine
CMD ["nginx", "-g", "daemon off;"]
```

**Why does it work?** Nginx now runs in foreground (PID 1). Container stays alive.

**What you learn:** PID 1 cannot go to background or container dies.

---

### Challenge 2: Missing environment variable

**Symptom:** App starts but fails when it tries to use `API_KEY`.

**Broken Dockerfile:**
```dockerfile
FROM python:3.12-alpine
COPY app.py /app.py
CMD ["python", "app.py"]
```

**Why does it fail?** `app.py` does `api_key = os.getenv("API_KEY")` and gets `None`. Then fails when it tries to use it.

**Fixed Dockerfile:**
```dockerfile
FROM python:3.12-alpine
COPY app.py /app.py
ENV API_KEY="secret123"
CMD ["python", "app.py"]
```

**Why does it work?** Now `API_KEY` exists. `os.getenv("API_KEY")` returns `"secret123"`.

**What you learn:** Environment variables must be declared (ENV) or passed when running (`docker run -e`).

---

### Challenge 3: Port and host misalignment

**Symptom:** Inside container I listen on `127.0.0.1:5000`. Docker maps `5000:5000`. But from outside I can't connect.

**Broken app.py:**
```python
app.run(host="127.0.0.1", port=5000)  # Only listens on localhost
```

**Why does it fail?** When you do `docker run -p 5000:5000`, Docker maps the port but from outside you send to `localhost:5000`. The host machine can't reach `127.0.0.1` inside the container.

**Fixed app.py:**
```python
app.run(host="0.0.0.0", port=5000)  # Listens on all interfaces
```

**Why does it work?** `0.0.0.0` means "listen on all ports of the machine". Now Docker can redirect traffic from outside.

**What you learn:** Listening on `127.0.0.1` inside a container doesn't work for external traffic.

---

## Week 01: Pods — Individual Coffee Machine

### What problem do we solve?

You have a Docker image. How do you run it in Kubernetes?

### Challenge 1: Image doesn't exist

**Broken Pod:**
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: cafe-01
spec:
  containers:
  - name: app
    image: myapp:v99  # This image doesn't exist
```

**Symptom:** `kubectl get pods` shows status `ImagePullBackOff`.

**Diagnosis:**
```bash
kubectl describe pod cafe-01
# "Failed to pull image "myapp:v99": rpc error: code = Unknown"
```

**Fixed Pod:**
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: cafe-01
spec:
  containers:
  - name: app
    image: nginx:alpine  # Image that exists
```

**What you learn:** Kubernetes downloads the image. If it doesn't exist, Pod never starts.

---

## Week 02: Deployments — Kitchen Manager

### What problem do we solve?

How do we replicate machines? What happens if one breaks?

### Challenge 1: Selector doesn't match

**Broken Deployment:**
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
        app: cafe-other  # ERROR: Doesn't match selector
    spec:
      containers:
      - name: app
        image: nginx
```

**Symptom:** `kubectl get pods` shows 0 Pods. `kubectl get deployment cafe` shows `0/5 ready`.

**Diagnosis:**
```bash
kubectl describe deployment cafe
# "0 Pods match selector. Expected 5."
```

**Fixed Deployment:**
```yaml
  labels:
    app: cafe  # OK: Matches
```

**What you learn:** Selector must match exactly the labels of Pods.

---

## Week 03: Services — Counter

### What problem do we solve?

How do clients (other apps) access our Pods?

### Challenge 1: Selector doesn't match

**Broken Service:**
```yaml
apiVersion: v1
kind: Service
metadata:
  name: cafe-svc
spec:
  selector:
    app: cafe-other  # ERROR: No Pods with this label
  ports:
  - port: 80
    targetPort: 8080
```

**Symptom:** Service exists but `kubectl get endpoints cafe-svc` shows empty list.

**Fixed Service:**
```yaml
  selector:
    app: cafe  # OK: Matches Pods
```

**What you learn:** Service without Endpoints = nobody receives traffic.

---

## Week 04: ConfigMap — Menu

### What problem do we solve?

How do we change configuration without rebuilding the image?

### Challenge 1: ConfigMap not created

**Pod that uses it:**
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
    - name: CAFE_TYPE
      valueFrom:
        configMapKeyRef:
          name: cafe-menu  # ConfigMap doesn't exist
          key: CAFE_TYPE
```

**Symptom:** Pod in state `CreateContainerConfigError`.

**Fix 1: Create the ConfigMap**
```bash
kubectl create configmap cafe-menu --from-literal=CAFE_TYPE=espresso
```

**Fixed Pod:**
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: cafe-menu
data:
  CAFE_TYPE: "espresso"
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
    - name: CAFE_TYPE
      valueFrom:
        configMapKeyRef:
          name: cafe-menu
          key: CAFE_TYPE
```

**What you learn:** ConfigMap must exist before the Pod that uses it.

---

## Week 05: Health — Café Doctor

### What problem do we solve?

How does Kubernetes know if a Pod is really ready?

### Challenge 1: No probes

**Pod without probes:**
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

**Symptom:** Service sends it traffic even if Nginx is crashing.

**Fixed Pod:**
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

**What you learn:** Liveness = "are you alive?" (if not, restart). Readiness = "are you ready?" (if not, don't send traffic).

---

## Week 06: Helm — Franchise

### What problem do we solve?

How do we replicate the same infrastructure across 100 cities with different values?

### Challenge 1: Incomplete template

**values.yaml:**
```yaml
replicas: 5
image: nginx:1.20
port: 80
```

**template deployment.yaml:**
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cafe-{{ .Values.city }}
spec:
  replicas: {{ .Values.replicas }}
  template:
    spec:
      containers:
      - name: app
        image: {{ .Values.image }}
        ports:
        - containerPort: {{ .Values.port }}
```

**Challenge:** `city` is not in values.yaml.

**Fixed values.yaml:**
```yaml
city: bogota
replicas: 5
image: nginx:1.20
port: 80
```

**For another city:**
```bash
helm install cafe-med ./helm --set city=medellin --set replicas=10
```

**What you learn:** Helm reuses templates with different values.

---

## Summary Table: The 7 Main Challenges

| Week | Challenge | Symptom | Cause | Fix |
|---|---|---|---|---|
| 00 | PID 1 in background | Container dies | `nginx` without flags | `nginx -g daemon off;` |
| 00 | Missing ENV | App fails | `ENV API_KEY` doesn't exist | Add `ENV` in Dockerfile |
| 00 | Host misaligned | Connection refused | Listens on `127.0.0.1` | `0.0.0.0` |
| 01 | Image doesn't exist | ImagePullBackOff | Typo in name | Fix name |
| 02 | Selector doesn't match | 0/5 Pods | Label ≠ selector | Make them match |
| 03 | Service without Endpoints | Traffic lost | Selector doesn't match | Fix selector |
| 04 | ConfigMap doesn't exist | CreateContainerConfigError | Forgot to create | `kubectl create configmap` |
| 05 | No probes | Traffic to dead Pods | No checks | Add livenessProbe |
| 06 | Incomplete template | Missing value | Variable undefined | Complete values.yaml |

---

## How We Test This

For each challenge we run **3 tests:**

1. **Negative:** Broken file must fail
2. **Positive:** Fixed file must work
3. **Mutant:** We break the fixed file and it must fail

**Example for Challenge 00-01:**

```bash
# Negative: Broken Dockerfile, container must die
docker run -d kcqa-00-01-orig && sleep 2 && docker inspect --format "{{.State.Running}}"
# Expected: false (dies)

# Positive: Fixed Dockerfile, container lives
docker run -d kcqa-00-01-fix && sleep 2 && docker inspect --format "{{.State.Running}}"
# Expected: true (lives)

# Mutant: We change CMD back to ["nginx"], must die
docker run -d kcqa-00-01-mut && sleep 2 && docker inspect --format "{{.State.Running}}"
# Expected: false (dies) — Our test detected the change!
```

---

**Recommended reading:**
- Back to: `/docs/ANALOGIA-COMPLETA-EN.md` (understand concepts)
- Next: `/docs/ARQUITECTURA-VISUAL-EN.md` (how we test this formally)
