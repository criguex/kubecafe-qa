# Arquitectura TDD - kubecafe-qa

Implementación de pruebas BDD/SDET para Kubernetes usando pytest-bdd y el patrón Screenpy (Abilities, Tasks, Questions).

## Estructura

```
tests/
├── conftest.py                 # Fixtures globales (Kind cluster, namespaces, Actor, Abilities)
├── oracle/
│   ├── __init__.py
│   ├── docker_oracle.py        # Oráculos Docker (verdad del sistema)
│   └── k8s_oracle.py           # Oráculos Kubernetes (verdad del cluster)
├── steps/
│   ├── __init__.py
│   └── semana_00_steps.py      # Step definitions BDD para Semana 00 (Docker)
└── features/
    ├── semana_00_docker.feature    # Escenarios BDD en Gherkin (español)
    └── semana_03_services.feature  # Escenarios BDD en Gherkin (español)
```

## Componentes Clave

### 1. conftest.py - Configuración Global

**Fixtures:**
- `kind_cluster`: Levanta/teardown cluster Kind (reutilizable)
- `namespace`: Crea namespace aislado por test
- `docker_cleanup`: Limpia imágenes/contenedores `kcqa-*`
- `actor`: Instancia Actor con Abilities

**Clases:**
- `Actor`: Personaje que realiza acciones (patrón Screenpy)
- `Ability`: Base de todas las capacidades
  - `UseKubectl`: Ejecuta comandos kubectl
  - `UseDocker`: Construye y corre contenedores
  - `ManifestLoader`: Carga manifiestos YAML/JSON
- `Task`: Acciones complejas (BuildDockerImage, RunContainer, etc.)
- `Question`: Oráculos (preguntas al sistema)

### 2. oracle/docker_oracle.py - Oráculos Docker

**Métodos principales:**
- `container_exists(image_or_id)` → bool
- `container_is_running(container_id)` → bool
- `container_pid_is_one(container_id)` → bool (UID != 0)
- `container_has_env(container_id, key, value)` → bool
- `container_port_accessible(port)` → int (código HTTP)
- `get_container_logs(container_id)` → str
- `get_container_exit_code(container_id)` → int
- `image_digest(image)` → str (SHA256)

**Eventos:**
- `emit_oracle_event(reto, caso, estado, detalles)` → JSON a stdout

### 3. oracle/k8s_oracle.py - Oráculos Kubernetes

**Métodos principales:**
- `pod_exists(pod_name)` → bool
- `pod_phase(pod_name)` → str (Running, Pending, CrashLoopBackOff, etc.)
- `pod_restarts(pod_name)` → int
- `pod_ready(pod_name)` → bool
- `service_has_endpoints(service_name)` → bool
- `pod_logs(pod_name)` → str
- `exec_in_pod(pod_name, cmd)` → (exit_code, stdout, stderr)
- `pod_cpu_usage(pod_name)` → str | None
- `pod_memory_usage(pod_name)` → str | None
- `pod_crash_loop(pod_name)` → bool
- `pod_image_pull_error(pod_name)` → bool
- `namespace_exists(namespace_name)` → bool

**Eventos:**
- `emit_k8s_oracle_event(reto, caso, estado, pod_state, detalles)` → JSON a stdout

### 4. steps/semana_00_steps.py - Step Definitions BDD

**Patrón Given-When-Then:**
- **Given**: Preparar (setear paths, crear directorios, copiar archivos)
- **When**: Actuar (docker build, docker run, curl, etc.)
- **Then**: Verificar (oráculos consultan verdad)

**Ejemplos:**
```gherkin
Dado que el fork se encuentra en la ruta "$FORK"
Y que la imagen base "nginx:alpine" está disponible localmente
Cuando ejecuto "docker build -t kcqa-01-orig ..."
Y espero 3 segundos
Entonces el resultado debe ser "true"
Y el código HTTP debe ser "200"
```

### 5. features/semana_00_docker.feature - Escenarios BDD

**Estructura:**
- 5 retos × 3 casos (negativa, positiva, mutante) = 15 escenarios
- Cada caso prueba un requisito específico del reto
- **Negativa**: Original debe fallar (prueba que el test detecta el bug)
- **Positiva**: Fix debe pasar (prueba que la solución funciona)
- **Mutante**: Reintroducir bug debe fallar (prueba que se detecta regresión)

## Cómo Ejecutar

### Instalación de dependencias

```bash
pip install -r requirements-dev.txt
```

### Ejecutar todos los tests de Semana 00

```bash
pytest tests/steps/semana_00_steps.py -v -m semana_00
```

### Ejecutar solo los positivos

```bash
pytest tests/steps/semana_00_steps.py -v -m "semana_00 and positiva"
```

### Ejecutar solo mutantes

```bash
pytest tests/steps/semana_00_steps.py -v -m "semana_00 and mutante"
```

### Ver reportes detallados

```bash
pytest tests/steps/semana_00_steps.py -v --tb=short 2>&1 | tee test-results.log
```

### Generar reporte JUnit (para CI)

```bash
pytest tests/steps/semana_00_steps.py -v --junit-xml=results.xml
```

## Patrón Screenpy (Actor Model)

El Actor es el "personaje" que realiza acciones en el sistema bajo prueba.

```python
# En conftest.py:
actor = Actor()
actor.can_use(UseKubectl(...))
actor.can_use(UseDocker())
actor.can_use(ManifestLoader(...))

# En un test:
actor.attends_to(BuildDockerImage("./app", "myapp:v1"))
http_code = actor.asks(ContainerPortAccessible(8080))
assert http_code == 200
```

**Ventajas:**
- Lenguaje natural en tests
- Fácil reutilización de Abilities
- Separación clara entre setup/act/verify
- Oráculos centralizados (no spreads por todo el código)

## Integración con UI 3D

Los oráculos emiten eventos JSON a stdout:

```json
{"reto": "01-dockerfile-roto", "caso": "positiva", "estado": "PASS", "detalles": {...}}
```

La UI 3D puede consumir estos eventos para:
- Mostrar progreso en tiempo real
- Actualizar estado de cada reto/caso
- Visualizar diagrama de máquinas del flujo Docker → Kubernetes
- Mostrar puntos de fallo (CrashLoopBackOff, ImagePullBackOff, etc.)

## Próximas Semanas

**Semana 01 (Pods):** `tests/steps/semana_01_steps.py`
```python
# Levanta Pod, verifica fase, logs, restarts
pod_phase = oracle.pod_phase("my-app")  # "Running"
is_ready = oracle.pod_ready("my-app")   # True
```

**Semana 02 (Deployments):**
```python
# Verifica replicas, actualización, rollback
all_ready = oracle.deployment_replicas_ready("app-deployment")
```

**Semana 03 (Services):**
```python
# Verifica endpoints, DNS, circuit-breaking
has_endpoints = oracle.service_has_endpoints("app-svc")
```

## Troubleshooting

### "Kind cluster no está listo"
- Verificar: `kind get clusters`
- Logs: `kind logs --name kubecafe`

### "docker build falló: permission denied"
- Verificar que Docker daemon está corriendo: `docker ps`
- En Mac/WSL: reiniciar Docker

### "Namespace stuck in Terminating"
- Finalizar a mano: `kubectl delete namespace <ns> --grace-period=0 --force`

### KUBECONFIG no se encuentra
- Verificar: `ls ~/.kube/kind-kubecafe.yaml`
- Limpiar: `rm -rf ~/.kube/kind-*.yaml && kind delete cluster --name kubecafe`

## Referencias

- [pytest-bdd Docs](https://pytest-bdd.readthedocs.io/)
- [Screenpy Pattern](https://screenpy-docs.readthedocs.io/)
- [kubectl API](https://kubernetes.io/docs/reference/generated/kubectl/kubectl-commands/)
- [Docker API via CLI](https://docs.docker.com/engine/reference/commandline/cli/)
