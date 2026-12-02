# KubeCafé QA — De Bash Scripts a Pytest-BDD + Screenplay

Automatización profesional para el curso "De Cero a Capitán en Kubernetes" de Cloud Native Medellín (CNCF). Este laboratorio aplica las tres técnicas de QA fundamentales (pruebas negativa, positiva y mutante) a cada reto del curso, dejando evidencia completa: logs con timestamp, matrices de trazabilidad y diagnósticos 3D navegables.

## Visión

Transformar la validación manual de retos en una suite de tests reproducibles. Cada reto pasa por un ciclo TDD riguroso: se reproduce el fallo (negativa), se valida la solución (positiva) y se reintroduce el defecto para verificar que la prueba lo detecta (mutante). El resultado es confianza de que el test no es ciego.

## Qué es KubeCafé

KubeCafé QA es un laboratorio de calidad sobre retos de Kubernetes. El curso original ofrece 7 semanas (Docker, Pods, Deployments, Services, Configuración, Salud, Helm) con 29 retos repartidos. Este proyecto:

- Reproduce cada reto en un clúster Kind aislado
- Valida comportamiento real (contenedor corriendo, `id -u`, status de Kubernetes) en lugar de confiar en regex
- Documento cada hallazgo: si el validador oficial falla, se investiga por qué
- Genera evidencia verificable: logs, timestamps, matriz de requisito → caso → salida

## Avance

| Semana | Tema | Retos | Pruebas | Hallazgos |
|---|---|---|---|---|
| 00 | Docker | 5/5 | 16 PASA | Validador oficial ciego a un defecto (ver docs/semana-00/hallazgos.md) |
| 01 | Arquitectura y Pods | 4/4 | 18 PASA | — |
| 02 | Deployments | 4/4 | verificado | Incidente de infraestructura (ver vault/bitacoras/bitacora-semana-02.md) |
| 03 | Services y Gateway API | 4/4 | 14 PASA | — |
| 04 | Configuración y almacenamiento | 5/5 | 17 PASA | — |
| 05 | Salud, recursos y RBAC | 4/4 | 19 PASA | — |
| 06 | Helm | 6/6 | verificado | Cobertura parcial (2 de 6 retos, ver vault/semanas/semana-06.md) |

Reporte de auditoría: 26 defectos encontrados en el validador oficial del curso (22 falsos positivos, 4 falsos negativos). Detalle en docs/validador/informe.md.

## Cómo correr los tests

### Requisitos

- Python 3.8+
- Docker 29+ o Kind para clústers aislados
- pytest y pytest-bdd

### Instalación

```bash
make install
```

### Correr todos los tests

```bash
make test
```

Genera logs en la salida estándar. Cada corrida se etiqueta con timestamp y se archiva en evidencias/.

### Correr tests de una semana

```bash
make test week=00
make test week=03
```

### Verificar fixtures

```bash
make fixtures
```

Valida que tests/conftest.py esté correcto y lista todas las fixtures disponibles.

## Arquitectura

### Componentes principales

```
tests/
├── conftest.py           Fixtures de pytest (Kind cluster, namespaces, cleanup)
├── features/             Archivos .feature (Gherkin BDD)
│   ├── semana_00_docker.feature
│   └── semana_03_services.feature
├── steps/                Step definitions (Gherkin → Python)
│   └── semana_00_steps.py
└── oracle/               Validadores funcionales (verdad)
    ├── docker_oracle.py  Comportamiento real de contenedores
    └── k8s_oracle.py     Comportamiento real de Kubernetes

scripts/
├── run-all-weeks.sh      Ejecutar todas las semanas con logging
└── check-fixtures.sh     Validar que fixtures estén cargadas

docs/
├── 3d/                   Visualizaciones navegables
│   ├── de-docker-a-kubernetes.html
│   └── diagnostico-kubernetes.html
├── aprende/              Guías de aprendizaje sin jargón
├── semana-*/             Hallazgos y trazabilidad por semana
└── validador/            Auditoría del validador del curso

evidencias/               Logs, resultados y timestamps de cada corrida

vault/                    Notas de trazabilidad del curso (Obsidian)
├── bitacoras/           Diario técnico de cada semana
├── semanas/             Resumen de retos y verificación
├── metodo/              Fundamentos de QA aplicados (TDD, mutantes, oráculo)
└── reportes/            Auditorías y análisis
```

### Ciclo de pruebas (Negativa → Positiva → Mutante)

Cada reto sigue este flujo:

1. **Negativa:** El archivo roto del curso debe fallar la aserción. Si pasa, la prueba no detecta el defecto.
   ```bash
   pytest tests/features/semana_00_docker.feature -v -k "negativa"
   ```

2. **Positiva:** La solución entregada debe pasar. Si falla, hay un problema en la solución o en la prueba.
   ```bash
   pytest tests/features/semana_00_docker.feature -v -k "positiva"
   ```

3. **Mutante:** Se reintroduce el defecto en la solución; la prueba debe fallar. Si pasa, la prueba es ciega.
   ```bash
   pytest tests/features/semana_00_docker.feature -v -k "mutante"
   ```

Resultado: confianza de que el test detecta exactamente lo que debe.

### Oráculo funcional

Las aserciones validan comportamiento real, no texto:

- Contenedor: ¿corre? ¿`id -u` retorna el UID correcto? ¿el archivo `.env` está dentro?
- Kubernetes: ¿el Pod está en `Running`? ¿`curl` retorna 200? ¿`status.phase` es el esperado?
- API: `kubectl auth can-i`, `kubectl get`, `kubectl describe` → datos JSON verificables.

Ver: tests/oracle/docker_oracle.py y tests/oracle/k8s_oracle.py.

## Visualización 3D

Dos figuras navegables sin servidor (abre en navegador):

### De Docker a Kubernetes

Recorrido completo del contenedor al clúster. Muestra cada etapa (build, push, scheduler, probe) y los puntos de control donde QA verifica. Archivo: `docs/3d/de-docker-a-kubernetes/de-docker-a-kubernetes.html`

### Diagnóstico de Kubernetes

Siete estaciones de troubleshooting: ImagePullBackOff, CrashLoopBackOff, Pending, CreateContainerConfigError, Service sin Endpoints, OOMKilled, probe/securityContext. Cada una muestra el comando exacto para diagnosticar y reparar.

Archivo: `docs/3d/diagnostico-kubernetes/diagnostico-kubernetes.html`

Fuentes: `docs/3d/de-docker-a-kubernetes/datos.js` y documentación en `docs/3d/README.md`.

## Estructura de carpetas

```
kubecafe-qa/
├── README.md                   Este archivo
├── Makefile                    Automatización de tareas
├── .gitignore                  Archivos a ignorar
├── requirements.txt            Dependencias de Python
│
├── tests/
│   ├── conftest.py             Fixtures de pytest
│   ├── features/               Gherkin .feature (BDD)
│   ├── steps/                  Step definitions (Gherkin → Python)
│   └── oracle/                 Validadores funcionales
│
├── scripts/
│   ├── run-all-weeks.sh        Ejecutar todas las semanas
│   └── check-fixtures.sh       Verificar fixtures
│
├── docs/
│   ├── 3d/                     Visualizaciones interactivas
│   ├── aprende/                Guías sin jargón
│   ├── semana-*/               Trazabilidad por semana
│   ├── validador/              Auditoría del validador
│   └── guias/                  Cómo contribuir
│
├── evidencias/                 Logs y resultados de test runs
├── vault/                      Notas de trazabilidad (Obsidian)
├── fork-snapshot/              Snapshot de soluciones entregadas
├── bin/                        Utilidades (mutación, etc.)
└── _archivo/                   Documentos internos movidos
```

## Contribuir

### Añadir un reto nuevo o una nueva semana

1. Crear el archivo .feature en tests/features/:
   ```gherkin
   # tests/features/semana_07_networking.feature
   Feature: Semana 07 - Networking
     
     Scenario: Reto 01 - Ingress roto
       Given el archivo "reto-01-ingress.yaml" del curso
       When aplico el Ingress
       Then el status.loadBalancer.ingress debe estar vacío
   ```

2. Implementar los steps en tests/steps/:
   ```python
   # tests/steps/semana_07_steps.py
   @given('el archivo "{file}" del curso')
   def step_read_file(context, file):
       context.yaml = load_from_course(file)
   ```

3. Escribir el oráculo en tests/oracle/:
   ```python
   # Validar comportamiento real
   def ingress_status_empty(namespace, name):
       ingress = api.get_ingress(namespace, name)
       return ingress.status.loadBalancer.ingress == []
   ```

4. Documentar en docs/semana-07/hallazgos.md:
   - Síntoma, causa raíz, lección
   - Incluir evidencia (logs, timestamps)

5. Correr el test:
   ```bash
   make test week=07
   ```

### Estilo y convenciones

- **Nombres:** `semana_NN_tema.feature`, `semana_NN_steps.py`
- **Pasos:** Usar "Given/When/Then" claros, sin jargón Kubernetes
- **Oráculo:** Función pura que retorna bool o levanta excepción con mensaje claro
- **Documentación:** Sin emojis, con timestamps y evidencia verificable
- **Commits:** A nombre del autor original; "feat: añadir semana 07", "fix: oráculo de Ingress"

## Métricas y evidencia

Cada corrida genera:

- Timestamp exacto de inicio/fin
- Log por caso (negativa, positiva, mutante)
- Matriz de trazabilidad: Requisito → Paso de Gherkin → Oráculo → Resultado
- JSON con metadatos (duración, cluster, versión de Kubernetes)

Archivo de salida:
```
evidencias/
└── semana-00/
    └── 20241202-143022/
        ├── semana-00.log
        ├── resultados.json
        └── entorno.txt
```

## Referencias

- Curso original: https://github.com/edwinbermudez91/Fundamentos-Kubernetes
- Pytest-BDD: https://pytest-bdd.readthedocs.io/
- Screenplay pattern: docs/aprende/screenplay.md
- Método TDD en KubeCafé: docs/metodo/trazabilidad-y-evidencia.md

## Autor

Cristian Guerra ([@criguex](https://github.com/criguex))

Workshop KubeCafé, 2024. Cloud Native Medellín (CNCF).
