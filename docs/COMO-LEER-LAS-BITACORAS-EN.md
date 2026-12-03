# How to Read the Logs — Beginner's Guide

A **log** is a technical diary. It records what happened, when it happened, and why.

## What is a Log?

A log is a **document where we record findings**. It has:

1. **When:** Exact date and time
2. **What:** What problem we found
3. **Why:** The root cause
4. **What it means:** The lesson

## The 3 Main Sections

### Section 1: The Summary (Short Paragraph)

```markdown
# Log — Week 00

Finding: The official course validator passes a broken Dockerfile.

Challenge: 01-dockerfile-without-daemon-off
Version: nginx:alpine, Dockerfile without "daemon off;"
Behavior: Container starts but dies immediately.
```

**What does it mean?**
- Validator says "pass" but shouldn't
- Dockerfile is broken
- Container dies

### Section 2: The Evidence (What We Saw)

```markdown
## Evidence

### Step 1: Build
```bash
$ docker build -t test-01 .
...
Successfully built abc123
```

### Step 2: Run
```bash
$ docker run -d test-01
c5f4e8b2a1
$ sleep 2
$ docker inspect --format='{{.State.Running}}' c5f4e8b2a1
false  ← PROBLEM: Container dies
```

### Step 3: Logs
```bash
$ docker logs c5f4e8b2a1
(no output = nginx left)
```
```

**What does it mean?**
- We built the image
- Container started (ID: c5f4e8b2a1)
- We waited 2 seconds
- We asked: "Are you running?" Answer: **false** (dead)
- Logs are empty (Nginx never wrote anything)

### Section 3: Root Cause (Why It Happened)

```markdown
## Root Cause

The Dockerfile has:
```dockerfile
CMD ["nginx"]
```

Nginx by default goes to background (`daemon on`).
In Docker, if PID 1 dies, the container dies.
```

**What does it mean?**
- Nginx tries to do: `daemon on`
- When a process is a daemon, it exits
- Container thinks: "Nothing to do" → dies

### Section 4: The Lesson (What We Learn)

```markdown
## Lesson

Golden Rule: PID 1 cannot go to background.

If you need a process to stay alive:
```dockerfile
CMD ["nginx", "-g", "daemon off;"]
```

Now Nginx runs in FOREGROUND. Container lives.
```

**What does it mean?**
- For a container to live, main process must run in foreground
- Nginx has a special flag: `-g "daemon off;"`
- With that, Nginx stays in foreground

---

## Read a Real Log: Step by Step

### Log Week 02

```markdown
# Log — Week 02 (Deployments)

Finding: A Deployment says replicas: 5 but only starts 3 Pods.

Challenge: 02-deployment-without-selector
Version: nginx:latest
Behavior: Deployment stuck. 0/5 ready.
```

**Step 1: What's the Problem?**
- I start a Deployment
- I say "I want 5 machines"
- Kubernetes says "OK" but only starts 3
- The 5 never appear

**Step 2: The Evidence**

```bash
$ kubectl get deployment
NAME   READY   UP-TO-DATE   AVAILABLE
cafe   3/5     3            3

$ kubectl describe deployment cafe
Selector: app=cafe
...
Pods Status: 3 Active, 0 Waiting, 0 Succeeded, 0 Failed
```

**What does it mean?**
- Expected: 5 Pods
- Actual: 3 Pods
- Deployment is "stuck"

**Step 3: Search for the Cause**

```bash
$ kubectl get pods -L app
NAME                  READY   STATUS    APP
cafe-abc123           1/1     Running   cafe       ← Started
cafe-def456           1/1     Running   cafe       ← Started
cafe-ghi789           1/1     Running   cafe       ← Started
```

Question: "Why only 3?" I look at the Deployment YAML:

```yaml
spec:
  replicas: 5
  selector:
    matchLabels:
      app: cafe
  template:
    metadata:
      labels:
        app: cafe-other  ← PROBLEM: Doesn't match
```

**What does it mean?**
- Deployment looks for Pods with label `app=cafe`
- But it starts Pods with label `app=cafe-other`
- Finds 0 that match
- Starts 5 new ones
- But then sees selector doesn't match anything
- Gets confused
- Only 3 Pods stay alive by accident (old version that had `app=cafe`)

**Step 4: The Lesson**

```markdown
Golden Rule: Selector MUST match labels exactly.

Correct:
```yaml
selector:
  matchLabels:
    app: cafe
template:
  labels:
    app: cafe  ← Same
```
```

---

## The 7 Most Common Findings

| Week | Finding | Symptom | Cause |
|---|---|---|---|
| 00 | PID 1 in background | Container dies | `nginx` without `-g daemon off;` |
| 00 | Missing ENV | App fails | `ENV API_KEY` doesn't exist |
| 01 | Image doesn't exist | ImagePullBackOff | Typo |
| 02 | Selector ≠ label | 0/5 Pods | Mismatch |
| 03 | Service without Endpoints | Traffic lost | Selector ≠ label |
| 04 | ConfigMap doesn't exist | CreateContainerConfigError | Not created |
| 05 | No probes | Dead Pods get traffic | Missing healthcheck |

---

## How to Read Timestamps

Each log has timestamps (exact dates and times):

```
2024-12-02T14:30:22Z — Negative starts
2024-12-02T14:30:35Z — Negative ends (13 seconds)
2024-12-02T14:30:35Z — Positive starts
2024-12-02T14:30:49Z — Positive ends (14 seconds)
2024-12-02T14:30:49Z — Mutant starts
2024-12-02T14:31:02Z — Mutant ends (13 seconds)
```

**Why does it matter?**
- Each cycle should be fast (< 20 seconds)
- If it takes long, something is slow
- If cycles are missing, something broke

---

## What to Do If You Don't Understand a Log

1. **Read the Summary** — What's the problem?
2. **Read the Evidence** — What commands were executed?
3. **Read the Cause** — Why did it happen?
4. **Read the Lesson** — What shouldn't I do?

If you still don't understand, ask. Logs should be clear.

---

**Recommended reading:**
- Back to: `/docs/ESCENARIOS-CON-EJEMPLOS-EN.md` (real challenges)
- See: `/vault/logs/` (complete project logs)
