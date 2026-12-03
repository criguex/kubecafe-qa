# Key Kubernetes Concepts for Kids 12+

A clear guide without circular technical jargon. Each concept has: analogy, technical explanation, example, and solution.

---

## 1. What is PID 1?

### The Concept
PID 1 is the **first process that runs** in the container (like the "boss" of the container).

### The Analogy
Imagine a coffee shop:
- The **manager is PID 1** (first to arrive, responsible for everything)
- If the manager leaves → the coffee shop **CLOSES COMPLETELY**
- Everyone has to leave (baristas, customers, everyone)

### The Technique
- If PID 1 dies → the container shuts down COMPLETELY
- All other processes die too (even if they want to keep running)
- Technical analogy: It's like unplugging the coffee machine directly

### Real Example
```bash
# BAD: bash is PID 1, app runs in background
docker run my-image bash -c "python app.py &"
# → bash finishes quickly → container shuts down → app never runs

# GOOD: app is PID 1, occupies the foreground
docker run my-image python app.py
# → app is PID 1 → Kubernetes watches it, restarts if it dies
```

### How to Fix It
✓ Make your app **PID 1** directly (don't hide it in the background)
✓ If you need multiple processes, use **systemd** or **supervisord** as PID 1

---

## 2. What is a Daemon?

### The Concept
A "daemon" is a process that runs **invisibly**, in the background, **WITHOUT occupying the terminal**.

### The Analogy
In a coffee shop there are two types of workers:
- **Visible baristas**: take orders, talk to customers → take up space
- **Kitchen staff**: cook in the background, nobody sees them → like daemons

### The Technique
- When a process is "daemon on" → it wants to run invisibly (in the background)
- **Problem in Docker**: If the process is a daemon, it goes to the background and the container thinks "nothing to do anymore" → container dies
- **Solution**: "daemon off" = keep the process VISIBLE (running in the foreground)

### Real Example
```
Nginx by default wants to be a daemon (run in background)
But in Docker you force it:
  nginx.conf: daemon off;
              # Now Nginx occupies PID 1 and the container knows "it's still alive"
```

### How to Fix It
✓ Set "daemon off" in your app configuration (if it's Nginx, MySQL, etc.)
✓ If your app doesn't have that option, use an "init system" as entrypoint (systemd, supervisord)

---

## 3. Why is 127.0.0.1 ≠ 0.0.0.0?

### The Concept
Your app runs **INSIDE the container**. It needs to decide: "**from which IP address do I accept traffic**".

### The Analogy
Imagine a coffee machine in different scenarios:

**127.0.0.1 = "I talk ONLY to myself, privately"**
- I'm alone in a closed room, talking to myself
- Nobody from outside can enter
- Result: **Only I can use the machine**

**0.0.0.0 = "I accept ANYONE"**
- I opened a door to my room, anyone can enter
- Traffic from inside or outside, everything welcome
- Result: **Everyone can use the machine**

### The Technique
In Docker, port mapping works like this:
```
host:3333 → docker run -p 3333:8080 → container:8080
```

But:
- If your app listens on **127.0.0.1:8080**, it's closed. Docker **CANNOT enter**
- If your app listens on **0.0.0.0:8080**, it's open. Docker **CAN enter and do the mapping**

### Real Example
```python
# BAD: you only listen on localhost (your own machine)
app.run(host='127.0.0.1', port=8080)
# → Docker cannot enter → Port doesn't work

# GOOD: you listen on ALL interfaces
app.run(host='0.0.0.0', port=8080)
# → Docker can enter → Port works
```

### How to Fix It
✓ Always listen on **0.0.0.0** (open to everyone)
✓ Kubernetes firewalls and Networks filter the traffic (don't rely on 127.0.0.1)

---

## 4. What is ImagePullBackOff?

### The Concept
"ImagePullBackOff" = Kubernetes tried to **download the Docker image** and **FAILED**.

### The Analogy
Coffee shop analogy:
- Kubernetes: "I was asked for a PINK Starbucks coffee machine"
- Kubernetes searches... searches... "I can't find it"
- It gives up and says "BackOff" (turning away, rejection)
- Result: **No machine, no coffee**

### The Technique
"BackOff" = the server is turning away, it rejected the download

Common causes:
1. **Wrong image URL**
   - You wrote: `my-image:latest`
   - Should be: `docker.io/my-image:latest` or `gcr.io/project/my-image`

2. **Image doesn't exist**
   - Kubernetes looks in Docker Hub but can't find it

3. **No permissions to download**
   - It's a private registry and you don't have credentials

### Real Example
```yaml
# BAD: image doesn't exist or URL is wrong
spec:
  containers:
  - name: app
    image: my-app:v1  # ← Error: from where? which registry?

# GOOD: complete and valid URL
spec:
  containers:
  - name: app
    image: docker.io/username/my-app:v1  # ← Clear
```

### How to Fix It
✓ Check the exact error: `kubectl describe pod <name>`
✓ Verify the image URL (does it exist? is it complete?)
✓ If it's private, add credentials: `imagePullSecrets`

---

## 5. What is CrashLoopBackOff?

### The Concept
"CrashLoopBackOff" = Your app runs, but **CRASHES IMMEDIATELY**, so Kubernetes tries to restart it. It crashes again. Restarts. Crashes. Crashes.

**INFINITE LOOP.**

### The Analogy
The coffee machine:
1. Turns on → ¡BUM! It burns
2. Turns off (Kubernetes restarts)
3. Turns on → ¡BUM! It burns again
4. Turns off (Kubernetes restarts)
5. ¡BUM! ¡BUM! ¡BUM! **BOOM BOOM BOOM**

Result: **Machine destroyed, no coffee**

### The Technique
Common causes:
1. **Bug in the code**
   - Typo, logic error, division by zero

2. **Missing dependency**
   - Database is not available, app needs to connect
   - Environment variable not configured

3. **Wrong configuration**
   - Duplicate port, incorrect credentials

### Real Example
```python
# BAD: forgot to connect to database
app = Flask(__name__)
db = Database('postgres://localhost/mydb')  # ← Error: doesn't exist
app.run()
# → App crashes immediately → Infinite loop
```

### How to Fix It
✓ Read the exact logs: `kubectl logs <pod>`
✓ Look for the error in the first 50 characters
✓ Fix the bug, rebuild the image, and redeploy

---

## 6. What is an Endpoint?

### The Concept
An "Endpoint" = the **EXACT address** where you can reach a Pod.

### The Analogy
The physical address of each coffee machine:
- Machine 1: Street 5 #123, phone 300-111
- Machine 2: Street 10 #456, phone 300-222
- Machine 3: Street 15 #789, phone 300-333

Each one is an "Endpoint" (a unique address).

### The Technique
In Kubernetes:
- Endpoint = IP:port of each Pod
- Example: `10.0.1.5:8080`, `10.0.1.6:8080`, `10.0.1.7:8080`

The Service sees all Endpoints and distributes traffic among them:
```
Client sends: "I want coffee"
Service receives: "OK, I have 3 machines available (3 Endpoints)"
Service chooses: "Machine 2 (10.0.1.6:8080)"
Machine 2 serves: "Here's your coffee"
```

### Real Example
```bash
# See the Endpoints of a Service
kubectl get endpoints my-service
# Result:
# NAME         ENDPOINTS                      AGE
# my-service   10.0.1.5:8080,10.0.1.6:8080   5m
```

### How to Fix It
✓ If a Pod is missing from Endpoints: Check `kubectl get pods` (is it alive?)
✓ If a Pod fails → it's removed from Endpoints → Service no longer sends traffic to it

---

## 7. What is OOMKilled?

### The Concept
OOM = "Out Of Memory" = **Memory ran out**.

### The Analogy
The coffee machine fills the cup so much that it overflows and breaks:
1. Normal: fill to the brim
2. Bad: try to fill more than it holds
3. Result: **OVERFLOWS! Machine breaks!**

Kubernetes kills the app: "No more space, DIE!"

### The Technique
What happened:
- Kubernetes has **LIMITS**: "This Pod can use maximum 512MB"
- Your app tried to use 1GB
- Kubernetes executes: **SIGKILL** (kills the app without warning)

### Real Example
```yaml
# BAD: no memory limit
spec:
  containers:
  - name: app
    image: my-app:v1
    # ← No limit → app uses 2GB → OOMKilled

# GOOD: with reasonable limit
spec:
  containers:
  - name: app
    image: my-app:v1
    resources:
      limits:
        memory: "512Mi"  # ← Clear limit
      requests:
        memory: "256Mi"  # ← Minimum needed
```

### How to Fix It
✓ **Option 1**: Give more memory to the Pod (increase `limits`)
✓ **Option 2**: Optimize your code to use less memory (review loops, caches, queries)
✓ Use `kubectl top pod <name>` to see how much memory you're really using

---

## 8. What is a Probe?

### The Concept
A "Probe" = A **health check** that Kubernetes does **EVERY X SECONDS**.

### The Analogy
A doctor in the coffee shop:
- Every 10 seconds: "Are you alive? Did you respond?"
- If you respond: ✓ Alive
- If you don't respond: ✗ Dead → bring it back to life (restart)

### The Technique
**3 types of Probes:**

1. **StartupProbe**: "Are you started yet?"
   - Waits for the app to be ready before sending traffic
   - Example: PostgreSQL takes 5 seconds to initialize

2. **LivenessProbe**: "Are you still alive?"
   - If it doesn't respond → restart the app
   - Detects frozen apps (zombie processes)

3. **ReadinessProbe**: "Ready to serve?"
   - If it fails → doesn't receive traffic
   - Useful: "I'm alive but downloading data, wait"

### Real Example
```yaml
spec:
  containers:
  - name: app
    image: my-app:v1
    
    # Health check: Kubernetes does "curl http://localhost:8080/health" every 10 sec
    livenessProbe:
      httpGet:
        path: /health
        port: 8080
      initialDelaySeconds: 30  # Wait 30 sec before first check
      periodSeconds: 10         # Check every 10 seconds
      
    # Readiness check: ready to serve?
    readinessProbe:
      httpGet:
        path: /ready
        port: 8080
      periodSeconds: 5
```

What happens:
- `GET http://localhost:8080/health` returns **200 OK** → ✓ Alive
- `GET http://localhost:8080/health` returns **500 Error** or timeout → ✗ Dead → Restart

### How to Fix It
✓ Implement a `/health` endpoint in your app
✓ Return 200 OK if healthy, 500 if not
✓ Adjust `initialDelaySeconds` if your app takes time to start

---

## 9. What is a Namespace?

### The Concept
A "Namespace" = A **"separate world"** inside Kubernetes.

### The Analogy
You have 3 coffee shops:
- Coffee Shop 1 (dev): testing with "fake" customers, new machines
- Coffee Shop 2 (staging): almost real, real customers but controlled
- Coffee Shop 3 (production): REAL, real customers, real money

Each shop is its own "world":
- Its own employees
- Its own machines
- Its own money
- **They DON'T see each other**

### The Technique
Inside each Namespace:
- Its own **Pods**
- Its own **Services**
- Its own **Configurations**
- They **ISOLATE from each other** (can't communicate)

Technical analogy:
- Namespace = VPC (Virtual Private Cloud) of Kubernetes
- Pods in different Namespaces CANNOT talk directly

### Real Example
```bash
# See all Namespaces
kubectl get namespaces

# Create a new Namespace
kubectl create namespace dev

# Deploy app in specific Namespace
kubectl apply -f deployment.yaml --namespace dev

# See Pods in 'dev' (not in 'default')
kubectl get pods --namespace dev

# Service in 'dev' → address: my-service.dev.svc.cluster.local
# Service in 'default' → address: my-service.default.svc.cluster.local
```

### How to Fix It
✓ Use Namespaces to **isolate environments** (dev, staging, prod)
✓ Use Namespaces to **isolate teams** (Team A, Team B)
✓ If you need communication between Namespaces, use full DNS: `service.namespace.svc.cluster.local`

---

## 10. What is a Deployment?

### The Concept
A "Deployment" = A **"recipe"** that Kubernetes follows automatically.

### The Analogy
You tell the **coffee shop manager**:
- "I want **ALWAYS 5 coffee machines** running"
- The manager: "OK, I'll buy 5, and if one breaks, I'll buy another"
- Result: Always 5 machines (even if some fail)

### The Technique
The Deployment tells Kubernetes:
```
Keep 5 Pods running ALL THE TIME
If one dies → create another to replace it
If I need to update → update safely
```

What a Deployment does:
1. **Replicas**: "Create N copies of my app"
2. **Self-healing**: "If one dies, create another"
3. **Rolling updates**: "Update without stopping service"
4. **Rollback**: "Go back to previous version if it fails"
5. **Scaling**: "Increase/decrease replicas live"

### Real Example
```yaml
# deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: my-app
spec:
  replicas: 5  # ← "I want 5 machines (Pods) always"
  
  selector:
    matchLabels:
      app: my-app
  
  template:
    metadata:
      labels:
        app: my-app
    spec:
      containers:
      - name: app
        image: my-app:v1
        ports:
        - containerPort: 8080
```

What happens:
```bash
kubectl apply -f deployment.yaml
# Kubernetes creates 5 Pods of my-app
# If one dies → Kubernetes creates another immediately
# kubectl get pods
# my-app-5f8c9-abc12   Running
# my-app-5f8c9-def45   Running
# my-app-5f8c9-ghi78   Running
# my-app-5f8c9-jkl90   Running
# my-app-5f8c9-mno34   Running
# (Always 5)
```

### How to Fix It
✓ Define `replicas` based on demand
✓ Use `kubectl scale deployment my-app --replicas 10` to change live
✓ Use `kubectl rollout undo` if something fails during update

---

## Quick Summary (Cheat Sheet)

| Concept | Analogy | Solution |
|---------|---------|----------|
| **PID 1** | Coffee shop manager | Make your app PID 1 |
| **Daemon** | Invisible kitchen staff | Set "daemon off" |
| **127.0.0.1 vs 0.0.0.0** | Closed door vs open door | Listen on 0.0.0.0 |
| **ImagePullBackOff** | Can't find the coffee machine | Verify image URL |
| **CrashLoopBackOff** | Machine burns over and over | Read logs and fix bug |
| **Endpoint** | Physical address of each machine | Check `kubectl get endpoints` |
| **OOMKilled** | Machine too full to hold more | Increase memory or optimize code |
| **Probe** | Doctor checks every 10 seconds | Implement `/health` endpoint |
| **Namespace** | Separate coffee shops (dev, prod) | Isolate environments with Namespaces |
| **Deployment** | Manager's recipe: "5 machines always" | Define replicas, let Kubernetes maintain |

---

## Next Steps

✓ Each explanation has: Coffee analogy + Technical + Example
✓ Language for kids 12+ (no circular jargon)
✓ Practical: you can copy-paste and understand immediately

**Next reading:** `README-EN.md` (complete workshop guide)
