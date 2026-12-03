# Index and Roadmap: KubeCafé QA

**Last updated:** December 2, 2024  
**Version:** 1.0 (English)

---

## PART 1: WHERE DO I START?

Choose your learning path based on your starting point. All time estimates include reading + reflection.

### 🌱 Route A: Complete Beginner
**For:** Never heard of Kubernetes, first time with QA automation  
**Total time:** ~1 hour

1. **[CAPITULO-0-KUBERNETES-101-ES.md](./CAPITULO-0-KUBERNETES-101-ES.md)** — What is Kubernetes? (20 min)
   - Analogies with real cafes
   - 10 key concepts explained for kids

2. **When you see an unfamiliar word:** [GLOSARIO-INTERACTIVO.html](./glosario/index.html) *(quick lookup)*  
   - Search any confusing term
   - Includes synonyms and examples

3. **[EXPLICACIONES-CLAVE-MEJORADAS-ES.md](./EXPLICACIONES-CLAVE-MEJORADAS-ES.md)** — The 10 hardest terms (10 min)
   - Pod, Deployment, Service, Ingress, ConfigMap...
   - Cafe analogies + real examples

4. **Now go here:** [README.md](../README.md) — Project intro (10 min)
   - What is kubecafe-qa
   - Why it exists
   - Overall structure

5. **Watch the GIFs:** [docs/gifs/](./gifs/) — Visual workflow (5 min)
   - 5 short videos of the workflow
   - No dialogue, just animations

**✓ Now you're ready for Route B**

---

### 🎯 Route B: Intermediate
**For:** Saw Kubernetes, want to understand QA automation for this project  
**Total time:** ~1 hour

1. **[README.md](../README.md)** — Quick context (5 min)
   - Skip CAPITULO-0

2. **[ANALOGIA-COMPLETA-EN.md](./ANALOGIA-COMPLETA-EN.md)** — Cafe ↔ K8s mapping (22 concepts) (15 min)
   - Equivalence table
   - Specific use cases

3. **GIFs:** [docs/gifs/](./gifs/) — Visualize the workflow (10 min)
   - Consistent color palette
   - Verify your visual understanding

4. **[ESCENARIOS-CON-EJEMPLOS-EN.md](./ESCENARIOS-CON-EJEMPLOS-EN.md)** — 7 weeks with real code (30 min)
   - Week 00: Setup
   - Weeks 01-06: Testing challenges
   - Real Gherkin code

**✓ Now you're ready for Route C or implementation**

---

### 🚀 Route C: Advanced
**For:** Understand Kubernetes, want to implement testing suite or contribute  
**Total time:** ~1.5 hours

1. **[README.md](../README.md)** — English version (5 min)
   - Skip CAPITULO-0

2. **[ARQUITECTURA-VISUAL-EN.md](./ARQUITECTURA-VISUAL-EN.md)** — Pytest-BDD + Screenplay (20 min)
   - Design pattern
   - Structure: steps, oracle, features

3. **Run the project:**
   ```bash
   cd ~/Projects/kubecafe-qa
   make install      # ~5 min
   make test         # ~5 min
   ```

4. **[tests/README.md](../tests/README.md)** — How tests are written (10 min)
   - Structure of features/
   - Step by step of a test

5. **Read source code:** [tests/features/](../tests/features/) and [tests/oracle/](../tests/oracle/) (30 min)
   - Start with `test_basic.feature`
   - Follow with `conftest.py`

6. **CI/CD validation:** [VALIDACION.md](./VALIDACION.md) — Full audit (20 min)
   - How to run mutants
   - Coverage metrics

**✓ Now you can contribute or adapt for your case**

---

## PART 2: COMPLETE INDEX (CLICKABLE)

```
📚 KUBECAFE QA DOCUMENTATION — ALL ROUTES CONVERGE HERE
```

### 🚀 START HERE (Required for everyone)

| Document | Duration | For whom |
|----------|----------|----------|
| [CAPITULO-0-KUBERNETES-101-ES.md](./CAPITULO-0-KUBERNETES-101-ES.md) | 20 min | Absolute beginners |
| [README.md](../README.md) | 10 min | Everyone |
| [GLOSARIO-INTERACTIVO.html](./glosario/index.html) | 5 min per word | When confused |

---

### 📖 UNDERSTANDING THE ANALOGY (Conceptual)

| Document | Duration | What you'll learn |
|----------|----------|---|
| [ANALOGIA-COMPLETA-EN.md](./ANALOGIA-COMPLETA-EN.md) | 15 min | 22 K8s concepts mapped to cafe |
| [EXPLICACIONES-CLAVE-MEJORADAS-ES.md](./EXPLICACIONES-CLAVE-MEJORADAS-ES.md) | 10 min | Pod, Deployment, Service, Ingress... |
| [COMO-LEER-ESTE-PROYECTO.md](./COMO-LEER-ESTE-PROYECTO.md) | 10 min | Repository structure |

---

### 🧪 UNDERSTANDING THE CHALLENGES (Practical - 7 weeks)

| Material | Duration | Content |
|----------|----------|----------|
| [ESCENARIOS-CON-EJEMPLOS-EN.md](./ESCENARIOS-CON-EJEMPLOS-EN.md) | 45 min | 7 weeks with real Gherkin |
| [docs/bitacoras/](./bitacoras/) | 15 min per week | Weekly reflection (00-05) |
| [TRAZABILIDAD-VISUAL.md](./TRAZABILIDAD-VISUAL.md) | 10 min | Challenge → Lesson → Code |
| [COMO-LEER-LAS-BITACORAS-EN.md](./COMO-LEER-LAS-BITACORAS-EN.md) | 5 min | Guide to interpreting findings |

---

### 🏗️ UNDERSTANDING THE ARCHITECTURE (Technical)

| Document | Duration | What it covers |
|----------|----------|----------|
| [ARQUITECTURA-VISUAL-EN.md](./ARQUITECTURA-VISUAL-EN.md) | 20 min | Pytest-BDD + Screenplay pattern |
| [tests/README.md](../tests/README.md) | 10 min | Structure of tests/ |
| [TRAZABILIDAD-RETO-A-RETO-EN.md](./TRAZABILIDAD-RETO-A-RETO-EN.md) | 15 min | Detailed table (Challenge 00-28) |
| [MATRIZ-EVIDENCIA.md](./MATRIZ-EVIDENCIA.md) | 10 min | Official validator vs Pytest |

---

### 📊 VERIFYING QUALITY (Metrics)

| Resource | Type | Usage |
|----------|------|-------|
| [METRICAS-DASHBOARD.html](./METRICAS-DASHBOARD.html) | Interactive | Open in browser, explore trends |
| [METRICAS-Y-EVIDENCIA-EN.md](./METRICAS-Y-EVIDENCIA-EN.md) | Markdown | Interpretation of numbers |
| [VALIDACION.md](./VALIDACION.md) | Guide | How to run full audit |
| [plan-ponerse-al-dia.md](./plan-ponerse-al-dia.md) | Checklist | If context is missing |

---

### 💻 RUNNING THE CODE

| Location | What it is | How to use it |
|----------|---------|-----------|
| [Makefile](../Makefile) | Automation | `make test`, `make install`, etc. |
| [tests/features/](../tests/features/) | Gherkin scenarios | 100+ test cases, 7 weeks |
| [tests/oracle/](../tests/oracle/) | Functional validators | Ground truth oracles |
| [tests/conftest.py](../tests/conftest.py) | Pytest setup | Fixtures, parametrization |
| [docs/3d/](./3d/) | Interactive 3D UI | Open `index.html` in browser |

---

### 📺 SEEING IT IN ACTION

| Folder | Content | Duration |
|--------|---------|----------|
| [docs/gifs/](./gifs/) | 5 no-dialogue videos | 1 min each |
| [docs/3d/](./3d/) | Interactive 3D interface | 5-10 min exploration |
| [docs/aprende/](./aprende/) | Extra visual material | Variable |

---

## PART 3: HOW TO USE THIS PROJECT BY YOUR ROLE

### 👨‍🎓 You're a STUDENT in the "De Cero a Capitán" course

**Week 1:**
1. Read CAPITULO-0-KUBERNETES-101
2. Read README.md
3. Watch GIFs (5 min)

**Each week (weeks 1-7):**
1. Open your week in [ESCENARIOS-CON-EJEMPLOS-EN.md](./ESCENARIOS-CON-EJEMPLOS-EN.md)
2. Read the challenge (5 min)
3. Run the code: `make test`
4. Consult GLOSARIO if confused
5. Write your reflection in [bitacoras/bitacora-semana-X.md](./bitacoras/)
   - Template: what I understood, what was hard, what I learned

**At the end:**
- Verify your portfolio in [TRAZABILIDAD-RETO-A-RETO-EN.md](./TRAZABILIDAD-RETO-A-RETO-EN.md)
- Show [METRICAS-DASHBOARD.html](./METRICAS-DASHBOARD.html) in interviews

---

### 👨‍🏫 You're a TEACHER / INSTRUCTOR

**Initial class:**
1. Project [CAPITULO-0-KUBERNETES-101-ES.md](./CAPITULO-0-KUBERNETES-101-ES.md) (20 min)
2. Then show [docs/3d/](./3d/) on screen (5 min)
   - Open in browser: `file://~/Projects/kubecafe-qa/docs/3d/index.html`

**Each week:**
1. Show relevant [docs/gifs/](./gifs/) (1 min)
2. Have students read their week's scenario
3. Review journals (10 min)

**For grading:**
- Dashboard [METRICAS-DASHBOARD.html](./METRICAS-DASHBOARD.html) → learning traceability
- Table [TRAZABILIDAD-RETO-A-RETO-EN.md](./TRAZABILIDAD-RETO-A-RETO-EN.md) → verifiability

---

### 🧪 You're a QA AUTOMATION ENGINEER

**Initial setup:**
```bash
make install
make test
```

**Understanding the framework:**
1. Read [ARQUITECTURA-VISUAL-EN.md](./ARQUITECTURA-VISUAL-EN.md) (20 min)
2. Read [tests/README.md](../tests/README.md) (10 min)
3. Open [tests/features/test_basic.feature](../tests/features/test_basic.feature)
4. Open [tests/conftest.py](../tests/conftest.py)

**Adapt for YOUR use case:**
1. Copy structure: `tests/features/`, `tests/oracle/`, `conftest.py`
2. Modify Gherkin for your scenarios
3. Extend oracle with your validators
4. Run `make test` to verify

**Validate coverage:**
```bash
make validate  # Run mutants + coverage
```

---

### 🔍 You're a RECRUITER / REVIEWER

**In 15 minutes, verify professionalism:**

1. Open [METRICAS-DASHBOARD.html](./METRICAS-DASHBOARD.html) (2 min)
   - Verify: coverage, mutants, failed cases

2. Read [README.md](../README.md) quickly (5 min)
   - Verify: clear methodology, educational focus

3. Review [TRAZABILIDAD-RETO-A-RETO-EN.md](./TRAZABILIDAD-RETO-A-RETO-EN.md) (5 min)
   - Verify: 29 traceable challenges, embedded evidence

4. Open 1-2 journals from [docs/bitacoras/](./bitacoras/) (3 min)
   - Verify: professional reflection, not copy-paste

**LinkedIn conclusion:** "Differentiated QA portfolio. Reusable framework. Clear education."

---

### 👨‍💼 You're a LEADER / STAKEHOLDER

**Question:** What can we review in 30 minutes?

**Answer:**
1. [METRICAS-DASHBOARD.html](./METRICAS-DASHBOARD.html) — Live metrics (5 min)
2. [README.md](../README.md) — Executive summary (5 min)
3. 3D demo: [docs/3d/](./3d/) (10 min)
4. 1 journal from [docs/bitacoras/](./bitacoras/) — Learning quality (5 min)
5. [VALIDACION.md](./VALIDACION.md) — Technical guarantee (5 min)

---

## PART 4: TIME EQUIVALENCE

| Route | Total | What you achieve | For whom |
|-------|-------|---|-----------|
| A (Beginner) | 1 hour | Understand K8s and project | New to testing |
| B (Intermediate) | 1 hour | Can implement features | QA with K8s basics |
| C (Advanced) | 1.5 hours | Can contribute / adapt | Expert QA engineers |
| Teacher (week 1) | 30 min | Materials ready for class | Educators |
| Recruiter (review) | 15 min | Quality verdict | Reviewers |
| Execute 1 week | 45 min | 15-20 test cases passing | Students |

---

## PART 5: WHAT EXACTLY IS THIS PROJECT?

### In 1 sentence:
> An educational QA automation framework for Kubernetes that transforms 29 challenges from the "De Cero a Capitán" course into 100+ verified test cases, with bilingual documentation accessible to kids 12+ and an interactive dashboard.

---

### The problem it solves:
- Kubernetes courses exist, but without integrated QA automation
- QA automation courses exist, but without real Kubernetes
- QA educational material in English, little accessible in Spanish
- Hard to verify learning in a professional context

---

### The solution:
1. **29 concrete challenges** from the "De Cero a Capitán" course
2. **Mapped to 100+ test cases** with Pytest-BDD
3. **Functional oracles** (ground truth validators)
4. **Bilingual documentation** (es/en)
5. **Interactive 3D UI** to visualize concepts
6. **Dashboard** with live metrics (coverage, mutants, flakiness)
7. **Weekly journals** for student reflection

---

### Value by role:

| Role | Value | Measure |
|------|-------|---------|
| **Student** | Differentiated professional portfolio | Visible on LinkedIn / GitHub |
| **QA Engineer** | Reusable framework | Adapt for your use case |
| **Educator** | Structured and verifiable material | Learning metrics |
| **Recruiter** | Evidence of TDD + professional testing | Interactive dashboard |
| **Company** | QA automation as output standard | Implicit certification |

---

### Final numbers:
- **29** course challenges
- **100+** test cases (Gherkin)
- **22** K8s concepts mapped
- **7** weeks of content
- **5** demo videos
- **1** interactive dashboard
- **2** languages (es/en)
- **147** lines of technical documentation
- **100%** traceable: Challenge → Code → Evidence

---

## QUICK NAVIGATION

```
Beginner? → Route A (CAPITULO-0)
Intermediate? → Route B (ANALOGIA-COMPLETA)
Advanced? → Route C (ARQUITECTURA-VISUAL)

Don't know what X means? → GLOSARIO-INTERACTIVO

Confused about your week? → ESCENARIOS-CON-EJEMPLOS + bitacoras/

Want to see code? → tests/features/ + tests/oracle/

Need to verify quality? → METRICAS-DASHBOARD.html

Teacher? → Show CAPITULO-0 + 3D + Dashboard

Recruiter? → Dashboard + README + 1 journal
```

---

## CREDITS AND VERSIONS

- **v1.0** (Dec 2, 2024): Initial bilingual roadmap
- **Author:** Cristian Guerra
- **Project:** KubeCafé QA — Education + Testing
- **License:** MIT (check LICENSE in root)

---

**Last updated:** December 2, 2024  
**Changes since v0.9:** Initial roadmap and index structure complete

