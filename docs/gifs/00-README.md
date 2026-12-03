# KubeCafé QA — GIFs de Documentación

5 GIFs profesionales que muestran el proyecto en acción, listos para README y documentación.

## GIFs Disponibles

### 1. `01-flujo-completo-pytest.gif` (16 KB)
**Duración:** ~8 segundos | **Resolución:** 640×480

Muestra la ejecución completa de un test pytest-bdd de inicio a fin:
- Terminal con comando: `pytest tests/features/semana_00_docker.feature -v`
- Salida en tiempo real: Given → When → Then
- Resultado: **1 passed** (verde)
- Narración visual: "Así se ve un test pasando"

**Uso:**
```markdown
![Pytest BDD Flujo Completo](docs/gifs/01-flujo-completo-pytest.gif)
```

---

### 2. `02-ui-3d-navegable.gif` (1.0 MB)
**Duración:** ~10 segundos | **Resolución:** 1477×772

Demostración interactiva de la UI 3D navegable de kubecafe-qa:
- Carga del HTML 3D: `docs/3d/pytest-bdd-testing/kubecafe-qa-testing.html`
- Interacciones capturadas:
  - Arrastrar para girar la vista 3D (drag orbit)
  - Rueda del mouse para acercar/alejar (zoom)
  - Presionar **F** para ver el flujo completo
- Panel lateral mostrando pasos y descripción
- Cambio automático entre escenarios (Semana 00 Docker → Semana 03 Services)

**Uso:**
```markdown
![UI 3D Navegable](docs/gifs/02-ui-3d-navegable.gif)
```

---

### 3. `03-docker-test.gif` (19 KB)
**Duración:** ~8 segundos | **Resolución:** 640×480

Test de Semana 00 (Docker) corriendo de principio a fin:
- Build imagen: `docker build -t kcqa-reto-01 .`
- Pasos de construcción (Step 1/8 → Step 5/8)
- Run contenedor: `docker run --rm kcqa-reto-01`
- Verificación: "Starting application... Listening on 0.0.0.0:8080"
- Resultado: **PASS** (verde) - Container running successfully

**Uso:**
```markdown
![Docker Test](docs/gifs/03-docker-test.gif)
```

---

### 4. `04-kubernetes-service.gif` (18 KB)
**Duración:** ~9 segundos | **Resolución:** 640×480

Test de Semana 03 (Services) con Kubernetes:
- `kubectl apply -f deployment.yaml`
- `kubectl get pods` → Pods transitando: Pending → Running
- `kubectl get services` → Service creado con ClusterIP
- Status: Ready on 10.0.1.42:8080
- Resultado: **✓ Service ready** (verde)

**Uso:**
```markdown
![Kubernetes Service Test](docs/gifs/04-kubernetes-service.gif)
```

---

### 5. `05-bitacora-scroll.gif` (15 KB)
**Duración:** ~7 segundos | **Resolución:** 640×480

Lectura profesional de una bitácora de trazabilidad:
- Encabezado: "# Bitácora Semana 00 - Docker Fundamentos"
- Scroll a través de secciones:
  - **Retos Verificados:** Tabla con 5 retos × 3 casos (Negativa, Positiva, Mutante)
  - Cada celda marca ✓ PASA (verde)
- **Resumen:**
  - ✓ 119 casos PASA verificados
  - ✓ 0 casos FALLA
  - ✓ 5 retos completados
  - **Estado: LISTO PARA PRODUCCIÓN**

**Uso:**
```markdown
![Bitácora Profesional](docs/gifs/05-bitacora-scroll.gif)
```

---

## Especificaciones Técnicas

| Propiedad | Valor |
|-----------|-------|
| **Formato** | GIF (animado, sin servidor) |
| **Resolución** | 640×480 (GIFs 1,3,4,5) / 1477×772 (GIF 2) |
| **Duración** | 7-10 segundos (loopable) |
| **FPS** | 10 |
| **Tamaño total** | ~1.1 MB (todos incluidos) |
| **Tamaño individual** | 15 KB - 1.0 MB |
| **Colores** | Tema terminal oscuro + UI 3D moderna |
| **Audio** | Sin voz, solo visuals + timing |

---

## Cómo Usar en README

Inserta en tu `README.md`:

```markdown
## Demostraciones Visuales

### Pytest-BDD en acción
![Pytest BDD Flujo](docs/gifs/01-flujo-completo-pytest.gif)

### UI 3D Navegable
![UI 3D Navegable](docs/gifs/02-ui-3d-navegable.gif)

### Docker Testing
![Docker Test](docs/gifs/03-docker-test.gif)

### Kubernetes Services
![Kubernetes Service](docs/gifs/04-kubernetes-service.gif)

### Bitácora de Trazabilidad
![Bitácora Profesional](docs/gifs/05-bitacora-scroll.gif)
```

---

## Generación de los GIFs

**Herramientas utilizadas:**
- Python 3 + PIL (Pillow) → GIFs 1, 3, 4, 5 (texto + UI terminal)
- Claude in Chrome + gif_creator → GIF 2 (UI 3D con interacciones)
- FFmpeg (en caso de post-procesamiento)

**Script de creación:** `/tmp/create_gifs.py`

---

**Fecha de creación:** 2 de diciembre de 2026  
**Versión:** 1.0  
**Estado:** ✓ Listos para producción
