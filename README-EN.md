# KubeCafé QA — From Kitchen to Kubernetes Café

Hello! Imagine that Kubernetes is a **super-automated coffee shop**. This project teaches you how it works by testing each challenge from the Kubernetes workshop using a method a detective would use: find clues, find the problem, fix it, and verify it's really fixed.

## What is KubeCafé?

KubeCafé QA is a **quality lab** for 7 weeks of Kubernetes. Instead of just doing the course challenges, here we **test that they actually work** — not just with words, but with evidence: logs, timestamps, and numbers.

Each week has 4-6 challenges. For each challenge we run **3 tests**:

1. **Negative:** We see that the broken challenge fails (as expected)
2. **Positive:** We see that the fixed challenge works (success)
3. **Mutant:** We break the fixed challenge and verify that the test detects it (the test is not blind)

Result: confidence that our tests are actually useful.

## The Coffee Shop Analogy ☕

This project uses a simple analogy: Kubernetes is an **automated coffee shop**.

| Real Concept | In KubeCafé | In Kubernetes | What It Does |
|---|---|---|---|
| Coffee bean | Code (app.py) | Container image | The "what" we do |
| Coffee grinder | Dockerfile | Build system | How we prepare it |
| Coffee machine | Pod | Pod | Where it runs |
| Barista | kubelet | Node component | Who takes care of it |
| Counter | Service | Service | Where we serve it |
| Menu of the day | ConfigMap | ConfigMap | What we offer |
| Secret recipe | Secret | Secret | What we keep hidden |
| Shelves | PersistentVolume | PV | Where we store it |
| Kitchen manager | Deployment | Deployment | Who organizes it |
| Franchise owner | Helm | Helm | Who packages it all |

See more in `/docs/ANALOGIA-COMPLETA-EN.md`.

## How It Works?

```
┌──────────────────────────────────────────────────────────┐
│        The Flow of the 7 Weeks of KubeCafé             │
├──────────────────────────────────────────────────────────┤
│                                                          │
│  Week 00: Docker (Grinder)                              │
│    └─ 5 challenges: build, ENV, host, ports, perms     │
│                                                          │
│  Week 01: Pods (Coffee Machine)                         │
│    └─ 4 challenges: containers, volumes, network       │
│                                                          │
│  Week 02: Deployments (Kitchen Manager)                │
│    └─ 4 challenges: replicas, rolling, rollback        │
│                                                          │
│  Week 03: Services (Counter)                            │
│    └─ 4 challenges: ClusterIP, NodePort, LoadBalancer  │
│                                                          │
│  Week 04: Configuration (Menu)                          │
│    └─ 5 challenges: ConfigMap, Secret, mount           │
│                                                          │
│  Week 05: Health (Café Doctor)                          │
│    └─ 4 challenges: liveness, readiness, security      │
│                                                          │
│  Week 06: Helm (Franchise)                              │
│    └─ 6 challenges: charts, values, templates          │
│                                                          │
└──────────────────────────────────────────────────────────┘
```

## The 7 Challenges per Week

| Week | Topic | Challenges | What You Learn | Analogy |
|---|---|---|---|---|
| 00 | Docker | 5 | How to pack code | Coffee grinder |
| 01 | Pods | 4 | Where code runs | Coffee machine |
| 02 | Deployments | 4 | How to replicate machines | Kitchen manager |
| 03 | Services | 4 | How to serve the drink | Counter |
| 04 | Configuration | 5 | What we say and store | Menu and secret recipe |
| 05 | Health | 4 | How to know if it works | Café doctor |
| 06 | Helm | 6 | How to package everything together | Franchise owner |

## How to Run the Tests

### Requirements

- Python 3.8+
- Docker 29+
- Kind (Kubernetes in Docker)
- kubectl

### Installation

```bash
cd ~/Projects/kubecafe-qa
make install
```

### Run all tests

```bash
make test
```

Generates **logs with timestamps**. Each run is archived in `evidencias/`.

### Run tests for one week

```bash
make test week=00
make test week=03
```

### Verify that tools are configured

```bash
make fixtures
```

## What Does It Mean When a Test "Passes"?

A test "passes" when:

1. **Negative PASSES:** The broken file fails (as it should)
2. **Positive PASSES:** The fixed file works (success)
3. **Mutant PASSES:** We break the fixed file and it fails (the test is smart)

If any fails, **something is wrong** — either in the code, in the test, or in the test itself.

Result: **confidence**.

## Interesting Findings

During QA, we found **26 defects** in the official course validator:

- **22 false positives:** The validator says "passes" but shouldn't pass
- **4 false negatives:** The validator says "fails" but should pass

Example Week 00: The official validator didn't detect that a Dockerfile without `daemon off;` causes Nginx to exit immediately. Our tests catch it.

See complete evidence in `docs/VALIDACION.md`.

## Folder Structure

```
kubecafe-qa/
├── README-ES.md              This file (Spanish)
├── README-EN.md              This file (English)
│
├── tests/
│   ├── conftest.py           pytest configuration
│   ├── features/             .feature files (Gherkin BDD)
│   ├── steps/                Python steps (Gherkin → actions)
│   └── oracle/               Functional verifiers (truth)
│
├── docs/
│   ├── ANALOGIA-COMPLETA-EN.md    Coffee ↔ Kubernetes mapping
│   ├── ESCENARIOS-CON-EJEMPLOS-EN.md  7 weeks detailed
│   ├── COMO-LEER-LAS-BITACORAS-EN.md  Finding guide
│   ├── ARQUITECTURA-VISUAL-EN.md      How we test (pytest-bdd)
│   ├── METRICAS-Y-EVIDENCIA-EN.md     How we know it works
│   │
│   └── 3d/                   Interactive visualizations
│
├── evidencias/               Logs and test results
├── vault/                    Study notes (Obsidian)
└── bin/                      Tools (mutation, etc.)
```

## Interactive 3D Visualization

Two interactive figures (open in browser, no server):

### From Docker to Kubernetes

Complete journey: code → container → Kubernetes. Each stage shows where QA checks.

**File:** `docs/3d/de-docker-a-kubernetes.html`

### Kubernetes Diagnostic

Seven common problems and how to fix them:
- ImagePullBackOff
- CrashLoopBackOff
- Pending
- CreateContainerConfigError
- Service without Endpoints
- OOMKilled
- Probe failures

**File:** `docs/3d/diagnostico-kubernetes.html`

## Contributing

### Add a new challenge

1. Create `.feature` in `tests/features/week_NN_topic.feature`
2. Write steps in `tests/steps/week_NN_steps.py`
3. Create oracle in `tests/oracle/`
4. Document findings in `docs/scenarios/week-NN/`
5. Run: `make test week=NN`

### Style

- **No emojis** in technical documentation
- **Timestamps** in all logs
- **Clear tables:** obvious columns
- **Real code:** no pseudocode
- **Consistent analogies:** coffee all the way

## Metrics and Evidence

Each run generates:

- Exact timestamp of start/end
- Log per case (negative, positive, mutant)
- Traceability matrix: Requirement → Step → Verification → Result
- JSON with metadata (duration, Kubernetes version)

**File:**
```
evidencias/week-00/20241202-143022/
├── week-00.log
├── results.json
└── environment.txt
```

## References

- Original course: https://github.com/edwinbermudez91/Fundamentos-Kubernetes
- Pytest-BDD: https://pytest-bdd.readthedocs.io/
- Screenpy (testing pattern): https://screenpy-docs.readthedocs.io/
- Kind (Kubernetes in Docker): https://kind.sigs.k8s.io/

## Recommended Reading

1. Start here: `/docs/ANALOGIA-COMPLETA-EN.md`
2. Then study: `/docs/ESCENARIOS-CON-EJEMPLOS-EN.md`
3. Go deep: `/docs/ARQUITECTURA-VISUAL-EN.md`
4. Verify: `/docs/METRICAS-Y-EVIDENCIA-EN.md`

## Author

Cristian Guerra ([@criguex](https://github.com/criguex))

KubeCafé Workshop, 2024. Cloud Native Medellín (CNCF).

---

**Ready to start?** Run:
```bash
make install
make test week=00
```
