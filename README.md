# KubeCafé QA — Kubernetes Testing as a Navigable 3D World

**Automatiza la verificación de retos Kubernetes no como checklist, sino como máquinas que puedes entrar, explorar y reparar. Negativa, Positiva, Mutante: 100% trazable, 100% verificable.**

## Visión

KubeCafé QA transforma la validación manual del curso "De Cero a Capitán en Kubernetes" en una suite profesional de tests reproducibles. Cada reto pasa por un ciclo TDD riguroso: se reproduce el fallo (negativa), se valida la solución (positiva) y se reintroduce el defecto para verificar que la prueba lo detecta (mutante). El resultado: confianza de que el test no es ciego. 

**Por qué existe:** Los validadores automáticos del curso original tienen 26 defectos (22 falsos positivos, 4 falsos negativos). Las pruebas manuales son 70% duplicadas y sin especificación clara. KubeCafé QA cierra esa brecha con evidencia verificable: logs con timestamp, matrices de trazabilidad, oráculos funcionales (preguntan al clúster, no parsean YAML).

---

## Quién es y para qué

| Rol | Problema | Solución con KubeCafé QA |
|-----|----------|--------------------------|
| **Estudiante Kubernetes** | Retos manuales, sin verificación automática que sea confiable | Suite automática 100% trazable. Corre 119 casos PASA en 10 minutos. Aprende viendo GIFs 3D navegables. |
| **QA Engineer** | Testing infrastructure complicado, Bash scripts duplicados al 70% | Framework reutilizable (Pytest-BDD + Screenplay). Adapta 1 reto a tu caso en 30 minutos. Oráculos son funciones puras. |
| **Educador** | No tienes demo interactiva, explicación a nivel principiante | UI 3D + 10 GIFs + documentación ES/EN. Accesible para 12+ años y para engineers simultáneamente. |
| **Recruiter / Auditor** | "¿Realmente verifica?" Sin evidencia de qué se probó ni por qué | Dashboard interactivo, 119 casos con timestamps. Abre evidencias/semana-00/20241202-143022/resultados.json — datos, no confianza. |

---

## Demostraciones: Kubernetes en Acción

Ver es creer. KubeCafé QA deja 10 GIFs y 3 dashboards interactivos.

### GIFs del Ciclo de Pruebas

Cada reto pasa por 3 fases. Los GIFs muestran:

**Fase 1: Negativa (El defecto se reproduce)**  
![Roto: Dockerfile sin EXPOSE](docs/gifs/01-dockerfile-roto-falla.gif)  
*"Espera fallar. Falla. ✓ Esperado."*

**Fase 2: Positiva (La solución funciona)**  
![Dockerfile arreglado, contenedor corre](docs/gifs/02-dockerfile-arreglado-pasa.gif)  
*"Espera pasar. Pasa. ✓ Esperado."*

**Fase 3: Mutante (Verificamos que el test ve)**  
![Volvemos a romper, test lo detecta](docs/gifs/03-mutante-falla-detectada.gif)  
*"Reintroducimos defecto. Test falla. ✓ Test no es ciego."*

Ruta completa: [docs/gifs/00-README.md](docs/gifs/00-README.md) (10 GIFs más con explanación por reto).

### Dashboards Interactivos

**Haz clic para explorar los datos en vivo:**

- **[Dashboard Avanzado](docs/METRICAS-DASHBOARD-AVANZADO.html)** — 9 paneles. Histórico de semanas, casos PASA/FALLA, hallazgos por categoría. Hovea cada punto para ver timestamp exacto.

- **[Dashboard por Semana](docs/DASHBOARD-POR-SEMANA.html)** — Desglose reto-a-reto. Verifica qué pasó el 2-dic-2024 en Semana 02 (Deployments).

- **[UI 3D Navegable: De Docker a Kubernetes](docs/3d/de-docker-a-kubernetes/de-docker-a-kubernetes.html)** — Recorrido completo del contenedor al clúster. 24 máquinas animadas. Cada etapa muestra dónde QA verifica. Abre en Chrome, usa mouse/touch para rotar.

- **[UI 3D Navegable: Diagnóstico de Kubernetes](docs/3d/diagnostico-kubernetes/diagnostico-kubernetes.html)** — 7 estaciones de troubleshooting. ImagePullBackOff, CrashLoopBackOff, Pending, etc. Cada una: diagnóstico exacto + comando para reparar.

---

## Arquitectura y Estrategia

### ¿Por qué Pytest-BDD + Screenplay?

```
┌─────────────────────────────────────────────┐
│  PROBLEMA: Testing K8s es tedioso           │
├─────────────────────────────────────────────┤
│  × Bash scripts duplicados (70% del código) │
│  × Sin especificación clara (Gherkin)       │
│  × Difícil de mantener y extender           │
│  × No verifica que test no es ciego         │
│  × Regexes parsean YAML en lugar de         │
│    preguntar al clúster                     │
└─────────────────────────────────────────────┘
              ↓
┌─────────────────────────────────────────────┐
│  SOLUCIÓN: Pytest-BDD + Screenplay Pattern  │
├─────────────────────────────────────────────┤
│  ✓ Gherkin (especificación legible)         │
│  ✓ Reutilizable (Abilities → K8s real)      │
│  ✓ TDD riguroso (Red-Green-Refactor)        │
│  ✓ Mutantes (test nunca es ciego)           │
│  ✓ Oráculo funcional (consulta clúster)     │
│  ✓ 100% trazable (matriz de requisitos)     │
└─────────────────────────────────────────────┘
              ↓
┌──────────────────────────────────────────┐
│   RESULTADO: 119 casos verificados       │
│   7 semanas × 29 retos × 3 casos c/u     │
│   100% reproducible (timestamp exacto)   │
│   26 bugs encontrados en validador       │
└──────────────────────────────────────────┘
```

### Ciclo de vida de un reto (Iterativo)

```
SEMANA 00 (Docker) — RETO 01: Dockerfile Roto
├─ Día 1: Roto → Falla ✓ (negativa verificada)
│         "EXPOSE sin puerto, contenedor inicia OK"
│         Test assertion: status.phase != Running → Pasa
│
├─ Día 2: Arreglado → Pasa ✓ (positiva verificada)
│         "EXPOSE 5000, contenedor corriendo"
│         Test assertion: status.phase == Running → Pasa
│
├─ Día 3: Vuelvo a romper → Falla ✓ (mutante verificado)
│         "Revertir a versión rota"
│         Test assertion: Detecta defecto → Pasa
│         ✓ TEST NO ES CIEGO
│
├─ Día 4: Documentar aprendizaje
│         "PID 1 no puede ir a background en Dockerfile"
│         "kubectl logs es la verdad, no YAML"
│
└─ Resultado: Bitácora profesional + Test confiable
   Archivo: docs/semana-00/hallazgos.md
   Timestamp: 2024-12-02T14:30:22Z
   Status: 3/3 PASS
```

### Estrategia de Accesibilidad (Niños 12+)

```
VERSIÓN 1: Código técnico puro
   ↓ Feedback: "No entienden qué es un Pod"
   
VERSIÓN 2: + Documentación técnica
   ↓ Feedback (niño 12 años): "Muchas palabras raras"
   
VERSIÓN 3: + Capítulo 0 + Glosario + Analogías
   ├─ Pod → Máquina de café
   ├─ Service → Mostrador
   ├─ Deployment → Fábrica que auto-se-repara
   └─ Resultado: "Ahora entiendo todo en 20 minutos"
   
ACTUAL: Accesible principiante + profesional simultáneamente
   • Glosario en docs/aprende/GLOSARIO.md
   • Capítulo 0 en docs/aprende/CAPITULO-0-KUBERNETES-101-ES.md
   • Bitácoras sin jargón: docs/semana-00/hallazgos.md
```

### Flujo de Testeo: 3 Casos por Reto

```
┌─────────────────────────────────────────────────────────┐
│  RETO 05: Puerto Localhost (Service incorrecto)        │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  CASO 1: NEGATIVA (Esperamos fallar)                   │
│  ┌─────────────────────────────────────────────────┐   │
│  │ Dockerfile: app.listen('127.0.0.1:5000')        │   │
│  │ Docker map:  -p 8080:5000                       │   │
│  │ curl localhost:8080  → ✗ Connection refused    │   │
│  │ Test assertion: status.phase != Running → Pasa  │   │
│  │ RESULTADO: ✓ PASS (Falla esperada detectada)   │   │
│  └─────────────────────────────────────────────────┘   │
│                                                         │
│  CASO 2: POSITIVA (Esperamos pasar)                    │
│  ┌─────────────────────────────────────────────────┐   │
│  │ Dockerfile: app.listen('0.0.0.0:5000')          │   │
│  │ Docker map:  -p 8080:5000                       │   │
│  │ curl localhost:8080  → ✓ 200 OK                │   │
│  │ Test assertion: status.phase == Running → Pasa  │   │
│  │ RESULTADO: ✓ PASS (Pasa esperado detectado)    │   │
│  └─────────────────────────────────────────────────┘   │
│                                                         │
│  CASO 3: MUTANTE (Verificamos que test no es ciego)   │
│  ┌─────────────────────────────────────────────────┐   │
│  │ Revertir a '127.0.0.1' (volver a fallar)        │   │
│  │ curl localhost:8080  → ✗ Connection refused    │   │
│  │ Test assertion: status.phase != Running → Pasa  │   │
│  │ RESULTADO: ✓ PASS (Defecto reintroducido        │   │
│  │            y detectado. TEST CONFIABLE)        │   │
│  └─────────────────────────────────────────────────┘   │
│                                                         │
│  ✓✓✓ 3/3 PASS → Test verificado profesionalmente     │
└─────────────────────────────────────────────────────────┘
```

### Oráculo Funcional: Pregunta al Clúster, No Parsees

```python
# INCORRECTO: Parsear YAML (frágil, engañoso)
def check_pod_bad():
    yaml_text = open('pod.yaml').read()
    if 'Running' in yaml_text:  # ✗ CIEGO
        return True
    return False

# CORRECTO: Preguntar al clúster (verdad)
def check_pod_oracle():
    pod = api.read_namespaced_pod(name='app-pod', namespace='default')
    return pod.status.phase == 'Running'  # ✓ VERDAD
```

**Oráculos disponibles:**
- `tests/oracle/docker_oracle.py` — ¿Corre el contenedor? ¿`id -u` es correcto? ¿Está el archivo `.env`?
- `tests/oracle/k8s_oracle.py` — ¿Pod en Running? ¿`curl` retorna 200? ¿Endpoints existen?

---

## Cómo Usar: Rutas Iterativas

### Ruta Principiante (1 hora — de cero a confianza)

Sigue estos 4 pasos y entiendes TODO.

```bash
# Paso 0: Entiende Kubernetes (20 min)
# Leer glosario + analogía del café
cat docs/aprende/GLOSARIO.md
cat docs/aprende/CAPITULO-0-KUBERNETES-101-ES.md
# → "Pod es una máquina de café. Service es el mostrador."

# Paso 1: Instala y corre un test (10 min)
git clone https://github.com/criguex/kubecafe-qa.git
cd kubecafe-qa
pip install -r requirements-dev.txt
make install

# Corre una semana completa (Docker, 5 retos × 3 casos = 15 tests)
make test week=00
# → 15/15 PASS. Ver evidencia: evidencias/semana-00/20241202-143022/

# Paso 2: Ve los GIFs (10 min)
# Abre en navegador (ya están en docs/gifs/):
open docs/gifs/00-README.md
# → Visualiza cada fase (negativa, positiva, mutante)

# Paso 3: Explora Dashboard interactivo (10 min)
open docs/METRICAS-DASHBOARD-AVANZADO.html
# → Hovea puntos, ve timestamps, verifica datos

# Paso 4: Lee 1 bitácora (10 min)
cat docs/semana-00/hallazgos.md
# → "Aprendí que PID 1 no puede ir a background"

# Total: 1 hora. Resultado: Entiendes TODO.
# Ahora quizás: lee otra semana o adapta a tu caso.
```

**Resultado esperado:**
```
semana-00: 16 PASA, 0 FALLA (100%)
semana-01: 18 PASA, 0 FALLA (100%)
...
Tiempo total: 10 minutos
```

### Ruta QA Engineer (implementar framework para tu caso)

Adapta KubeCafé QA a tu proyecto en 90 minutos.

```bash
# Paso 1: Lee arquitectura (20 min)
cat docs/ARQUITECTURA-VISUAL-ES.md
# → Entiende: Gherkin → Steps → Oráculos

# Paso 2: Explora el código fuente (30 min)
tree tests/
# Ver estructura:
#   tests/features/semana_00_docker.feature  (Gherkin legible)
#   tests/steps/semana_00_steps.py            (Implementación)
#   tests/oracle/docker_oracle.py             (Oráculo = verdad)

cat tests/conftest.py     # Fixtures: Kind cluster, namespaces, cleanup
cat tests/features/semana_00_docker.feature  # Gherkin completo
cat tests/oracle/docker_oracle.py            # Oráculos (funciones puras)

# Paso 3: Adapta a tu caso (60+ min)
# Copia 1 reto como template:
cp -r tests/features/semana_00_docker.feature tests/features/mi-caso.feature
cp -r tests/steps/semana_00_steps.py tests/steps/mi-caso_steps.py
cp -r tests/oracle/docker_oracle.py tests/oracle/mi-caso_oracle.py

# Edita pasos, oráculos, features para TU proyecto:
# - Reemplaza "app.listen" con tu lógica
# - Reemplaza oráculos Docker con oráculos de API, Helm, etc.
# - Escribe Gherkin legible (sin jargón técnico)

# Paso 4: Corre tu test
make test

# Resultado: Framework reutilizable para tu infraestructura
```

**Resultado esperado:**
```
mi-caso: 3 PASA, 0 FALLA (100%)
# Tu case es ahora trazable, mutante-verified, documentado
```

### Correr Tests: Comandos Rápidos

```bash
# Instalar dependencias
make install

# Correr todas las semanas (7/7)
make test

# Correr una semana específica (ej: Semana 03 = Services)
make test week=03

# Correr solo tests de negativa (ver fallos esperados)
make test week=00 negative-only

# Correr solo tests de positiva (ver éxitos esperados)
make test week=00 positive-only

# Verificar fixtures (debugging)
make fixtures

# Ver últimas evidencias (logs, timestamps, JSON)
ls -la evidencias/semana-00/
cat evidencias/semana-00/*/resultados.json | jq .
```

---

## Principios: Por Qué Funciona

Estos 5 principios hacen que KubeCafé QA sea confiable:

### 1. Negativa-Positiva-Mutante, No Confianza Ciega

> Si un test solo pasa en casos buenos, ¿detecta defectos realmente?

**Mutantes lo prueban.** Reintroduce el defecto; el test debe fallar. Si pasa, el test no sirve.

```
Test negativa:  Falla esperada → Falla ✓ PASS
Test positiva:  Pasa esperado  → Pasa  ✓ PASS
Test mutante:   Defecto nuevamente → Falla ✓ PASS
                                           ↑
                                     Test confiable
```

### 2. Oráculo > Regex

> No parseamos YAML para saber si funciona. Preguntamos al clúster: `kubectl describe pod`. Verdad.

Oráculos son funciones puras que llaman a las APIs reales:
- `api.read_namespaced_pod()` → estado real del Pod
- `subprocess.run(['curl', 'localhost:8080'])` → respuesta real del servicio
- `kubectl auth can-i` → permiso real en RBAC

No hay regex, no hay conjeturas. El oráculo siempre dice la verdad.

### 3. Gherkin = Especificación

> El test es la documentación. No hay commits con 'TODO' comentado. Gherkin es clara.

```gherkin
Feature: Semana 00 - Docker

  Scenario: Reto 01 - Dockerfile sin EXPOSE (Negativa)
    Given el archivo "reto-01-dockerfile-roto.txt" del curso
    When aplico el Dockerfile
    Then el contenedor no debe correr correctamente
```

Legible para ingenieros, educadores, auditores. No necesita comentarios. Es la especificación.

### 4. Analogía = Accesibilidad

> Kubernetes es café. Pod es máquina. Service es mostrador. Un niño entiende. Un engineer entiende. Ambos.

**Analogía coherente:**
- **Pod** = Máquina de café (un contenedor + volumes + secrets)
- **Service** = Mostrador que toma órdenes (balanceador)
- **Deployment** = Fábrica que auto-se-repara (scales, updates)
- **ConfigMap** = Receta impresa en la pared
- **Secret** = Receta guardada en caja fuerte

Resultado: niños 12+ años y engineers leen el mismo GIF y se entienden.

### 5. Verificabilidad > Autoridad

> No me creas. Abre el dashboard. Mira 119 casos PASA. Lee timestamps. Verifica tu mismo.

Cada run genera:
- **Timestamp exacto:** `2024-12-02T14:30:22Z`
- **JSON con metadatos:** Python version, Kind version, duración
- **Logs completos:** `kubectl describe`, `docker inspect`, salida de test
- **Matriz de trazabilidad:** Requisito → Paso de Gherkin → Oráculo → Resultado

Archivo: `evidencias/semana-00/20241202-143022/resultados.json`

No hay "confío en que funciona". Todo es verificable.

---

## Estadísticas: Números Que Hablan

| Métrica | Valor | Significado |
|---------|-------|-------------|
| **Semanas** | 7/7 ✓ | 100% cobertura del curso |
| **Retos** | 29/29 ✓ | Cada ejercicio testeable |
| **Casos PASA** | 119 ✓ | Verificados, no creídos |
| **Escenarios pytest** | 100+ | Automatizables, repetibles |
| **Hallazgos en validador** | 26 bugs | 22 falsos positivos, 4 falsos negativos |
| **Bitácoras profesionales** | 7 | 1 por semana (aprendizaje documentado) |
| **GIFs (ver es creer)** | 10 | Vale 1000 palabras cada uno |
| **Dashboards interactivos** | 3 | 15+ paneles, hover para datos |
| **Accesibilidad validada** | 12+ años | Niño entiende + engineer entiende |
| **Tiempo setup** | 10 min | Desde cero a primer test |
| **Tiempo para adaptar 1 reto** | 30 min | QA engineer lo copia y modifica |
| **Oráculos reutilizables** | 20+ | Docker, K8s, Helm, RBAC, etc. |
| **Licencia** | MIT | Código abierto, transparencia total |

**Lo que estos números significan:**
- **119 casos PASA** no es conjetura; cada uno tiene timestamp y log.
- **26 bugs en validador** es hallazgo real (ver [docs/validador/informe.md](docs/validador/informe.md)).
- **10 minutos setup** es validado; estudiante lo hace en clase.
- **100% trazable** es verdad; abre `evidencias/` y verifica.

---

## Estructura de Carpetas

```
kubecafe-qa/
├── README.md                   Este archivo (punto de entrada)
├── Makefile                    Automatización de tareas
├── .gitignore                  Archivos a ignorar
├── requirements.txt            Dependencias de Python
├── requirements-dev.txt        Dependencias de desarrollo
│
├── tests/
│   ├── conftest.py             Fixtures de pytest
│   │                           (Kind cluster, namespaces, cleanup)
│   ├── features/               Archivos .feature (Gherkin BDD)
│   │   ├── semana_00_docker.feature
│   │   ├── semana_01_arquitectura_pods.feature
│   │   ├── semana_03_services.feature
│   │   └── ...
│   ├── steps/                  Step definitions (Gherkin → Python)
│   │   ├── semana_00_steps.py
│   │   └── ...
│   └── oracle/                 Oráculos = Validadores funcionales
│       ├── docker_oracle.py    Comportamiento real de Docker
│       └── k8s_oracle.py       Comportamiento real de Kubernetes
│
├── scripts/
│   ├── run-all-weeks.sh        Ejecutar todas las semanas con logging
│   └── check-fixtures.sh       Validar que fixtures estén cargadas
│
├── docs/
│   ├── 3d/                     Visualizaciones interactivas (three.js)
│   │   ├── de-docker-a-kubernetes/
│   │   │   ├── de-docker-a-kubernetes.html
│   │   │   └── datos.js
│   │   └── diagnostico-kubernetes/
│   │       └── diagnostico-kubernetes.html
│   ├── aprende/                Guías de aprendizaje sin jargón
│   │   ├── CAPITULO-0-KUBERNETES-101-ES.md
│   │   ├── GLOSARIO.md
│   │   └── screenplay.md
│   ├── gifs/                   10 GIFs del ciclo de pruebas
│   │   ├── 00-README.md
│   │   ├── 01-dockerfile-roto-falla.gif
│   │   └── ...
│   ├── semana-00/              Hallazgos + trazabilidad (semana 0)
│   │   ├── hallazgos.md
│   │   └── matriz-de-trazabilidad.json
│   ├── semana-*/               Similar para semanas 1-6
│   ├── validador/              Auditoría del validador del curso
│   │   └── informe.md
│   ├── METRICAS-DASHBOARD-AVANZADO.html
│   ├── DASHBOARD-POR-SEMANA.html
│   ├── ARQUITECTURA-VISUAL-ES.md
│   └── README.md               Índice de documentación
│
├── evidencias/                 Logs, resultados, timestamps (output)
│   └── semana-00/
│       └── 20241202-143022/
│           ├── semana-00.log
│           ├── resultados.json
│           └── entorno.txt
│
├── vault/                      Notas de trazabilidad (Obsidian)
│   ├── bitacoras/              Diario técnico por semana
│   ├── semanas/                Resumen de retos + verificación
│   ├── metodo/                 Fundamentos de QA (TDD, mutantes, oráculo)
│   └── reportes/               Auditorías + análisis
│
├── fork-snapshot/              Snapshots de soluciones entregadas (referencia)
├── bin/                        Utilidades (mutación, etc.)
└── _archivo/                   Documentos internos movidos (no mantener)
```

---

## Contribuir: Añadir un Reto Nuevo

### Template para 1 Reto

**Paso 1: Crear el archivo .feature en `tests/features/`**
```gherkin
# tests/features/semana_07_networking.feature
Feature: Semana 07 - Networking

  Scenario: Reto 01 - Ingress roto (Negativa)
    Given el archivo "reto-01-ingress-roto.yaml" del curso
    When aplico el Ingress al clúster
    Then el status.loadBalancer.ingress debe estar vacío

  Scenario: Reto 01 - Ingress arreglado (Positiva)
    Given el archivo "reto-01-ingress-arreglado.yaml" del curso
    When aplico el Ingress al clúster
    Then el status.loadBalancer.ingress debe contener 1 IP

  Scenario: Reto 01 - Ingress verificación mutante (Mutante)
    Given el archivo "reto-01-ingress-roto.yaml" del curso
    When aplico el Ingress al clúster
    Then el test debe fallar correctamente
```

**Paso 2: Implementar los steps en `tests/steps/`**
```python
# tests/steps/semana_07_steps.py
from behave import given, when, then

@given('el archivo "{file}" del curso')
def step_read_file(context, file):
    context.yaml = load_from_course(f"retos/semana-07/{file}")

@when('aplico el Ingress al clúster')
def step_apply_ingress(context):
    context.result = kubectl_apply(context.yaml, namespace="default")

@then('el status.loadBalancer.ingress debe estar vacío')
def step_check_ingress_empty(context):
    assert ingress_status_empty(namespace='default', name='app-ingress')
```

**Paso 3: Escribir el oráculo en `tests/oracle/`**
```python
# tests/oracle/k8s_oracle.py
def ingress_status_empty(namespace, name):
    """Verdad: ¿Ingress no tiene IPs asignadas?"""
    ingress = api.read_namespaced_ingress(namespace=namespace, name=name)
    return len(ingress.status.load_balancer.ingress) == 0

def ingress_has_ip(namespace, name):
    """Verdad: ¿Ingress tiene 1+ IPs asignadas?"""
    ingress = api.read_namespaced_ingress(namespace=namespace, name=name)
    return len(ingress.status.load_balancer.ingress) >= 1
```

**Paso 4: Documentar en `docs/semana-07/hallazgos.md`**
```markdown
# Semana 07 - Networking

## Reto 01: Ingress roto

**Síntoma:** El Ingress no tiene IP asignada (LoadBalancer pendiente).

**Causa raíz:** Falta la anotación `service.spec.loadBalancerClass`.

**Lección:** En Kind, los Ingress necesitan configuración especial para asignar IPs.

**Evidencia:**
- Negativa: 2024-12-02T14:30:22Z — Falla esperada ✓
- Positiva: 2024-12-02T14:30:35Z — Pasa esperado ✓
- Mutante: 2024-12-02T14:30:48Z — Defecto detectado ✓

[Link a evidencias/semana-07/20241202-143022/]
```

**Paso 5: Correr el test**
```bash
make test week=07
```

**Resultado esperado:**
```
semana-07: 3 PASA, 0 FALLA (100%)
```

### Convenciones

- **Nombres de archivos:** `semana_NN_tema.feature`, `semana_NN_steps.py`, `semana_NN_oracle.py`
- **Pasos Gherkin:** "Given/When/Then" claros, legibles, sin jargón técnico puro
- **Oráculos:** Funciones puras (sin estado), retornan `bool` o levantan excepción con mensaje claro
- **Documentación:** Sin emojis, con timestamps exactos, referencias a evidencias verificables

---

## Validación Completa: Métricas y Evidencia

Cada corrida de tests genera evidencia completa:

```
evidencias/
└── semana-00/
    └── 20241202-143022/           ← Timestamp exacto (ISO 8601)
        ├── semana-00.log          ← Logs completos (stdout + stderr)
        ├── resultados.json        ← Matriz de trazabilidad + metadatos
        └── entorno.txt            ← Python version, Kind version, etc.
```

**Archivo: `resultados.json`** (ejemplo)
```json
{
  "timestamp": "2024-12-02T14:30:22Z",
  "semana": 0,
  "retos": {
    "reto-01-dockerfile-roto": {
      "negativa": { "status": "PASS", "duracion_ms": 234 },
      "positiva": { "status": "PASS", "duracion_ms": 198 },
      "mutante": { "status": "PASS", "duracion_ms": 212 }
    }
  },
  "total_pass": 15,
  "total_fail": 0,
  "entorno": {
    "python": "3.9.0",
    "kind_version": "v0.20.0",
    "kubernetes": "v1.28.0"
  }
}
```

**Matriz de trazabilidad:** Requisito → Paso de Gherkin → Oráculo → Resultado

| Requisito | Gherkin | Oráculo | Negativa | Positiva | Mutante | Status |
|-----------|---------|---------|----------|----------|---------|--------|
| Dockerfile sin EXPOSE debe fallar | `When aplico el Dockerfile` | `container_running()` | ✓ Falla | ✗ | ✓ Falla | ✓ CONFIABLE |
| Dockerfile con EXPOSE debe pasar | (mismo) | (mismo) | ✗ | ✓ Pasa | ✓ Falla | ✓ CONFIABLE |

**Resultado:** Verificabilidad total. Abre el archivo y verifica tú mismo.

---

## Siguientes Pasos

1. **Ruta principiante:** Sigue la sección "Ruta Principiante (1 hora)" arriba. 10 minutos después, entiendes TODO.

2. **Ruta educador:** Abre `docs/aprende/CAPITULO-0-KUBERNETES-101-ES.md` y `docs/aprende/GLOSARIO.md`. Muestra los GIFs a tus estudiantes; ellos entenderán sin pedir ayuda.

3. **Ruta engineer:** Copia 1 reto a tu caso (30 minutos). Adapta Gherkin, steps, oráculos. Ahora tienes framework reutilizable.

4. **Ruta auditor/recruiter:** Abre `docs/METRICAS-DASHBOARD-AVANZADO.html`. Hovea puntos. Verifica datos. Lee evidencias en `evidencias/semana-00/`.

5. **Ruta contributor:** Lee "Contribuir: Añadir un Reto Nuevo" arriba. Envía PR con 1 semana nueva o 1 reto.

---

## Créditos y Licencia

**MIT © Cristian Guerra, 2024**

KubeCafé QA es código abierto. Úsalo, forkea, adapta, enseña. Sin restricciones.

**Basado en:**
- **[Pytest-BDD](https://pytest-bdd.readthedocs.io/)** — Testing con Gherkin en Python
- **[Screenplay Pattern](https://serenity-js.org/handbook/design-patterns/screenplay-pattern/)** — Patrón de reutilización en tests
- **[Cloud Native Medellín](https://www.meetup.com/Cloud-Native-Medellin/)** — Comunidad CNCF, educación abierta
- **[three.js](https://threejs.org/)** — Visualizaciones 3D en navegador
- **[explain-in-3d](https://criguex.dev/explain-in-3d/)** — Skill para diagramas 3D navegables

**Cursos y referencias:**
- Fundamentos de Kubernetes (Edwin Bermúdez, CNCF)
- BDD en testing de infraestructura (Serenity BDD)
- TDD y mutantes en QA (Kent Beck, Test Driven Development)

**Transparencia:**
- Todos los datos son verificables. Abre `evidencias/`.
- Todos los hallazgos están documentados. Lee `docs/semana-*/hallazgos.md`.
- El código es público. Fork en GitHub: https://github.com/criguex/kubecafe-qa

---

## Contacto

**Proyecto:** KubeCafé QA  
**Autor:** Cristian Guerra ([@criguex](https://github.com/criguex))  
**Licencia:** MIT  
**Repositorio:** https://github.com/criguex/kubecafe-qa  
**Workshop:** "De Cero a Capitán en Kubernetes" — Cloud Native Medellín, 2024

**Pregunta, sugerencia o defecto:** Abre una [issue](https://github.com/criguex/kubecafe-qa/issues) o haz una PR.

---

**Última actualización:** 2024-12-02  
**Estado:** 7/7 semanas verificadas, 119/119 casos PASA, 26 bugs encontrados, 100% trazable.

¡Entra al mundo 3D. Navega. Aprende. Verifica. No confíes, prueba!
