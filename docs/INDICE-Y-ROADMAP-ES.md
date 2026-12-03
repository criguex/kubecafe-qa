# Índice y Roadmap: KubeCafé QA

**Última actualización:** 2 de diciembre de 2024  
**Versión:** 1.0 (Español)

---

## PARTE 1: ¿POR DÓNDE EMPIEZO?

Elige tu ruta según tu punto de partida. Todos los tiempos incluyen lectura + reflexión.

### 🌱 Ruta A: Principiante Total
**Para:** Nunca escuché de Kubernetes, es mi primer contacto con QA automation  
**Tiempo total:** ~1 hora

1. **[CAPITULO-0-KUBERNETES-101-ES.md](./CAPITULO-0-KUBERNETES-101-ES.md)** — ¿Qué es Kubernetes? (20 min)
   - Analogía con cafeterías reales
   - 10 conceptos clave explicados para niños

2. **Cuando haya una palabra rara:** [GLOSARIO-INTERACTIVO.html](./glosario/index.html) *(consulta rápida)*  
   - Busca cualquier término confuso
   - Incluye sinónimos y ejemplos

3. **[EXPLICACIONES-CLAVE-MEJORADAS-ES.md](./EXPLICACIONES-CLAVE-MEJORADAS-ES.md)** — Los 10 términos más difíciles (10 min)
   - Pod, Deployment, Service, Ingress, ConfigMap...
   - Analogías café + ejemplos reales

4. **Ahora sí:** [README-ES.md](../README-ES.md) — Intro al proyecto (10 min)
   - Qué es kubecafe-qa
   - Por qué existe
   - Estructura general

5. **Mira los GIFs:** [docs/gifs/](./gifs/) — Flujo visual (5 min)
   - 5 videos cortos del workflow
   - Sin diálogos, solo animaciones

**✓ Ahora estás listo para Ruta B**

---

### 🎯 Ruta B: Intermedio
**Para:** Viste Kubernetes, quiero entender QA automation para este proyecto  
**Tiempo total:** ~1 hora

1. **[README-ES.md](../README-ES.md)** — Contexto rápido (5 min)
   - Saltea CAPITULO-0

2. **[ANALOGIA-COMPLETA-ES.md](./ANALOGIA-COMPLETA-ES.md)** — Mapeo café ↔ K8s (22 conceptos) (15 min)
   - Tabla de equivalencias
   - Casos de uso específicos

3. **GIFs:** [docs/gifs/](./gifs/) — Visualización del flujo (10 min)
   - Paleta de colores consistente
   - Verifica tu comprensión visual

4. **[ESCENARIOS-CON-EJEMPLOS-ES.md](./ESCENARIOS-CON-EJEMPLOS-ES.md)** — 7 semanas con código real (30 min)
   - Semana 00: Instalación
   - Semana 01-06: Retos de testing
   - Código Gherkin real

**✓ Ahora estás listo para Ruta C o implementar**

---

### 🚀 Ruta C: Avanzado
**Para:** Entiendo Kubernetes, quiero implementar la suite de testing o contribuir  
**Tiempo total:** ~1.5 horas

1. **[README.md](../README.md)** — English version (5 min)
   - Skip CAPITULO-0

2. **[ARQUITECTURA-VISUAL-ES.md](./ARQUITECTURA-VISUAL-ES.md)** — Pytest-BDD + Screenplay (20 min)
   - Patrón de diseño
   - Structure: steps, oracle, features

3. **Corre el proyecto:**
   ```bash
   cd ~/Projects/kubecafe-qa
   make install      # ~5 min
   make test         # ~5 min
   ```

4. **[tests/README.md](../tests/README.md)** — Cómo están escritas las pruebas (10 min)
   - Estructura de features/
   - Paso a paso de un test

5. **Lee source code:** [tests/features/](../tests/features/) y [tests/oracle/](../tests/oracle/) (30 min)
   - Comienza con `test_basic.feature`
   - Sigue con `conftest.py`

6. **Validación CI/CD:** [VALIDACION.md](./VALIDACION.md) — Auditoría completa (20 min)
   - Cómo ejecutar mutantes
   - Métricas de cobertura

**✓ Ahora puedes contribuir o adaptar para tu caso**

---

## PARTE 2: ÍNDICE COMPLETO (CLICKEABLE)

```
📚 DOCUMENTACIÓN KUBECAFE QA — TODAS LAS RUTAS CONVERGEN AQUÍ
```

### 🚀 EMPEZAR AQUÍ (Obligatorio para todos)

| Documento | Duración | Para quién |
|-----------|----------|-----------|
| [CAPITULO-0-KUBERNETES-101-ES.md](./CAPITULO-0-KUBERNETES-101-ES.md) | 20 min | Principiantes totales |
| [README-ES.md](../README-ES.md) | 10 min | Todos |
| [GLOSARIO-INTERACTIVO.html](./glosario/index.html) | 5 min c/palabra | Cuando hay dudas |

---

### 📖 ENTENDER LA ANALOGÍA (Conceptual)

| Documento | Duración | Qué aprenderás |
|-----------|----------|---|
| [ANALOGIA-COMPLETA-ES.md](./ANALOGIA-COMPLETA-ES.md) | 15 min | 22 conceptos K8s mapeados a café |
| [EXPLICACIONES-CLAVE-MEJORADAS-ES.md](./EXPLICACIONES-CLAVE-MEJORADAS-ES.md) | 10 min | Pod, Deployment, Service, Ingress... |
| [COMO-LEER-ESTE-PROYECTO.md](./COMO-LEER-ESTE-PROYECTO.md) | 10 min | Estructura del repositorio |

---

### 🧪 ENTENDER LOS RETOS (Práctico - 7 semanas)

| Material | Duración | Contenido |
|----------|----------|----------|
| [ESCENARIOS-CON-EJEMPLOS-ES.md](./ESCENARIOS-CON-EJEMPLOS-ES.md) | 45 min | 7 semanas con Gherkin real |
| [docs/bitacoras/](./bitacoras/) | 15 min c/semana | Reflexión semanal (00-05) |
| [TRAZABILIDAD-VISUAL.md](./TRAZABILIDAD-VISUAL.md) | 10 min | Reto → Lección → Código |
| [COMO-LEER-LAS-BITACORAS-ES.md](./COMO-LEER-LAS-BITACORAS-ES.md) | 5 min | Guía para interpretar hallazgos |

---

### 🏗️ ENTENDER LA ARQUITECTURA (Técnico)

| Documento | Duración | Qué cubre |
|-----------|----------|----------|
| [ARQUITECTURA-VISUAL-ES.md](./ARQUITECTURA-VISUAL-ES.md) | 20 min | Pytest-BDD + Screenplay pattern |
| [tests/README.md](../tests/README.md) | 10 min | Estructura de tests/ |
| [TRAZABILIDAD-RETO-A-RETO-ES.md](./TRAZABILIDAD-RETO-A-RETO-ES.md) | 15 min | Tabla megadetallada (Reto 00-28) |
| [MATRIZ-EVIDENCIA.md](./MATRIZ-EVIDENCIA.md) | 10 min | Validador oficial vs Pytest |

---

### 📊 VERIFICAR CALIDAD (Métricas)

| Recurso | Tipo | Uso |
|---------|------|-----|
| [METRICAS-DASHBOARD.html](./METRICAS-DASHBOARD.html) | Interactivo | Abre en navegador, explora trends |
| [METRICAS-Y-EVIDENCIA-ES.md](./METRICAS-Y-EVIDENCIA-ES.md) | Markdown | Interpretación de números |
| [VALIDACION.md](./VALIDACION.md) | Guía | Cómo correr auditoría completa |
| [plan-ponerse-al-dia.md](./plan-ponerse-al-dia.md) | Checklist | Si falta contexto |

---

### 💻 CORRER EL CÓDIGO

| Ubicación | Qué es | Cómo usarlo |
|-----------|--------|-----------|
| [Makefile](../Makefile) | Automatización | `make test`, `make install`, etc. |
| [tests/features/](../tests/features/) | Escenarios Gherkin | +100 casos de test, 7 semanas |
| [tests/oracle/](../tests/oracle/) | Validadores funcionales | Oráculos de verdad |
| [tests/conftest.py](../tests/conftest.py) | Setup de pytest | Fixtures, parametrización |
| [docs/3d/](./3d/) | UI 3D navegable | Abre `index.html` en navegador |

---

### 📺 VER EN ACCIÓN

| Carpeta | Contenido | Duración |
|---------|-----------|----------|
| [docs/gifs/](./gifs/) | 5 videos sin diálogos | 1 min c/u |
| [docs/3d/](./3d/) | Interfaz 3D interactiva | 5-10 min exploración |
| [docs/aprende/](./aprende/) | Material visual extra | Variable |

---

## PARTE 3: CÓMO USES ESTE PROYECTO SEGÚN TU ROL

### 👨‍🎓 Eres ESTUDIANTE del curso "De Cero a Capitán"

**Semana 1:**
1. Lee CAPITULO-0-KUBERNETES-101
2. Lee README-ES
3. Mira GIFs (5 min)

**Cada semana (semanas 1-7):**
1. Abre tu semana en [ESCENARIOS-CON-EJEMPLOS-ES.md](./ESCENARIOS-CON-EJEMPLOS-ES.md)
2. Lee el reto (5 min)
3. Corre el código: `make test`
4. Consulta GLOSARIO si hay dudas
5. Escribe tu reflexión en [bitacoras/bitacora-semana-X.md](./bitacoras/)
   - Plantilla: qué entendí, qué me costó, qué aprendí

**Al final:**
- Verifica tu portafolio en [TRAZABILIDAD-RETO-A-RETO-ES.md](./TRAZABILIDAD-RETO-A-RETO-ES.md)
- Muestra [METRICAS-DASHBOARD.html](./METRICAS-DASHBOARD.html) en entrevistas

---

### 👨‍🏫 Eres PROFESOR / INSTRUCTOR

**Clase inicial:**
1. Proyecta [CAPITULO-0-KUBERNETES-101-ES.md](./CAPITULO-0-KUBERNETES-101-ES.md) (20 min)
2. Luego muestra [docs/3d/](./3d/) en pantalla (5 min)
   - Abre en navegador: `file://~/Projects/kubecafe-qa/docs/3d/index.html`

**Cada semana:**
1. Muestra [docs/gifs/](./gifs/) relevantes (1 min)
2. Que estudiantes lean su escenario de semana
3. Revisa bitácoras (10 min)

**Para evaluación:**
- Dashboard [METRICAS-DASHBOARD.html](./METRICAS-DASHBOARD.html) → trazabilidad de aprendizaje
- Tabla [TRAZABILIDAD-RETO-A-RETO-ES.md](./TRAZABILIDAD-RETO-A-RETO-ES.md) → verificabilidad

---

### 🧪 Eres QA AUTOMATION ENGINEER

**Setup inicial:**
```bash
make install
make test
```

**Entender el framework:**
1. Lee [ARQUITECTURA-VISUAL-ES.md](./ARQUITECTURA-VISUAL-ES.md) (20 min)
2. Lee [tests/README.md](../tests/README.md) (10 min)
3. Abre [tests/features/test_basic.feature](../tests/features/test_basic.feature)
4. Abre [tests/conftest.py](../tests/conftest.py)

**Adaptar para TU caso de uso:**
1. Copia estructura: `tests/features/`, `tests/oracle/`, `conftest.py`
2. Modifica Gherkin para tus escenarios
3. Extiende oracle con tus validadores
4. Corre `make test` para verificar

**Validar cobertura:**
```bash
make validate  # Correr mutantes + coverage
```

---

### 🔍 Eres RECRUITER / REVISOR

**En 15 minutos, verifica profesionalismo:**

1. Abre [METRICAS-DASHBOARD.html](./METRICAS-DASHBOARD.html) (2 min)
   - Verifica: cobertura, mutantes, casos fallidos

2. Lee [README.md](../README.md) rápido (5 min)
   - Verifica: metodología clara, enfoque educativo

3. Revisa [TRAZABILIDAD-RETO-A-RETO-ES.md](./TRAZABILIDAD-RETO-A-RETO-ES.md) (5 min)
   - Verifica: 29 retos trazables, evidencia embebida

4. Abre 1-2 bitácoras de [docs/bitacoras/](./bitacoras/) (3 min)
   - Verifica: reflexión profesional, no copy-paste

**Conclusión en LinkedIn:** "Portafolio QA diferenciado. Framework reutilizable. Educación clara."

---

### 👨‍💼 Eres LÍDER / STAKEHOLDER

**Pregunta:** ¿Qué entreguemos en 30 minutos de revisión?

**Respuesta:**
1. [METRICAS-DASHBOARD.html](./METRICAS-DASHBOARD.html) — Métricas en vivo (5 min)
2. [README.md](../README.md) — Resumen ejecutivo (5 min)
3. Demo del 3D: [docs/3d/](./3d/) (10 min)
4. 1 bitácora de [docs/bitacoras/](./bitacoras/) — Calidad del aprendizaje (5 min)
5. [VALIDACION.md](./VALIDACION.md) — Garantía técnica (5 min)

---

## PARTE 4: EQUIVALENCIA EN TIEMPO

| Ruta | Total | Qué logras | Para quién |
|------|-------|-----------|-----------|
| A (Principiante) | 1 hora | Entiendes K8s y el proyecto | Nuevos en testing |
| B (Intermedio) | 1 hora | Puedes implementar features | QA con K8s base |
| C (Avanzado) | 1.5 horas | Puedes contribuir / adaptar | Ing. QA expertos |
| Profesor (semana 1) | 30 min | Materiales listos en clase | Educadores |
| Recruiter (review) | 15 min | Veredicto de calidad | Revisores |
| Ejecutar 1 semana | 45 min | 15-20 casos de test pasando | Estudiantes |

---

## PARTE 5: ¿QUÉ ES EXACTAMENTE ESTE PROYECTO?

### En 1 frase:
> Un framework educativo de QA automation para Kubernetes que transforma 29 retos del curso "De Cero a Capitán" en 100+ casos de test verificados, con documentación bilingüe accesible para niños 12+ y dashboard interactivo.

---

### El problema que resuelve:
- Cursos de Kubernetes existen, pero sin QA automation integrado
- Cursos de QA automation existen, pero sin Kubernetes real
- Material educativo de QA en inglés, poco accesible en español
- Difícil verificar aprendizaje en contexto profesional

---

### La solución:
1. **29 retos concretos** del curso "De Cero a Capitán"
2. **Mapeados a 100+ casos de test** con Pytest-BDD
3. **Oráculos funcionales** (validadores de verdad)
4. **Documentación bilingüe** (es/en)
5. **UI 3D interactiva** para visualizar conceptos
6. **Dashboard** con métricas en vivo (cobertura, mutantes, flakiness)
7. **Bitácoras semanales** para reflexión estudiante

---

### El valor por rol:

| Rol | Valor | Medida |
|-----|-------|--------|
| **Estudiante** | Portafolio profesional diferenciado | Visible en LinkedIn / GitHub |
| **QA Engineer** | Framework reutilizable | Adaptar para su caso de uso |
| **Educador** | Material estructurado y verificable | Métricas de aprendizaje |
| **Recruiter** | Evidencia de TDD + testing profesional | Dashboard interactivo |
| **Empresa** | QA automation como estándar de salida | Certificación implícita |

---

### Números finales:
- **29** retos del curso
- **100+** casos de test (Gherkin)
- **22** conceptos K8s mapeados
- **7** semanas de contenido
- **5** videos demostrativos
- **1** dashboard interactivo
- **2** idiomas (es/en)
- **147** líneas de documentación técnica
- **100%** trazable: Reto → Código → Evidencia

---

## NAVEGACIÓN RÁPIDA

```
¿Principiante? → Ruta A (CAPITULO-0)
¿Intermedio? → Ruta B (ANALOGIA-COMPLETA)
¿Avanzado? → Ruta C (ARQUITECTURA-VISUAL)

¿No sabes qué significa X? → GLOSARIO-INTERACTIVO

¿Tienes dudas de tu semana? → ESCENARIOS-CON-EJEMPLOS + bitacoras/

¿Quieres ver código? → tests/features/ + tests/oracle/

¿Necesitas verificar calidad? → METRICAS-DASHBOARD.html

¿Eres profesor? → Muestra CAPITULO-0 + 3D + Dashboard

¿Eres recruiter? → Dashboard + README + 1 bitácora
```

---

## CRÉDITOS Y VERSIONES

- **v1.0** (2 dic 2024): Roadmap inicial bilingüe
- **Autor:** Cristian Guerra
- **Proyecto:** KubeCafé QA — Educación + Testing
- **Licencia:** MIT (revisar LICENSE en raíz)

---

**Última actualización:** 2 de diciembre de 2024  
**Cambios desde v0.9:** Índice y roadmap estructura inicial completa

