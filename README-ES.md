# KubeCafé QA — De la Cocina a la Cafetería de Kubernetes

¡Hola! Imagina que Kubernetes es una **cafetería super automatizada**. Este proyecto te enseña cómo funciona probando cada reto del workshop de Kubernetes con un método que un detective usaría: buscar pistas, encontrar el problema, arreglarlo y verificar que realmente está arreglado.

## ¿Qué es KubeCafé?

KubeCafé QA es un **laboratorio de calidad** sobre 7 semanas de Kubernetes. En lugar de solo hacer los retos del curso, aquí **probamos que funcionan de verdad** — no solo con palabras, sino con evidencia: logs, timestamps y números.

Cada semana tiene 4-6 retos. Para cada reto hacemos **3 pruebas**:

1. **Negativa:** Vemos que el reto roto se quiebra (como esperamos)
2. **Positiva:** Vemos que el reto arreglado funciona (éxito)
3. **Mutante:** Rompemos el reto arreglado y verificamos que la prueba lo detecta (la prueba no es ciega)

Resultado: confianza de que nuestras pruebas sirven para algo.

## La Analogía del Café ☕

Este proyecto usa una analogía simple: Kubernetes es una **cafetería automatizada**.

| Concepto Real | En KubeCafé | En Kubernetes | ¿Qué Hace? |
|---|---|---|---|
| Grano de café | Código (app.py) | Container image | El "qué" hacemos |
| Moledor de café | Dockerfile | Build system | Cómo lo preparamos |
| Máquina de café | Pod | Pod | Dónde corre |
| Barista | kubelet | Node component | Quién lo cuida |
| Mostrador | Service | Service | Dónde lo sirven |
| Carta del día | ConfigMap | ConfigMap | Qué ofrecemos |
| Receta secreta | Secret | Secret | Qué guardamos |
| Estantes | PersistentVolume | PV | Dónde lo almacenamos |
| Jefe de cocina | Deployment | Deployment | Quién organiza |
| Dueño de la franquicia | Helm | Helm | Quién empaqueta |

Ver más en `/docs/ANALOGIA-COMPLETA-ES.md`.

## ¿Cómo Funciona?

```
┌──────────────────────────────────────────────────────────┐
│          El Flujo de las 7 Semanas de KubeCafé          │
├──────────────────────────────────────────────────────────┤
│                                                          │
│  Semana 00: Docker (Moledor)                            │
│    └─ 5 retos: build, ENV, host, puertos, permisos     │
│                                                          │
│  Semana 01: Pods (Máquina de café)                      │
│    └─ 4 retos: contenedores, volumenes, red            │
│                                                          │
│  Semana 02: Deployments (Jefe de cocina)               │
│    └─ 4 retos: replicas, rolling, rollback             │
│                                                          │
│  Semana 03: Services (Mostrador)                        │
│    └─ 4 retos: ClusterIP, NodePort, LoadBalancer       │
│                                                          │
│  Semana 04: Configuración (Carta del día)              │
│    └─ 5 retos: ConfigMap, Secret, montura             │
│                                                          │
│  Semana 05: Salud (Doctor de la cafetería)             │
│    └─ 4 retos: liveness, readiness, security           │
│                                                          │
│  Semana 06: Helm (Franquicia)                           │
│    └─ 6 retos: charts, valores, templates              │
│                                                          │
└──────────────────────────────────────────────────────────┘
```

## Los 7 Retos por Semana

| Semana | Tema | Retos | ¿Qué Aprendes? | Analogía |
|---|---|---|---|---|
| 00 | Docker | 5 | Cómo empacar código | Moledor de café |
| 01 | Pods | 4 | Dónde corre el código | Máquina de café |
| 02 | Deployments | 4 | Cómo replicar máquinas | Jefe de cocina |
| 03 | Services | 4 | Cómo servir la bebida | Mostrador |
| 04 | Configuración | 5 | Qué decimos y guardamos | Carta y receta secreta |
| 05 | Salud | 4 | Cómo saber si anda bien | Doctor de la cafetería |
| 06 | Helm | 6 | Cómo empacar todo junto | Dueño de franquicia |

## Cómo Correr los Tests

### Requisitos

- Python 3.8+
- Docker 29+
- Kind (Kubernetes in Docker)
- kubectl

### Instalación

```bash
cd ~/Projects/kubecafe-qa
make install
```

### Correr todos los tests

```bash
make test
```

Genera **logs con timestamps**. Cada corrida se archiva en `evidencias/`.

### Correr tests de una semana

```bash
make test week=00
make test week=03
```

### Verificar que las herramientas estén configuradas

```bash
make fixtures
```

## ¿Qué Significa que un Test "Pase"?

Un test "pasa" cuando:

1. **Negativa PASA:** El archivo roto falla (como debe)
2. **Positiva PASA:** El archivo arreglado funciona (éxito)
3. **Mutante PASA:** Rompemos el arreglado y falla (la prueba es inteligente)

Si cualquiera falla, **algo está mal** — ya sea en el código, en la prueba o en el test mismo.

Resultado: **confianza**.

## Hallazgos Interesantes

Durante el QA, encontramos **26 defectos** en el validador oficial del curso:

- **22 falsos positivos:** El validador dice "pasa" pero no debería pasar
- **4 falsos negativos:** El validador dice "falla" pero debería pasar

Ejemplo Semana 00: El validador oficial no detectaba que un Dockerfile sin `daemon off;` hace que Nginx se apague inmediatamente. Nuestras pruebas lo atrapan.

Ver evidencia completa en `docs/VALIDACION.md`.

## Estructura de Carpetas

```
kubecafe-qa/
├── README-ES.md              Este archivo (español)
├── README-EN.md              Versión en inglés
│
├── tests/
│   ├── conftest.py           Configuración de pytest
│   ├── features/             Archivos .feature (Gherkin BDD)
│   ├── steps/                Pasos en Python (Gherkin → acciones)
│   └── oracle/               Verificadores funcionales (verdad)
│
├── docs/
│   ├── ANALOGIA-COMPLETA-ES.md    Mapeo café ↔ Kubernetes
│   ├── ESCENARIOS-CON-EJEMPLOS-ES.md  7 semanas detalladas
│   ├── COMO-LEER-LAS-BITACORAS-ES.md  Guía de hallazgos
│   ├── ARQUITECTURA-VISUAL-ES.md      Cómo testamos (pytest-bdd)
│   ├── METRICAS-Y-EVIDENCIA-ES.md     Cómo sabemos que funciona
│   │
│   └── 3d/                   Visualizaciones interactivas
│
├── evidencias/               Logs y resultados de test runs
├── vault/                    Notas de estudio (Obsidian)
└── bin/                      Herramientas (mutación, etc.)
```

## Visualización 3D Navegable

Dos figuras interactivas (abre en navegador, sin servidor):

### De Docker a Kubernetes

Recorrido completo: código → contenedor → Kubernetes. Cada etapa muestra dónde QA verifica.

**Archivo:** `docs/3d/de-docker-a-kubernetes.html`

### Diagnóstico de Kubernetes

Siete problemas comunes y cómo arreglarlos:
- ImagePullBackOff
- CrashLoopBackOff
- Pending
- CreateContainerConfigError
- Service sin Endpoints
- OOMKilled
- Probe failures

**Archivo:** `docs/3d/diagnostico-kubernetes.html`

## Contribuir

### Añadir un reto nuevo

1. Crear `.feature` en `tests/features/semana_NN_tema.feature`
2. Escribir pasos en `tests/steps/semana_NN_steps.py`
3. Crear oráculo en `tests/oracle/`
4. Documentar hallazgos en `docs/escenarios/semana-NN/`
5. Correr: `make test week=NN`

### Estilo

- **Sin emojis** en documentación técnica
- **Timestamps** en todos los logs
- **Tablas claras:** columnas obvias
- **Código real:** no pseudocódigo
- **Analogías consistentes:** café todo el tiempo

## Métricas y Evidencia

Cada corrida genera:

- Timestamp exacto de inicio/fin
- Log por caso (negativa, positiva, mutante)
- Matriz de trazabilidad: Requisito → Paso → Verificación → Resultado
- JSON con metadatos (duración, versión de Kubernetes)

**Archivo:**
```
evidencias/semana-00/20241202-143022/
├── semana-00.log
├── resultados.json
└── entorno.txt
```

## Referencias

- Curso original: https://github.com/edwinbermudez91/Fundamentos-Kubernetes
- Pytest-BDD: https://pytest-bdd.readthedocs.io/
- Screenpy (patrón de testing): https://screenpy-docs.readthedocs.io/
- Kind (Kubernetes en Docker): https://kind.sigs.k8s.io/

## Lectura Recomendada

1. Comienza aquí: `/docs/ANALOGIA-COMPLETA-ES.md`
2. Luego estudia: `/docs/ESCENARIOS-CON-EJEMPLOS-ES.md`
3. Profundiza: `/docs/ARQUITECTURA-VISUAL-ES.md`
4. Verifica: `/docs/METRICAS-Y-EVIDENCIA-ES.md`

## Autor

Cristian Guerra ([@criguex](https://github.com/criguex))

Workshop KubeCafé, 2024. Cloud Native Medellín (CNCF).

---

**¿Listo para empezar?** Corre:
```bash
make install
make test week=00
```
