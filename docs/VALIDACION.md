# Integración: Validador Oficial + Pytest-BDD

## Propósito

Este sistema compara dos enfoques de validación del curso "De Cero a Capitán en Kubernetes":

1. **Validador Oficial** (`qa/semana-NN/run.sh`)
   - Script bash que el instructor usó originalmente
   - Reproduce exactamente los retos del fork oficial
   - Exit code 0 = todos los retos pasan

2. **Pytest-BDD Suite** (`tests/features/semana_NN.feature` + `tests/steps/`)
   - Suite moderna en Python
   - Usa Screenpy (Abilities, Tasks, Questions)
   - Oráculos verifican estado real del cluster

**Resultado: Matriz de Trazabilidad**
```
Reto → Validador Oficial → Pytest-BDD → Oráculo → Resultado
```

## Estructura

### Archivos de Integración

```
scripts/
  run-with-validator.sh          # Orquestador principal (500+ líneas)

tests/
  conftest.py                     # Fixtures, Abilities
  steps/
    semana_00_steps.py           # Steps para Docker (semana 00)
    semanas_01_06_steps.py       # Steps para Kubernetes (semanas 01-06)
  features/
    semana_00_docker.feature     # Escenarios Docker
    semana_01_pods.feature       # Escenarios Pods
    semana_02_deployments.feature
    ... (semana 03-06)

evidencias/
  <YYYYMMDD-HHMMSS>/
    validacion.json              # Resultados estructurados
    matriz-trazabilidad.txt      # Matriz legible
    logs/
      validador-semana-00.log
      pytest-semana-00.log
      junit-semana-00.xml
      validator-exitcode-00
      pytest-exitcode-00
```

## Uso

### 1. Validar Todas las Semanas

```bash
# Opción A: Script directo
bash scripts/run-with-validator.sh

# Opción B: Makefile
make validate

# Opción C: Makefile (con más output)
make audit
```

### 2. Validar una Semana Específica

```bash
bash scripts/run-with-validator.sh --semana 00
bash scripts/run-with-validator.sh --semana 02
```

### 3. Usar Fork Personalizado

```bash
bash scripts/run-with-validator.sh --fork ~/mi-fork
```

### 4. Ayuda

```bash
bash scripts/run-with-validator.sh --help
```

## Salida

### Consola (stdout/stderr)

```
[INFO] ════════════════════════════════════════════════════════════
[INFO] Integración: Validador Oficial + Pytest-BDD
[INFO] ════════════════════════════════════════════════════════════

[✓] Fork OK: ~/k8s/Fundamentos-Kubernetes
[INFO] Inicializando cluster Kind: kubecafe-validator
[✓] Cluster Kind creado/reutilizado

[INFO] Esperando a que el cluster esté listo...
[✓] Cluster está listo

[INFO] ═══ SEMANA 00 ═══
[INFO] Ejecutando validador oficial para semana 00...
[✓] Validador semana 00: EXITCODE 0
[INFO] Ejecutando pytest-bdd para semana 00...
[✓] Pytest semana 00: EXITCODE 0

[INFO] ═══ SEMANA 01 ═══
...

╔════════════════════════════════════════════════════════════════════════════════╗
║                     MATRIZ DE TRAZABILIDAD (Validación)                        ║
╚════════════════════════════════════════════════════════════════════════════════╝

SEMANA-00
  Validador oficial:  exitcode=0
  Pytest-BDD:         exitcode=0
  Coincidencia:       ✓

SEMANA-01
  Validador oficial:  exitcode=0
  Pytest-BDD:         exitcode=0
  Coincidencia:       ✓

SEMANA-02
  Validador oficial:  exitcode=1
  Pytest-BDD:         exitcode=1
  Coincidencia:       ✓

[✓] COMPLETADO: Integración validador + pytest-bdd
```

### Archivos de Evidencia

#### `evidencias/<timestamp>/validacion.json`

```json
{
  "timestamp": "2026-12-02T19:30:45-05:00",
  "cluster_name": "kubecafe-validator",
  "fork": "~/k8s/Fundamentos-Kubernetes",
  "kubeconfig": "~/.kube/kind-kubecafe-validator.yaml",
  "evidence_root": "~/Projects/kubecafe-qa/evidencias/20261202-193045",
  "semanas": {
    "00": {
      "validador": {"exitcode": 0},
      "pytest": {"exitcode": 0},
      "match": true
    },
    "01": {
      "validador": {"exitcode": 0},
      "pytest": {"exitcode": 0},
      "match": true
    },
    "02": {
      "validador": {"exitcode": 0},
      "pytest": {"exitcode": 0},
      "match": true
    }
  },
  "logs_dir": "~/Projects/kubecafe-qa/evidencias/20261202-193045/logs"
}
```

#### `evidencias/<timestamp>/logs/`

```
validador-semana-00.log       # Output del script oficial
pytest-semana-00.log         # Output de pytest-bdd
junit-semana-00.xml          # Reporte JUnit
validator-exitcode-00        # Exit code (0 o 1)
pytest-exitcode-00           # Exit code (0 o 1)
semana-00-results.json       # Comparación directa
```

## Matriz de Trazabilidad: Símbolos

| Símbolo | Significado | Acción |
|---------|-----------|--------|
| **✓** | Coincidencia perfecta | Todo OK, suite confiable |
| **✗** | Discrepancia | Investigar diferencia |
| **?** | Dato faltante | Re-ejecutar validación |
| **⚠** | Pendiente análisis | Revisar logs |

## Interpretación de Resultados

### Caso 1: Validador=0, Pytest=0 (✓ IDEAL)

```
Significado: Ambos dicen que todo está OK
Conclusión:  Suite confiable para esta semana
Acción:      Publicar como válida
```

### Caso 2: Validador=1, Pytest=1 (✓ DETECCIÓN)

```
Significado: Ambos detectan el problema
Conclusión:  Suite confiable, mantiene criterio del validador
Acción:      Usar en CI/CD
```

### Caso 3: Validador=0, Pytest=1 (✗ FALSO POSITIVO)

```
Significado: Pytest falla pero el validador oficial dice que está OK
Conclusión:  Bug en pytest-bdd
Acción:      
  1. Revisar logs en evidencias/logs/pytest-semana-NN.log
  2. Revisar junit-semana-NN.xml para test específico
  3. Ajustar step_defs en tests/steps/
  4. Re-ejecutar
```

### Caso 4: Validador=1, Pytest=0 (✗ FALSO NEGATIVO)

```
Significado: Pytest pasa pero el validador oficial falla
Conclusión:  Pytest es menos estricto, bug en validador
Acción:
  1. Revisar logs en evidencias/logs/validador-semana-NN.log
  2. Revisar oráculo del validador
  3. Considerar que pytest puede ser más moderno
  4. Documentar en comentario
```

## Cómo Debuggear Discrepancias

### 1. Leer los Logs

```bash
cd evidencias/<timestamp>/logs

# Ver qué falló en el validador
cat validador-semana-02.log | grep -i error

# Ver qué falló en pytest
cat pytest-semana-02.log | tail -50

# Ver detalles JUnit
cat junit-semana-02.xml | grep -A5 "failure"
```

### 2. Re-ejecutar Manualmente

```bash
# Validador oficial
export FORK=~/k8s/Fundamentos-Kubernetes
bash qa/semana-02/run.sh

# Pytest solo
export KUBECONFIG=~/.kube/kind-kubecafe.yaml
python -m pytest tests/features/semana_02*.feature -v --tb=long
```

### 3. Verificar Estado del Cluster

```bash
# ¿Cluster está vivo?
kubectl cluster-info

# ¿Hay residuos de ejecuciones anteriores?
kubectl get namespaces
docker ps -a | grep kcqa-
docker images | grep kcqa-

# Limpiar si es necesario
docker rm -f $(docker ps -aq --filter name=kcqa-)
docker rmi -f $(docker images -q kcqa-*)
```

## Integración en CI/CD

### GitHub Actions

```yaml
name: Validación QA

on: [push, pull_request]

jobs:
  validate:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Setup Kind
        uses: helm/kind-action@v1
      
      - name: Install Python deps
        run: pip install -r requirements.txt
      
      - name: Run validation
        run: bash scripts/run-with-validator.sh
      
      - name: Upload evidencias
        if: always()
        uses: actions/upload-artifact@v3
        with:
          name: validacion-evidencias
          path: evidencias/*/
```

### Local (Pre-commit)

```bash
#!/bin/bash
# .git/hooks/pre-commit

bash scripts/run-with-validator.sh
if [ $? -ne 0 ]; then
    echo "✗ Validación falló"
    exit 1
fi
```

## Requisitos

### Sistema

- **OS**: Linux, macOS, WSL2
- **Recursos**: 8GB RAM, 10GB disco
- **Red**: Acceso a registros (docker pull)

### Herramientas

```bash
# Verificar instalación
kind version
kubectl version --client
docker version
pytest --version
python --version
```

### Variables de Entorno (Optional)

```bash
# Custom fork
export FORK=~/mi-fork-personalizado

# Custom Kind config
export KIND_CONFIG=~/.kube/kind-custom.yaml

# Skip image pulls
export PULL_IMAGES=0
```

## Reutilización en Proyectos

### Copiar Script

```bash
# En tu proyecto QA
cp scripts/run-with-validator.sh ../otro-proyecto/

# Adaptar rutas
sed -i 's|PROJECT_ROOT=.*|PROJECT_ROOT=/path/to/tu-proyecto|' \
  ../otro-proyecto/scripts/run-with-validator.sh
```

### Extender con Semanas Nuevas

Cuando agregues semana-07 al curso:

1. **Crear script oficial**:
   ```bash
   mkdir -p qa/semana-07
   cp qa/semana-06/run.sh qa/semana-07/run.sh
   # Editar para semana-07
   ```

2. **Crear archivos feature + steps**:
   ```bash
   touch tests/features/semana_07_*.feature
   # Escribir escenarios
   ```

3. **El script automáticamente incluirá semana-07** (loop 0-6 → 0-7)

## Troubleshooting

### "Fork no encontrado"

```bash
export FORK=~/k8s/Fundamentos-Kubernetes
bash scripts/run-with-validator.sh
```

### "Cluster no está listo"

```bash
# Verificar kind
kind get clusters

# Limpiar cluster viejo
kind delete cluster --name kubecafe-validator

# Re-ejecutar
bash scripts/run-with-validator.sh
```

### "Pytest no encuentra features"

```bash
# Verificar que existan
ls tests/features/semana_*.feature

# Si faltan, crearlas copiando de semana-00
cp tests/features/semana_00_docker.feature \
   tests/features/semana_01_pods.feature
```

### "Docker sin permisos"

```bash
# Agregar usuario al grupo docker (macOS: no necesario)
sudo usermod -aG docker $USER

# O usar sudo (menos recomendado)
sudo bash scripts/run-with-validator.sh
```

## Referencias

- Validador oficial: `qa/semana-NN/run.sh`
- Oráculos: `tests/oracle/k8s_oracle.py`
- Screenpy pattern: `tests/conftest.py` (Abilities, Tasks, Questions)
- Documentación pytest-bdd: https://pytest-bdd.readthedocs.io/

---

**Última actualización**: 2026-12-02
**Autor**: Cristian Guerra (CDD + Pytest Integration)
