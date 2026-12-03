# La Arquitectura: Cómo Testamos (pytest-bdd + Screenpy)

## ¿Cómo Probamos un Reto?

Cada reto pasa por un ciclo TDD riguroso. Este documento explica cómo.

## El Flujo de un Test: DADO → CUANDO → ENTONCES

Usamos **Gherkin** (BDD). Parece inglés o español simple, pero es código:

```gherkin
# language: es
Característica: Semana 00 - Docker

  Escenario: Reto 01 - Negativa
    Dado que tengo el Dockerfile original del reto "01-dockerfile-roto"
    Y que ejecuto "docker build -t kcqa-01-orig $ORIG_BASE"
    Cuando ejecuto "docker run -d -p 18001:80 --name kcqa-01-orig-run kcqa-01-orig"
    Y espero 3 segundos
    Entonces ejecuto "docker inspect -f {{.State.Running}} kcqa-01-orig-run"
    Y el resultado debe ser "false"
```

**¿Qué significa?**

1. **DADO (Given):** Setup — tengo el Dockerfile, construyo la imagen
2. **CUANDO (When):** Acción — levanto un contenedor
3. **ENTONCES (Then):** Verificación — compruebo que está muerto

---

## Los 3 Casos de Cada Reto

### 1. Negativa: El Reto Roto Debe Fallar

```gherkin
Escenario: Reto 01 - Negativa
  Dado que tengo el Dockerfile ORIGINAL (roto)
  Cuando construyo y corro un contenedor
  Entonces el contenedor debe estar MUERTO (State.Running = false)
  Y registro "PASA"
```

**¿Por qué?** Para verificar que nuestra prueba detecta el problema. Si pasa sin el problema, la prueba es ciega.

### 2. Positiva: El Reto Arreglado Debe Funcionar

```gherkin
Escenario: Reto 01 - Positiva
  Dado que tengo el Dockerfile ARREGLADO (correcto)
  Cuando construyo y corro un contenedor
  Entonces el contenedor debe estar VIVO (State.Running = true)
  Y debo poder conectarme (curl retorna 200)
  Y registro "PASA"
```

**¿Por qué?** Para verificar que la solución funciona de verdad.

### 3. Mutante: Rompemos el Arreglado y Debe Fallar

```gherkin
Escenario: Reto 01 - Mutante
  Dado que tengo el Dockerfile ARREGLADO
  Y que reemplazo 'daemon off;' con 'daemon on;' (mutante)
  Cuando construyo y corro
  Entonces debe fallar IGUAL que el original
  Y registro "PASA"
```

**¿Por qué?** Para verificar que nuestra prueba es inteligente. Cambiar un carácter debe romper.

---

## Resultado: Confianza

```
Negativa PASA  +  Positiva PASA  +  Mutante PASA  =  Test confiable
```

---

## Screenpy: Patrón de Testing Profesional

Screenpy es un patrón que separa **lo que haces** (acciones) de **lo que verificas** (aserciones).

### Sin Screenpy (difícil de leer):

```python
def test_docker_build():
    result = subprocess.run(["docker", "build", "-t", "test", "."], capture_output=True)
    assert result.returncode == 0
    result = subprocess.run(["docker", "run", "-d", "test"], capture_output=True)
    container_id = result.stdout.decode().strip()
    time.sleep(2)
    result = subprocess.run(["docker", "inspect", f"--format={{.State.Running}}", container_id], capture_output=True)
    assert "true" in result.stdout.decode()
```

### Con Screenpy (claro):

```python
@given("el Dockerfile correcto")
def step_docker_correcto(context):
    context.dockerfile = load_dockerfile("semana_00/01-reto/Dockerfile")

@when("construyo la imagen")
def step_build_image(context):
    context.image_id = DockerBuilder().build(context.dockerfile)

@then("el contenedor debe estar vivo")
def step_container_alive(context):
    container = DockerRunner().run(context.image_id)
    assert container.is_running() == True
```

**Ventaja:** Es legible como prosa. Los pasos se entienden sin explicación.

---

## Oráculo Funcional: Verificamos Comportamiento Real

No confiamos en regexes. Verificamos comportamiento verdadero:

```python
# tests/oracle/docker_oracle.py

def container_is_running(container_id: str) -> bool:
    """Verificar que el contenedor está realmente corriendo."""
    result = subprocess.run(
        ["docker", "inspect", f"--format={{.State.Running}}", container_id],
        capture_output=True
    )
    return result.stdout.decode().strip() == "true"

def http_status_is_200(url: str) -> bool:
    """Verificar que el servidor responde 200."""
    response = requests.get(url, timeout=3)
    return response.status_code == 200

def file_exists_in_container(container_id: str, file_path: str) -> bool:
    """Verificar que un archivo existe adentro."""
    result = subprocess.run(
        ["docker", "exec", container_id, "test", "-f", file_path],
        capture_output=True
    )
    return result.returncode == 0
```

**Ventaja:** Verificamos hechos, no palabras. Si falla, es porque realmente falla.

---

## Matriz de Trazabilidad: Requisito → Prueba → Resultado

```
Semana | Reto | Requisito | Paso | Verificación | Resultado
-------|------|-----------|------|--------------|----------
00     | 01   | PID 1 en  | 1. Build | docker inspect | PASA ✓
       |      | foreground| 2. Run   | State.Running  | PASA ✓
       |      |           | 3. Wait  | = true         | PASA ✓
-------|------|-----------|------|--------------|----------
00     | 02   | ENV var   | 1. Build | env | PASA ✓
       |      | presente  | 2. Run   | echo $API_KEY | PASA ✓
       |      |           | 3. Check | != empty | PASA ✓
```

---

## Evidencia Generada

Cada prueba genera:

```
evidencias/semana-00/20241202-143022/
├── semana-00.log              Logs de stdout/stderr
├── resultados.json             Matriz de trazabilidad
├── entorno.txt                 Versiones (Docker, Kubernetes, etc)
└── artefactos/
    ├── dockerfile-01-orig      Dockerfile original
    ├── dockerfile-01-fix       Dockerfile arreglado
    └── dockerfile-01-mut       Dockerfile mutante
```

**Contenido de resultados.json:**
```json
{
  "semana": "00",
  "reto": "01",
  "timestamp": "2024-12-02T14:30:22Z",
  "negativa": {
    "status": "PASA",
    "duracion_segundos": 12.3,
    "verificacion": "docker inspect --format={{.State.Running}} = false"
  },
  "positiva": {
    "status": "PASA",
    "duracion_segundos": 14.1,
    "verificacion": "docker inspect --format={{.State.Running}} = true"
  },
  "mutante": {
    "status": "PASA",
    "duracion_segundos": 12.8,
    "verificacion": "docker inspect --format={{.State.Running}} = false"
  }
}
```

---

## Ciclo Completo en 15 Minutos

```
┌─────────────────────────────────────────────────────────┐
│                   Ciclo TDD Completo                   │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  00:00  Negativa: "Docker build" + "docker run"        │
│  00:03  → Verificar que muere (State.Running = false)  │
│  00:03  Positiva: "Docker build" (arreglado)           │
│  00:06  → Verificar que vive (State.Running = true)    │
│  00:08  → HTTP GET localhost:18001 → 200              │
│  00:09  Mutante: "Docker build" (mutante)              │
│  00:12  → Verificar que muere (State.Running = false)  │
│  00:15  ✓ Tres pruebas completas, confianza 100%      │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

---

## Configuración de pytest

**conftest.py:** Setup global

```python
import pytest
import docker
import kind

@pytest.fixture(scope="session")
def kind_cluster():
    """Levantar un clúster Kind compartido por toda la sesión."""
    cluster = kind.KindCluster(name="kubecafe-qa")
    cluster.create()
    yield cluster
    cluster.delete()

@pytest.fixture(scope="function")
def namespace(kind_cluster):
    """Crear un namespace nuevo para cada test."""
    ns = kind_cluster.create_namespace("test-" + uuid.uuid4().hex[:8])
    yield ns
    kind_cluster.delete_namespace(ns)

@pytest.fixture
def docker_client():
    """Cliente Docker compartido."""
    return docker.from_env()
```

---

## Stubs en tests/steps/

Cada paso de Gherkin se implementa en Python:

```python
# tests/steps/semana_00_steps.py

from behave import given, when, then

@given('el archivo "{file}" está disponible')
def step_file_available(context, file):
    context.file_path = f"fork/{file}"
    assert os.path.exists(context.file_path)

@when('ejecuto "{cmd}"')
def step_execute_command(context, cmd):
    result = subprocess.run(cmd, shell=True, capture_output=True)
    context.last_result = result
    context.last_output = result.stdout.decode()

@then('el resultado debe ser "{expected}"')
def step_check_result(context, expected):
    actual = context.last_output.strip()
    assert actual == expected, f"Expected {expected}, got {actual}"
```

---

## Resumen: Las Reglas de Prueba

1. **Negativa PASA** = La prueba detecta el problema
2. **Positiva PASA** = La solución funciona
3. **Mutante PASA** = La prueba es inteligente
4. **Oráculo** = Verificamos hechos, no palabras
5. **Trazabilidad** = Requisito → Prueba → Resultado
6. **Evidencia** = Logs, timestamps, artefactos

**Si los 3 pasan, puedes confiar en el test. ✓**

---

**Lectura recomendada:**
- Vuelve a: `/docs/ESCENARIOS-CON-EJEMPLOS-ES.md` (retos reales)
- Próximo: `/docs/METRICAS-Y-EVIDENCIA-ES.md` (cómo medimos calidad)
