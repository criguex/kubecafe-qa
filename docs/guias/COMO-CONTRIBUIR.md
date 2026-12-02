# Cómo contribuir — Añadir un reto nuevo

Este documento explica paso a paso cómo añadir un reto nuevo o extender KubeCafé QA para una semana adicional.

## 1. Estructura de un reto

Cada reto necesita:

- **Archivo .feature (Gherkin):** Describe el test en lenguaje legible
- **Step definitions (.py):** Mapea los pasos de Gherkin a código Python
- **Oracle (.py):** Validador que mide comportamiento real
- **Documentación (hallazgos.md):** Síntoma, causa raíz, lección

## 2. Crear el archivo .feature

Crea `tests/features/semana_NN_tema.feature`:

```gherkin
# tests/features/semana_07_networking.feature
Feature: Semana 07 - Networking y Gateway API
  Como estudiante del curso
  Quiero validar que el Ingress roto del reto sea detectado
  Para aprender a diagnosticar problemas de enrutamiento

  Scenario: Reto 01 - Ingress con selector roto (negativa)
    Given cargo el archivo "reto-01-ingress.yaml" del curso
    And lo aplico al cluster en el namespace "kcqa-semana07"
    When consulto el status del Ingress "my-ingress"
    Then el status.loadBalancer.ingress debe estar vacío
    And el test detecta el defecto

  Scenario: Reto 01 - Ingress con selector roto (positiva)
    Given cargo el archivo "reto-01-ingress-fixed.yaml"
    And lo aplico al cluster en el namespace "kcqa-semana07"
    When consulto el status del Ingress "my-ingress"
    Then el Ingress tiene una IP asignada
    And el backend está ready

  Scenario: Reto 01 - Ingress corregido pero reintroduzco el defecto (mutante)
    Given cargo el archivo "reto-01-ingress-fixed.yaml"
    And lo mutaciono: cambio el selector "app: web" por "app: broken"
    And lo aplico al cluster
    When consulto el status del Ingress "my-ingress"
    Then el status.loadBalancer.ingress debe estar vacío
    And el test detecta el defecto nuevamente
```

**Reglas de formato:**

- Usar "Given/When/Then" claros
- Evitar jargón técnico (usar "lo aplico" en lugar de "kubectl apply")
- Separar negativa, positiva y mutante en escenarios distintos
- Pasos deben ser verificables (miden comportamiento, no texto)

## 3. Implementar los steps

Crea `tests/steps/semana_NN_steps.py`:

```python
# tests/steps/semana_07_steps.py
import os
from pathlib import Path
from pytest_bdd import given, when, then, parsers
from tests.oracle.k8s_oracle import K8sOracle

@given(parsers.parse('cargo el archivo "{file}" del curso'))
def step_load_file(context, file):
    """Cargar YAML del curso."""
    course_dir = Path("../fork-snapshot")
    file_path = course_dir / file
    with open(file_path, "r") as f:
        context.yaml_content = f.read()
    context.file_name = file

@given(parsers.parse('lo aplico al cluster en el namespace "{namespace}"'))
def step_apply_to_cluster(context, namespace):
    """Aplicar el YAML a Kind."""
    context.namespace = namespace
    # Crear namespace si no existe
    context.oracle.create_namespace(namespace)
    # Aplicar YAML
    context.oracle.apply_yaml(context.yaml_content, namespace)

@when(parsers.parse('consulto el status del Ingress "{name}"'))
def step_get_ingress_status(context, name):
    """Obtener status del Ingress."""
    context.ingress_name = name
    context.ingress_status = context.oracle.get_ingress_status(
        context.namespace, name
    )

@then(parsers.parse('el status.loadBalancer.ingress debe estar vacío'))
def step_ingress_status_empty(context):
    """Verificar que no hay IP asignada."""
    assert (
        not context.ingress_status or
        not context.ingress_status.get("loadBalancer", {}).get("ingress")
    ), "El Ingress no debería tener IP asignada"

@then('el test detecta el defecto')
def step_test_detects_defect(context):
    """Verificación que ya se hizo en pasos anteriores."""
    pass
```

**Reglas:**

- Cada paso debe ser idempotente (si lo corres dos veces, pasa las dos)
- Usar fixtures de `context` para compartir estado
- Si faltas un paso, pytest-bdd lo dirá claramente
- Reutilizar pasos cuando sea posible

## 4. Implementar el Oracle

El oracle valida comportamiento real. Extiende `tests/oracle/k8s_oracle.py`:

```python
# tests/oracle/k8s_oracle.py (añadir métodos)

class K8sOracle:
    
    def get_ingress_status(self, namespace: str, name: str) -> dict:
        """
        Obtener status de un Ingress.
        
        Returns:
            dict con .metadata.name, .status.loadBalancer.ingress[], etc.
        """
        from kubernetes import client
        api = client.CustomObjectsApi()
        try:
            ing = api.get_namespaced_custom_object(
                group="networking.k8s.io",
                version="v1",
                namespace=namespace,
                plural="ingresses",
                name=name
            )
            return ing
        except Exception as e:
            # Ingress no existe o está en error
            return None
    
    def ingress_has_ip(self, namespace: str, name: str) -> bool:
        """Verificar que el Ingress tiene IP asignada."""
        status = self.get_ingress_status(namespace, name)
        if not status:
            return False
        ingress_list = (
            status.get("status", {})
            .get("loadBalancer", {})
            .get("ingress", [])
        )
        return len(ingress_list) > 0
```

**Reglas:**

- Validar comportamiento observable, no código
- Retornar bool o levanta excepción con mensaje claro
- Documentar con docstring
- Reutilizar métodos existentes si es posible

## 5. Documentar el hallazgo

Crea `docs/semana-07/reto-01-ingress.md`:

```markdown
# Reto 01 — Ingress con selector roto

## Síntoma

El Ingress está en estado "pending" y no tiene una IP de carga balanceada asignada.

## Causa raíz

El Ingress tiene un selector que apunta a un Service que no existe. Los backends no pueden encontrar pods.

```bash
kubectl get ingress -n kcqa-semana07 my-ingress
# STATUS   HOSTS    ADDRESS   PORTS
# (blank)  *                   80

kubectl describe ingress my-ingress -n kcqa-semana07
# Warnings: No backends found
```

## Cómo verificarlo

Negativa (original roto):
```bash
pytest tests/features/semana_07_networking.feature:1 -v
# PASS: El Ingress no tiene IP
```

Positiva (corregido):
```bash
pytest tests/features/semana_07_networking.feature:2 -v
# PASS: El Ingress tiene IP
```

Mutante (reintroducir defecto):
```bash
pytest tests/features/semana_07_networking.feature:3 -v
# PASS: El test detecta el defecto nuevamente
```

## Lección

Un Ingress sin backends visibles es síntoma de:
1. Selector en el Ingress que no apunta a ningún Service
2. Service sin Endpoints (selector no apunta a pods)
3. Pods no existe o están en CrashLoopBackOff

Diagnosis: `kubectl describe ingress` → "No backends found"
```

## 6. Ejecutar y verificar

```bash
# Correr la semana completa
make test week=07

# O solo un archivo .feature
pytest tests/features/semana_07_networking.feature -v

# O un escenario específico
pytest tests/features/semana_07_networking.feature::Reto\ 01\ -\ Ingress\ con\ selector\ roto\ \(negativa\) -v
```

## 7. Registrar la corrida

Los logs se guardan automáticamente en:
```
evidencias/semana-07/<timestamp>/
├── semana-07.log
├── resultados.json
└── entorno.txt
```

## Checklist

- [ ] .feature creado y legible (sin jargón técnico)
- [ ] Negativa, positiva y mutante separadas
- [ ] Steps implementados y reutilizan oracle
- [ ] Oracle valida comportamiento real (no regex)
- [ ] Los tres casos pasan
- [ ] Hallazgo documentado con síntoma, causa, lección
- [ ] Commits limpios: "feat: añadir semana 07"

## Preguntas frecuentes

**P: ¿Qué pasa si el oracle está roto?**
R: Los tres casos fallarán de la misma forma. Verificar que el oracle llama a `kubectl` o la API correctamente. Ver `tests/oracle/k8s_oracle.py` para ejemplos.

**P: ¿Cómo debuggear un paso?**
R: Añadir `import pdb; pdb.set_trace()` en el step y correr pytest con `-s`:
```bash
pytest tests/features/semana_07_networking.feature -s -v
```

**P: ¿El mutante siempre pasa?**
R: No. Si el mutante pasa pero debería fallar, la prueba es ciega. Revisar el oracle: quizás no está validando correctamente.

**P: ¿Puedo reutilizar un oracle de otra semana?**
R: Sí. Los oráculos están en `tests/oracle/` y son generales (docker_oracle.py, k8s_oracle.py). Añadir métodos nuevos allá.

## Referencias

- Pytest-BDD: https://pytest-bdd.readthedocs.io/en/stable/
- Gherkin (Given-When-Then): https://cucumber.io/docs/gherkin/
- Kubernetes Python Client: https://github.com/kubernetes-client/python
- TDD y mutantes: docs/metodo/pruebas-negativa-positiva-mutante.md
