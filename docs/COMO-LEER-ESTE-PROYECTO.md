# Cómo Leer Este Proyecto
## How to Read This Project

**KubeCafé QA — De Bash Scripts a Pytest-BDD + Screenplay**

Este documento es tu hoja de ruta para entender la estructura completa del proyecto, desde lo fundamental hasta lo avanzado.

---

## Español

### 🎯 Punto de Partida

Empieza aquí si es tu primer día en el proyecto:

1. **[README.md](../README.md)** (5 min)
   - ¿Qué es KubeCafé QA?
   - Conceptos clave: negativa, positiva, mutante
   - Cómo correr los tests (make test)

2. **[ANALOGIA-COMPLETA-ES.md](./aprender/ANALOGIA-COMPLETA-ES.md)** (10 min)
   - Analogía KubeCafé (café real, no Kubernetes)
   - Por qué Dockerfile, Pods, Services, Helm

3. **[ESCENARIOS-CON-EJEMPLOS-ES.md](./aprender/ESCENARIOS-CON-EJEMPLOS-ES.md)** (15 min)
   - Reto real: "El contenedor se apaga solo"
   - Paso a paso: diagnóstico, causa raíz, arreglo
   - Test que lo verifica

---

### 📊 Métricas y Evidencia (Este Proyecto)

Ya entiendes la idea. Ahora ve la evidencia verificable:

4. **[TRAZABILIDAD-RETO-A-RETO-ES.md](./TRAZABILIDAD-RETO-A-RETO-ES.md)** (20 min)
   - Tabla gigante: Reto → Síntoma → Causa → Arreglo → Test → Status
   - 32 retos, 100% documentados
   - Verificable contra `evidencias/` en disco

5. **[METRICAS-DASHBOARD.html](./METRICAS-DASHBOARD.html)** (5 min — interactivo)
   - Abre en navegador (no necesita servidor)
   - 5 paneles:
     - Cobertura (gráficos por semana)
     - Hallazgos (26 defectos en validador oficial)
     - Tiempos (benchmark de duración)
     - Trazabilidad (click reto → síntoma + comando + fix)
     - Evidencia (verificabilidad de logs)
   - Bilingüe: botones ES / EN

6. **[MATRIZ-EVIDENCIA.md](./MATRIZ-EVIDENCIA.md)** (20 min)
   - Tabla de evidencia completa
   - ¿El validador oficial y nuestro Pytest coinciden?
   - Hallazgos en ambos validadores
   - Validación de cada número (100% verificable)

---

### 🔍 Profundidad: Bitácoras, Oráculo, Código

Entrada para quien quiere entender la mecánica interna:

7. **[Bitácoras](../vault/bitacoras/bitacora-semana-00.md)** (30 min cada una)
   - `bitacora-semana-00.md` → `bitacora-semana-06.md`
   - Escrito por quién ejecutó cada reto
   - Qué salió bien, qué falló, lecciones

8. **[Oráculo Funcional](../tests/oracle/)** (entendimiento avanzado)
   - `docker_oracle.py` → Comportamiento real en Docker
   - `k8s_oracle.py` → Comportamiento real en Kubernetes
   - No confiamos en regex; medimos valores reales

9. **[Escenarios BDD](../tests/features/)** (refactoring + diseño)
   - `semana_00_docker.feature` → Casos en Gherkin
   - `semana_00_steps.py` → Pasos que ejecutan (Screenplay pattern)
   - Fácil de leer en Gherkin, fácil de debuguear con logs

10. **[Configuración de Pytest](../pytest.ini)** (entendimiento técnico)
    - Markers: `@pytest.mark.negative`, `@pytest.mark.positive`, `@pytest.mark.mutant`
    - Fixtures: `kind_cluster`, `namespace`, cleanup

---

### 📁 Estructura de Carpetas

```
kubecafe-qa/
├── README.md                          Punto de partida
├── Makefile                           Tareas: make test, make test week=00, etc.
├── pytest.ini                         Configuración de Pytest
│
├── docs/
│   ├── COMO-LEER-ESTE-PROYECTO.md    Este archivo
│   ├── TRAZABILIDAD-RETO-A-RETO-ES.md Tabla megadetallada (32 retos)
│   ├── TRAZABILIDAD-RETO-A-RETO-EN.md English version
│   ├── METRICAS-DASHBOARD.html        Dashboard interactivo (abre en navegador)
│   ├── MATRIZ-EVIDENCIA.md            Verificabilidad de evidencia
│   │
│   ├── aprender/                      Guías sin jargón
│   │   ├── ANALOGIA-COMPLETA-ES.md
│   │   ├── ESCENARIOS-CON-EJEMPLOS-ES.md
│   │   └── explicacion-y-notebooklm.md (video + NotebookLM)
│   │
│   ├── 3d/                            Visualizaciones interactivas
│   │   ├── de-docker-a-kubernetes.html
│   │   └── diagnostico-kubernetes.html
│   │
│   ├── semana-*/                      Hallazgos por semana
│   │   ├── hallazgos.md
│   │   └── matriz-trazabilidad.md
│   │
│   ├── validador/                     Auditoría del validador del curso
│   │   └── informe.md
│   │
│   └── guias/                         Cómo contribuir
│       └── COMO-CONTRIBUIR.md
│
├── tests/
│   ├── conftest.py                    Fixtures (Kind cluster, namespaces)
│   ├── features/                      Archivos .feature (BDD)
│   │   ├── semana_00_docker.feature
│   │   ├── semana_01_pods.feature
│   │   └── ...
│   ├── steps/                         Step definitions
│   │   ├── semana_00_steps.py
│   │   └── ...
│   └── oracle/                        Validadores funcionales
│       ├── docker_oracle.py
│       └── k8s_oracle.py
│
├── scripts/
│   ├── run-all-weeks.sh               Ejecutar todas las semanas
│   └── check-fixtures.sh
│
├── qa/                                Suite de auditoría del validador
│   └── validador/
│       ├── mutantes.cjs               37 casos de mutación
│       └── oraculo*.sh                Validadores funcionales
│
├── evidencias/                        Logs y resultados (actualizado después de cada run)
│   ├── semana-00/
│   │   ├── 20261202-104542/           (timestamp = inicio de la corrida)
│   │   │   ├── 00-dockerfile-roto/    (reto)
│   │   │   │   ├── negativa.log       (fallo esperado)
│   │   │   │   ├── positiva.log       (arreglo verifica OK)
│   │   │   │   ├── mutante.log        (defecto reingenierizado)
│   │   │   │   └── metadata.json
│   │   │   └── ...
│   │   └── ...
│   └── validador/
│       ├── mutantes-bot-original.json
│       ├── mutantes-bot-corregido.json
│       └── oraculo-*.txt
│
├── vault/                             Notas de trazabilidad (Obsidian)
│   ├── Home.md
│   ├── bitacoras/
│   │   ├── bitacora-semana-00.md      Qué pasó, lecciones aprendidas
│   │   └── ...
│   ├── semanas/
│   │   ├── semana-00.md               Resumen + concepto + retos
│   │   └── ...
│   ├── metodo/                        Fundamentos de QA
│   │   ├── pruebas-negativa-positiva-mutante.md
│   │   ├── oraculo-funcional.md
│   │   ├── trazabilidad-y-evidencia.md
│   │   └── screenplay-pattern.md
│   └── reportes/
│       ├── validador-26-bugs.md       Auditoría oficial (26 defectos encontrados)
│       └── auditoria-seguridad.md
│
├── fork-snapshot/                     Soluciones entregadas por el curso
│   ├── semana-00/
│   └── ...
│
├── bin/                               Utilidades
│   ├── mutate_line.py                 Reingeniera defectos para tests mutantes
│   └── ...
│
└── _archivo/                          Documentos antiguos (no activo)
    └── bitacoras-vault-borradores/    Borradores previos a vault
```

---

### 🚀 Workflow Práctico

#### Para ejecutar los tests:

```bash
# Todo
make test

# Una semana
make test week=00

# Una semana + verbose
make test week=03 v=1

# Verificar fixtures disponibles
make fixtures
```

#### Para leer evidencia:

```bash
# Logs de semana-00, corrida más reciente
ls -lt evidencias/semana-00/*/negativa.log | head -1 | xargs cat

# Metadatos (timestamp, duración)
cat evidencias/semana-00/20261202-104542/00-dockerfile-roto/metadata.json
```

#### Para revisar hallazgos:

```bash
# Auditoría del validador oficial
cat vault/reportes/validador-26-bugs.md

# Hallazgos de una semana
cat vault/bitacoras/bitacora-semana-03.md
```

---

### 📈 Progresión Recomendada

1. **Principiante** (1-2 horas)
   - Lee: README.md → ANALOGIA → ESCENARIOS
   - Resultado: Entiendes la idea de negativa/positiva/mutante

2. **Intermedio** (2-4 horas)
   - Lee: TRAZABILIDAD-RETO-A-RETO + METRICAS-DASHBOARD (abre en navegador)
   - Haz: `make test week=00`; lee `evidencias/semana-00/*/negativa.log`
   - Resultado: Ves pruebas reales contra comportamiento

3. **Avanzado** (4-8 horas)
   - Lee: Bitácoras + Oráculo funcional + Escenarios BDD
   - Haz: `make test` (suite completa) + revisa logs de retos Helm
   - Resultado: Entiendes diseño de test, cómo escalar

4. **Experto** (8+ horas)
   - Lee: `qa/validador/mutantes.cjs` + `tests/oracle/*.py`
   - Contribuye: Agrega reto nuevo (Semana 07, por ej.)
   - Resultado: Puedes diseñar nuevos tests y oráculos

---

### 🎓 Conceptos Clave Explicados

#### Prueba Negativa
> "El archivo roto del curso debe fallar la aserción"

**Por qué:** Verifica que tu test detecta el problema.
**Ejemplo:** `docker run img id -u` debe retornar `0` (root) si falta `USER`.

#### Prueba Positiva
> "La solución entregada debe pasar"

**Por qué:** Verifica que el test no es falso positivo.
**Ejemplo:** `docker run img id -u` debe retornar `10001` (appuser) después del arreglo.

#### Prueba Mutante
> "Se reintroduce el defecto; la prueba debe fallar"

**Por qué:** Verifica que el test es ciego.
**Ejemplo:** Mutas `USER appuser` → `USER root` en la solución; test debe fallar.

**Resultado:** Confianza = 100% de que el test detecta exactamente lo que debe.

#### Oráculo Funcional
> "Validamos comportamiento real, no regex"

**En lugar de:** `grep "ready"` en texto de salida
**Hacemos:** `kubectl get pod -o json | .status.phase == "Running"`

**Ventaja:** Inmune a cambios de formato, mensajes de error, idioma.

#### Screenplay Pattern
> "Actores ejecutan pasos contra el sistema bajo prueba"

**En lugar de:** Código procedural con muchas aserciones
**Hacemos:** Given-When-Then (Gherkin) → Python → Oráculo

**Ventaja:** Fácil de leer, fácil de debuguear, reutilizable.

---

---

## English

### 🎯 Starting Point

Start here on your first day with the project:

1. **[README.md](../README.md)** (5 min)
   - What is KubeCafé QA?
   - Key concepts: negative, positive, mutant
   - How to run tests (make test)

2. **[ANALOGIA-COMPLETA-EN.md](./aprender/ANALOGIA-COMPLETA-EN.md)** (10 min)
   - KubeCafé analogy (real coffee, not Kubernetes)
   - Why Dockerfile, Pods, Services, Helm

3. **[ESCENARIOS-CON-EJEMPLOS-EN.md](./aprender/ESCENARIOS-CON-EJEMPLOS-EN.md)** (15 min)
   - Real challenge: "Container exits immediately"
   - Step by step: diagnosis, root cause, fix
   - Test that verifies it

---

### 📊 Metrics and Evidence (This Project)

You understand the idea. Now see verifiable evidence:

4. **[TRAZABILIDAD-RETO-A-RETO-EN.md](./TRAZABILIDAD-RETO-A-RETO-EN.md)** (20 min)
   - Giant table: Challenge → Symptom → Cause → Fix → Test → Status
   - 32 challenges, 100% documented
   - Verifiable against `evidencias/` on disk

5. **[METRICAS-DASHBOARD.html](./METRICAS-DASHBOARD.html)** (5 min — interactive)
   - Open in browser (no server needed)
   - 5 panels:
     - Coverage (charts per week)
     - Findings (26 defects in official validator)
     - Timing (benchmark duration)
     - Traceability (click challenge → symptom + command + fix)
     - Evidence (log verifiability)
   - Bilingual: ES / EN buttons

6. **[MATRIZ-EVIDENCIA.md](./MATRIZ-EVIDENCIA.md)** (20 min)
   - Complete evidence table
   - Do official validator and our Pytest agree?
   - Findings in both validators
   - Validation of each number (100% verifiable)

---

### 🔍 Depth: Logs, Oracle, Code

Entry point for those who want to understand internal mechanics:

7. **[Logs](../vault/bitacoras/bitacora-semana-00.md)** (30 min each)
   - `bitacora-semana-00.md` → `bitacora-semana-06.md`
   - Written by whoever executed each challenge
   - What worked, what failed, lessons

8. **[Functional Oracle](../tests/oracle/)** (advanced understanding)
   - `docker_oracle.py` → Real behavior in Docker
   - `k8s_oracle.py` → Real behavior in Kubernetes
   - We don't trust regex; we measure real values

9. **[BDD Scenarios](../tests/features/)** (refactoring + design)
   - `semana_00_docker.feature` → Cases in Gherkin
   - `semana_00_steps.py` → Steps that execute (Screenplay pattern)
   - Easy to read in Gherkin, easy to debug with logs

10. **[Pytest Configuration](../pytest.ini)** (technical understanding)
    - Markers: `@pytest.mark.negative`, `@pytest.mark.positive`, `@pytest.mark.mutant`
    - Fixtures: `kind_cluster`, `namespace`, cleanup

---

### 📁 Folder Structure

```
kubecafe-qa/
├── README.md                          Starting point
├── Makefile                           Tasks: make test, make test week=00, etc.
├── pytest.ini                         Pytest configuration
│
├── docs/
│   ├── COMO-LEER-ESTE-PROYECTO.md    This file
│   ├── TRAZABILIDAD-RETO-A-RETO-EN.md Big table (32 challenges)
│   ├── METRICAS-DASHBOARD.html        Interactive dashboard (open in browser)
│   ├── MATRIZ-EVIDENCIA.md            Evidence verifiability
│   │
│   ├── aprender/                      No-jargon guides
│   │   ├── ANALOGIA-COMPLETA-EN.md
│   │   ├── ESCENARIOS-CON-EJEMPLOS-EN.md
│   │   └── explicacion-y-notebooklm.md (video + NotebookLM)
│   │
│   ├── 3d/                            Interactive visualizations
│   │   ├── de-docker-a-kubernetes.html
│   │   └── diagnostico-kubernetes.html
│   │
│   ├── semana-*/                      Findings per week
│   │   ├── hallazgos.md
│   │   └── matriz-trazabilidad.md
│   │
│   ├── validador/                     Course validator audit
│   │   └── informe.md
│   │
│   └── guias/                         How to contribute
│       └── COMO-CONTRIBUIR.md
│
├── tests/
│   ├── conftest.py                    Fixtures (Kind cluster, namespaces)
│   ├── features/                      .feature files (BDD)
│   │   ├── semana_00_docker.feature
│   │   ├── semana_01_pods.feature
│   │   └── ...
│   ├── steps/                         Step definitions
│   │   ├── semana_00_steps.py
│   │   └── ...
│   └── oracle/                        Functional validators
│       ├── docker_oracle.py
│       └── k8s_oracle.py
│
├── scripts/
│   ├── run-all-weeks.sh               Run all weeks
│   └── check-fixtures.sh
│
├── qa/                                Validator audit suite
│   └── validador/
│       ├── mutantes.cjs               37 mutation cases
│       └── oraculo*.sh                Functional validators
│
├── evidencias/                        Logs and results (updated after each run)
│   ├── semana-00/
│   │   ├── 20261202-104542/           (timestamp = run start)
│   │   │   ├── 00-dockerfile-roto/    (challenge)
│   │   │   │   ├── negativa.log       (expected failure)
│   │   │   │   ├── positiva.log       (fix verifies OK)
│   │   │   │   ├── mutante.log        (defect reintroduced)
│   │   │   │   └── metadata.json
│   │   │   └── ...
│   │   └── ...
│   └── validador/
│       ├── mutantes-bot-original.json
│       ├── mutantes-bot-corregido.json
│       └── oraculo-*.txt
│
├── vault/                             Traceability notes (Obsidian)
│   ├── Home.md
│   ├── bitacoras/
│   │   ├── bitacora-semana-00.md      What happened, lessons learned
│   │   └── ...
│   ├── semanas/
│   │   ├── semana-00.md               Summary + concept + challenges
│   │   └── ...
│   ├── metodo/                        QA fundamentals
│   │   ├── pruebas-negativa-positiva-mutante.md
│   │   ├── oraculo-funcional.md
│   │   ├── trazabilidad-y-evidencia.md
│   │   └── screenplay-pattern.md
│   └── reportes/
│       ├── validador-26-bugs.md       Official audit (26 defects found)
│       └── auditoria-seguridad.md
│
├── fork-snapshot/                     Solutions delivered by course
│   ├── semana-00/
│   └── ...
│
├── bin/                               Utilities
│   ├── mutate_line.py                 Reengineers defects for mutant tests
│   └── ...
│
└── _archivo/                          Old documents (inactive)
    └── bitacoras-vault-borradores/    Drafts before vault
```

---

### 🚀 Practical Workflow

#### To run tests:

```bash
# All
make test

# One week
make test week=00

# One week + verbose
make test week=03 v=1

# Check available fixtures
make fixtures
```

#### To read evidence:

```bash
# Logs from week-00, most recent run
ls -lt evidencias/semana-00/*/negativa.log | head -1 | xargs cat

# Metadata (timestamp, duration)
cat evidencias/semana-00/20261202-104542/00-dockerfile-roto/metadata.json
```

#### To review findings:

```bash
# Official validator audit
cat vault/reportes/validador-26-bugs.md

# Findings from one week
cat vault/bitacoras/bitacora-semana-03.md
```

---

### 📈 Recommended Progression

1. **Beginner** (1-2 hours)
   - Read: README.md → ANALOGIA → ESCENARIOS
   - Result: You understand the idea of negative/positive/mutant

2. **Intermediate** (2-4 hours)
   - Read: TRAZABILIDAD-RETO-A-RETO + METRICAS-DASHBOARD (open in browser)
   - Do: `make test week=00`; read `evidencias/semana-00/*/negativa.log`
   - Result: You see real tests against actual behavior

3. **Advanced** (4-8 hours)
   - Read: Logs + Functional oracle + BDD scenarios
   - Do: `make test` (full suite) + review logs of Helm challenges
   - Result: You understand test design, how to scale

4. **Expert** (8+ hours)
   - Read: `qa/validador/mutantes.cjs` + `tests/oracle/*.py`
   - Contribute: Add new challenge (Week 07, e.g.)
   - Result: You can design new tests and oracles

---

### 🎓 Key Concepts Explained

#### Negative Test
> "The broken course file must fail the assertion"

**Why:** Verifies that your test detects the problem.
**Example:** `docker run img id -u` must return `0` (root) if `USER` is missing.

#### Positive Test
> "The delivered solution must pass"

**Why:** Verifies that the test is not a false positive.
**Example:** `docker run img id -u` must return `10001` (appuser) after the fix.

#### Mutant Test
> "The defect is reintroduced; the test must fail"

**Why:** Verifies that the test is not blind.
**Example:** Mutate `USER appuser` → `USER root` in the solution; test must fail.

**Result:** Confidence = 100% that the test detects exactly what it should.

#### Functional Oracle
> "We validate real behavior, not regex"

**Instead of:** `grep "ready"` in output text
**We do:** `kubectl get pod -o json | .status.phase == "Running"`

**Advantage:** Immune to format changes, error messages, language.

#### Screenplay Pattern
> "Actors execute steps against the system under test"

**Instead of:** Procedural code with many assertions
**We do:** Given-When-Then (Gherkin) → Python → Oracle

**Advantage:** Easy to read, easy to debug, reusable.

---

**Last Updated:** 2026-12-02  
**Version:** 1.0  
**Translations:** Spanish + English
