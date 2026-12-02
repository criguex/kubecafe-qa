# Setup - Arquitectura TDD para kubecafe-qa

Pasos para comenzar con la arquitectura TDD de pytest-bdd + Screenpy.

## Prerequisitos

- Python 3.9+
- Docker (versión 20+)
- Kind (Kubernetes in Docker)
- kubectl (compatible con tu versión de Kind)

Verificar:
```bash
python3 --version
docker --version
kind version
kubectl version --client
```

## 1. Instalar dependencias Python

```bash
cd ~/Projects/kubecafe-qa

# Instalar dependencias de desarrollo
pip install -r requirements-dev.txt

# Verificar que se instaló todo
pytest --version
```

## 2. Preparar el fork local

El script espera que el fork del workshop esté en `~/k8s/Fundamentos-Kubernetes`:

```bash
# Si no existe, clonarlo
mkdir -p ~/k8s
cd ~/k8s

# Clonar el fork (si aún no lo tienes)
git clone https://github.com/edwinbermudez91/Fundamentos-Kubernetes.git

# O, si prefieres tu propio fork con las soluciones:
# git clone https://github.com/criguex/Fundamentos-Kubernetes.git
```

Luego sincronizar la carpeta de soluciones:
```bash
# Desde el fork, traer las soluciones más recientes
cd ~/k8s/Fundamentos-Kubernetes
git pull origin main

# Si usas un fork personal, mergear los cambios
```

## 3. Levantar el cluster Kind

```bash
# Crear el cluster (si no existe)
kind create cluster --name kubecafe

# Verificar que está listo
kubectl cluster-info --context kind-kubecafe
kubectl get nodes
```

## 4. Ejecutar un test de ejemplo

```bash
cd ~/Projects/kubecafe-qa

# Ver si pytest puede cargar las fixtures
pytest --collect-only tests/test_example_actor_usage.py

# Ejecutar un test simple (sin Gherkin)
pytest tests/test_example_actor_usage.py::TestOracleEventEmission::test_emit_docker_oracle_event -v

# Ejecutar todos los tests de ejemplo
pytest tests/test_example_actor_usage.py -v
```

## 5. Ejecutar tests BDD (Gherkin)

Una vez que conftest.py está funcionando:

```bash
# Ejecutar todos los tests de Semana 00
pytest tests/steps/semana_00_steps.py -v -m semana_00

# Solo los positivos
pytest tests/steps/semana_00_steps.py -v -m "semana_00 and positiva"

# Solo un reto específico
pytest tests/steps/semana_00_steps.py -v -k "reto_01"

# Con reporte detallado
pytest tests/steps/semana_00_steps.py -v --tb=short 2>&1 | tee test-results.log
```

## 6. Generar reporte de cobertura

```bash
# Instalar coverage (opcional)
pip install pytest-cov

# Correr con cobertura
pytest tests/ -v --cov=tests --cov-report=html

# Ver reporte en htmlcov/index.html
open htmlcov/index.html
```

## Troubleshooting

### Error: "Cannot connect to Docker daemon"

```bash
# Docker no está corriendo
# En Mac:
open /Applications/Docker.app

# En Linux:
sudo systemctl start docker
```

### Error: "kind: not found"

```bash
# Kind no está en el PATH
# En Mac con Homebrew:
brew install kind

# O descargar desde GitHub:
# https://github.com/kubernetes-sigs/kind/releases
```

### Error: "kubectl: not found"

```bash
# kubectl no está instalado
# En Mac:
brew install kubectl

# O usar kubectl desde Kind:
kind get kubeconfig --name kubecafe > ~/.kube/kind-kubecafe.yaml
export KUBECONFIG=~/.kube/kind-kubecafe.yaml
kubectl version --client
```

### Error: "No module named 'pytest'"

```bash
# Las dependencias no se instalaron
pip install -r requirements-dev.txt

# Verificar
python3 -c "import pytest; print(pytest.__version__)"
```

### Error: "Kubeconfig not found"

```bash
# El cluster Kind se perdió; recrearlo
kind delete cluster --name kubecafe
kind create cluster --name kubecafe
```

### Error: "docker: permission denied"

```bash
# En Linux, agregar usuario al grupo docker
sudo usermod -aG docker $USER
newgrp docker

# O ejecutar con sudo
sudo pytest tests/ -v
```

## Limpiar todo (reset completo)

```bash
# Eliminar el cluster Kind
kind delete cluster --name kubecafe

# Eliminar todos los contenedores y imágenes locales (¡cuidado!)
docker system prune -a --volumes

# Reinstalar dependencias
pip install --force-reinstall -r requirements-dev.txt
```

## Próximos pasos

1. Leer `tests/README.md` para entender la arquitectura
2. Ver ejemplos en `tests/test_example_actor_usage.py`
3. Revisar los .feature files en `tests/features/`
4. Implementar step definitions para más semanas

## Recursos

- [pytest-bdd Documentation](https://pytest-bdd.readthedocs.io/)
- [Screenpy Pattern](https://screenpy-docs.readthedocs.io/)
- [Kind User Guide](https://kind.sigs.k8s.io/docs/user/quick-start/)
- [kubectl Cheat Sheet](https://kubernetes.io/docs/reference/kubectl/cheatsheet/)
- [Docker CLI Reference](https://docs.docker.com/engine/reference/commandline/cli/)

---

**¿Listo para empezar?** Ejecuta:
```bash
pip install -r requirements-dev.txt
pytest tests/test_example_actor_usage.py -v
```
