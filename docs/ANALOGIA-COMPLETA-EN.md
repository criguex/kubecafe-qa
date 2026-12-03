# The Complete Analogy: Coffee ↔ Kubernetes

This document maps **every Kubernetes thing to something in a real coffee shop**. If you understand how a coffee shop works, you understand Kubernetes.

## The Journey of Coffee (from bean to your cup)

Imagine you're the **owner of a coffee shop**. Here's how it works, step by step:

### 1. The Coffee Bean → Container Image

**In the coffee shop:** You have a special coffee bean. Other baristas want to use it, so you package it in sealed bags.

**In Kubernetes:** Your code is like the bean. You package it in a Docker image (like a sealed bag). That image has everything your app needs: Python, libraries, configuration files.

```dockerfile
# This "bag" contains everything the app needs
FROM python:3.12-alpine
COPY app.py /app.py
CMD ["python", "app.py"]
```

**Why?** Because when someone needs your app, they don't want to install everything manually. They receive the bag, open it, and go.

---

### 2. The Grinder → Dockerfile

**In the coffee shop:** You need a grinder. You tell it: "Grind the beans, add hot water, strain". The grinder follows your instructions exactly.

**In Kubernetes:** The Dockerfile is your "grinding recipe". It says step by step how to prepare the container:

```dockerfile
FROM ubuntu:22.04              # Start from this OS
RUN apt-get install python     # Install Python
COPY app.py /app.py            # Copy the code
ENV APP_SECRET="xyz"           # Declare a secret variable
CMD ["python", "app.py"]       # What to run when it starts
```

When you run `docker build`, the grinder follows each step and creates a perfect bag (image).

**Why is this important?** If the recipe is bad, the bag is bad. That's why we test that the Dockerfile works (Week 00).

---

### 3. The Coffee Machine → Pod

**In the coffee shop:** You have coffee machines at the counter. Each machine:
- Works by itself
- Can break down
- You can replace it with another identical one
- Can have a large or small container

**In Kubernetes:** A Pod is a coffee machine. It can run one or more containers (processes). Most Pods run 1 container.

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

This says: "Start a machine called 'cafe-01', inside run Nginx on port 80".

**Why?** Because Kubernetes needs something it can create, destroy, and replace. The Pod is the smallest thing you can do that with.

---

### 4. The Barista → kubelet

**In the coffee shop:** The barista stands at the machine. They watch that:
- It has water
- The coffee doesn't burn
- If it fails, they tell the manager
- They take orders from the manager

**In Kubernetes:** The kubelet is the barista of each node. It's a process that:
- Runs the container
- Watches it
- If it stops, restarts it
- Takes orders from the Scheduler

You don't interact with kubelet directly, but without it, nothing works.

---

### 5. The Counter → Service

**In the coffee shop:** The counter is where customers buy coffee. They don't care which machine makes it, they just know: "I go to the counter, order a coffee, get a coffee".

**In Kubernetes:** The Service is the counter. Clients (other apps) don't talk directly to Pods. They talk to the Service, which redirects the request to any available Pod.

```yaml
apiVersion: v1
kind: Service
metadata:
  name: cafe-counter
spec:
  selector:
    app: cafe
  ports:
  - port: 80
    targetPort: 8080
  type: ClusterIP
```

This says: "Start a counter. When someone arrives at port 80, send traffic to any Pod with label 'app: cafe' on port 8080".

**Why?** Because Pods come and go. The Service is stable. It's the "name" that clients know.

---

### 6. The Menu → ConfigMap

**In the coffee shop:** Every morning you write a menu: what coffees you offer, prices, promotions. Customers read it.

**In Kubernetes:** A ConfigMap is the menu. It stores information your app needs:

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: cafe-menu
data:
  CAFE_TYPE: "espresso"
  CAFE_PRICE: "5000"
  CAFE_SIZE: "small"
```

Your app reads: "What coffee do we offer today?" Answer: small espresso.

**Why?** Because you don't want the coffee to change just because you modified the Dockerfile. ConfigMap is the "configuration change without rebuilding the bag".

---

### 7. The Secret Recipe → Secret

**In the coffee shop:** You have a secret recipe you don't want anyone to see. You keep it in a locked box.

**In Kubernetes:** A Secret is like that box. It stores sensitive information:

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: cafe-secret
type: Opaque
data:
  API_KEY: YWJjZGVmZ2hpams=    # Base64 encoded (not encryption, just obfuscation)
  DB_PASSWORD: cGFzc3dvcmQxMjM=
```

Your app reads the Secret: "Give me the DB password". You give it without anyone seeing it in logs.

**Why?** Because passwords, API tokens, certificates shouldn't be in plain text. Secret is the "guardian of sensitive data".

---

### 8. The Shelves → PersistentVolume

**In the coffee shop:** You have shelves where you keep cups, ground coffee, sugar. The shelves are there even if you change the barista.

**In Kubernetes:** A PersistentVolume is storage. When a container dies, the PersistentVolume stays there with the data.

```yaml
apiVersion: v1
kind: PersistentVolume
metadata:
  name: cafe-shelves
spec:
  capacity:
    storage: 10Gi
  accessModes:
  - ReadWriteOnce
  hostPath:
    path: /data/cafe
```

Your app says: "I need to save a file". The PersistentVolume saves it. If the coffee machine stops, the file is still there.

**Why?** Because containers are ephemeral. If data disappears when they die, you lose everything. PersistentVolume is "the memory that doesn't forget".

---

### 9. The Kitchen Manager → Deployment

**In the coffee shop:** The manager says: "I want 5 coffee machines running. If one breaks, start another. Today I'm upgrading the machine model; do it gradually to not interrupt customers".

**In Kubernetes:** A Deployment is the manager. It says:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cafe-deployment
spec:
  replicas: 5              # 5 machines (Pods)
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
        image: nginx:1.20   # Version 1.20
```

The Deployment:
- Starts 5 identical Pods
- If one dies, starts another automatically
- If you change the image to `nginx:1.21`, replaces Pods gradually (rolling update)
- If something goes wrong, can rollback to the previous version

**Why?** Because one coffee machine breaks. You need multiple. The Deployment is "the manager who fixes problems by itself".

---

### 10. The Franchise Owner → Helm

**In the coffee shop:** You own 100 coffee shops. Each one has:
- 5 machines (Deployment)
- A counter (Service)
- A menu (ConfigMap)
- A secret recipe (Secret)
- Shelves (PersistentVolume)

Are you going to create this manually in every shop? No. You use a **template**.

**In Kubernetes:** Helm is the packager. It says: "Here's the template for a coffee shop. To set it up in City A, use City A values. For City B, use City B values".

```yaml
# helm/values.yaml
cafe:
  replicas: 5
  image: nginx:1.20
  port: 80
  
counter:
  name: cafe-counter
  port: 80
```

Then you run:
```bash
helm install cafe-bogota ./cafe-helm --values bogota-values.yaml
helm install cafe-medellin ./cafe-helm --values medellin-values.yaml
```

Both coffee shops work, but with different values.

**Why?** Because copy/paste YAML 100 times is error-prone. Helm is "the coffee shop builder".

---

## Summary Table: From Real to Kubernetes

| Real Thing | In Coffee Shop | In Kubernetes | What It Does | YAML File |
|---|---|---|---|---|
| Coffee bean | Bean (recipe) | Container image | The "what" we do | Dockerfile |
| Grinder | Grinder | Build system | How we prepare it | Dockerfile |
| Machine | Machine | Pod | Where it runs | pod.yaml |
| Barista | Barista | kubelet | Who takes care of it | (internal) |
| Counter | Counter | Service | Where we serve it | service.yaml |
| Menu | Menu | ConfigMap | What we offer | configmap.yaml |
| Secret recipe | Locked box | Secret | What we keep hidden | secret.yaml |
| Shelves | Shelves | PersistentVolume | Where we store it | pv.yaml |
| Kitchen manager | Manager | Deployment | Who organizes | deployment.yaml |
| Franchise owner | Owner | Helm | Who packages it | Helm chart |

---

## The Complete Flow: From Idea to Customer

```
1. You have an idea (make coffee)
   ↓
2. You write a recipe (app.py)
   ↓
3. You pack it (Dockerfile) → Docker image
   ↓
4. You start a machine (Pod) with that image
   ↓
5. You hang a counter (Service) in front
   ↓
6. Some customers ask for special coffee (ConfigMap)
   ↓
7. Others need access to secret data (Secret)
   ↓
8. Your data persists on shelves (PersistentVolume)
   ↓
9. The manager replicates machines (Deployment) if one breaks
   ↓
10. You package everything for other cities (Helm)
   ↓
11. Customers drink coffee! ✓
```

---

## Real Examples per Week

### Week 00: Docker (Grinder)

The challenge: "The Dockerfile is broken". This means the grinder has an incorrect instruction.

**Broken Dockerfile:**
```dockerfile
FROM nginx:alpine
CMD ["nginx"]  # ERROR: Nginx goes to background, container dies
```

**Fixed Dockerfile:**
```dockerfile
FROM nginx:alpine
CMD ["nginx", "-g", "daemon off;"]  # Nginx in foreground, container lives
```

**Analogy:** It's like telling the grinder "process the coffee in background". The grinder leaves, there's no machine running anymore.

---

### Week 01: Pods (Coffee Machine)

The challenge: "The Pod doesn't start because the image doesn't exist".

**Broken Pod:**
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: cafe-01
spec:
  containers:
  - name: app
    image: myapp:v99  # Image that doesn't exist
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

**Analogy:** It's like asking the barista to start a machine model XYZ that doesn't exist. They can't.

---

### Week 02: Deployments (Kitchen Manager)

The challenge: "The Deployment says it wants 5 machines but only starts 3".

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
        app: cafe-other  # ERROR: Label doesn't match selector
    spec:
      containers:
      - name: app
        image: nginx
```

**Fixed Deployment:**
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
        app: cafe  # OK: Matches selector
    spec:
      containers:
      - name: app
        image: nginx
```

**Analogy:** It's like the manager says "I want 5 machines with red label" but starts machines with blue label. It doesn't count them.

---

### Week 03: Services (Counter)

The challenge: "The Service exists but customers can't reach the Pods".

**Broken Service:**
```yaml
apiVersion: v1
kind: Service
metadata:
  name: cafe-counter
spec:
  selector:
    app: cafe-other  # ERROR: No Pods with this label
  ports:
  - port: 80
    targetPort: 8080
```

**Fixed Service:**
```yaml
apiVersion: v1
kind: Service
metadata:
  name: cafe-counter
spec:
  selector:
    app: cafe  # OK: Pods with this label exist
  ports:
  - port: 80
    targetPort: 8080
```

**Analogy:** It's like the counter redirects to machines that don't exist. Customers get lost.

---

### Week 04: ConfigMap (Menu)

The challenge: "The app needs to know what coffee to offer today".

**ConfigMap:**
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: cafe-menu
data:
  CAFE_TYPE: "espresso"
  CAFE_PRICE: "5000"
```

**Pod that uses it:**
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: cafe-01
spec:
  containers:
  - name: app
    image: myapp:v1
    env:
    - name: CAFE_TYPE
      valueFrom:
        configMapKeyRef:
          name: cafe-menu
          key: CAFE_TYPE
```

**Analogy:** The app reads the menu and serves what's needed. If you change the menu, the app serves something different without rebuilding.

---

### Week 05: Health (Coffee Shop Doctor)

The challenge: "How does Kubernetes know if the coffee machine is really ready?"

**Pod with health checks:**
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: cafe-01
spec:
  containers:
  - name: app
    image: nginx
    livenessProbe:        # "Are you alive?"
      httpGet:
        path: /
        port: 80
      initialDelaySeconds: 5
      periodSeconds: 10
    readinessProbe:       # "Are you ready to serve?"
      httpGet:
        path: /health
        port: 80
      initialDelaySeconds: 2
      periodSeconds: 5
```

**Analogy:** It's like the doctor checks: "Does the machine respond? Does the water heat?" If it fails, we call the barista to fix it.

---

### Week 06: Helm (Franchise)

The challenge: "Start 10 identical coffee shops but with different values".

**Helm values-bogota.yaml:**
```yaml
replicas: 10
image: cafe:v1.0
city: bogota
coffeePort: 80
```

**Helm values-medellin.yaml:**
```yaml
replicas: 15
image: cafe:v1.0
city: medellin
coffeePort: 8080
```

**Run:**
```bash
helm install cafe-bog ./cafe --values values-bogota.yaml
helm install cafe-med ./cafe --values values-medellin.yaml
```

**Analogy:** Same template, different cities, different values.

---

## Summary: The Coffee Shop Rules ☕

1. **Bean (image):** All ingredients you need
2. **Grinder (Dockerfile):** Recipe for preparation
3. **Machine (Pod):** Where it runs
4. **Barista (kubelet):** Who watches it
5. **Counter (Service):** How customers access it
6. **Menu (ConfigMap):** What you offer today
7. **Secret (Secret):** What you keep safe
8. **Shelves (PersistentVolume):** Where you store everything
9. **Manager (Deployment):** Who organizes machines
10. **Franchise (Helm):** How you replicate to other cities

**If you understand coffee, you understand Kubernetes. ✓**

---

**Recommended reading:**
- Next: `/docs/ESCENARIOS-CON-EJEMPLOS-EN.md` (real challenges per week)
- Then: `/docs/ARQUITECTURA-VISUAL-EN.md` (how we test this)
