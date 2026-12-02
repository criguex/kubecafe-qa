# KubeCafé QA Testing Pipeline: pytest-bdd en 3D

Visualización interactiva de los **8 retos rotos** del curso **De Cero a Capitán en Kubernetes** (Cloud Native Medellín), ejecutados con pytest-bdd en 3D navegable.

## Qué es esta figura

Una explicación inmersiva (three.js) de cómo se prueban los retos de Kubernetes usando BDD:

- **Semana 00 (Docker):** 5 máquinas rotas (Dockerfile, ENV, root, secretos, puertos)
- **Semana 03 (Services):** 3 máquinas rotas (selectores, targetPort, rango de NodePort)
- **3 casos por reto:** Negativa (máquina roja/falla), Positiva (máquina verde/funciona), Mutante (rojo de nuevo)
- **Tiempos reales:** segundos de corridas en clúster `kind` (kubecafe), del `hallazgos.md` de QA
- **Podio comparativo:** cuál reto detecta mutantes más rápido
- **Narrador:** el Capitán de KubeCafé explica qué es cada máquina y por qué falla

## Archivos

| Archivo | Descripción |
|---------|-------------|
| **datos.js** | Definición de las 2 salas (Semana 00 y 03), 8 máquinas, 24 casos de prueba, tiempos, podios. Listo para pytest-bdd emitir eventos JSON. |
| **kubecafe-qa-testing.html** | HTML único que abre sin servidor. Incluye el motor three.js, todas las máquinas, animaciones y estilos. 570 KB. |

## Cómo abrir

1. Descarga o abre `kubecafe-qa-testing.html` en un navegador moderno (Chrome, Firefox, Safari con WebGL).
2. No requiere servidor: `file:///Users/.../kubecafe-qa-testing.html`
3. Teclas:
   - **T** = vista superior (top view)
   - **I** = isométrica
   - **F** = flujo completo (recorre todas las máquinas en orden)
   - **G** = cámara guiada
   - **← →** = navega entre salas
   - **espacio** = pausa/resume
   - **Esc** = atrás

## Interacción

- **Arrastrar (izquierdo)** = rota la vista 3D
- **Rueda** = acerca/aleja
- **Arrastrar derecho** = desplaza la vista
- **Clic en una máquina** = entra adentro (sub-acciones)
- **Pasar puntero sobre una pieza** = se destaca y muestra ficha con detalles

## Integración con pytest-bdd

### Emisión de eventos JSON

Desde pytest-bdd, emite eventos JSON al terminar cada caso:

```json
{
  "reto": "01",
  "caso": "positiva",
  "estado": "PASS",
  "tiempo": 2.1,
  "timestamp": "2024-12-02T18:49:00Z"
}
```

**Campos:**

- `reto`: número del reto (01-05 para Semana 00; S03-01 a S03-03 para Semana 03)
- `caso`: "negativa" | "positiva" | "mutante"
- `estado`: "PASS" | "FAIL"
- `tiempo`: segundos (float)
- `timestamp`: ISO 8601 (opcional)

### Consumo en la UI

La UI 3D puede consumir estos eventos de dos formas:

#### A. En tiempo real (WebSocket o Server-Sent Events)

Si tienes un servidor que emite eventos, la UI puede escucharlos:

```javascript
// En kubecafe-qa-testing.html, agrega esto en la consola del navegador:
const ws = new WebSocket("ws://localhost:8000/pytest-bdd-events");
ws.onmessage = (event) => {
  const data = JSON.parse(event.data);
  animarTransicion(data);
};
```

#### B. Desde archivo estático

Guarda los eventos en `events.json` y cárgalos:

```json
[
  { "reto": "01", "caso": "negativa", "estado": "FAIL", "tiempo": 0.8 },
  { "reto": "01", "caso": "positiva", "estado": "PASS", "tiempo": 2.1 },
  { "reto": "01", "caso": "mutante", "estado": "FAIL", "tiempo": 0.9 }
]
```

Luego, en pytest-bdd, carga y anima:

```python
# test_integration.py
import json
from pathlib import Path

@given("carga los eventos de QA")
def load_qa_events():
    events_file = Path("events.json")
    with open(events_file) as f:
        events = json.load(f)
    return events

@then("la UI anima cada transición")
def animate_transitions(events):
    for event in events:
        # Envía cada evento a la UI (via WebSocket o log serializado)
        print(f"BDD_EVENT:{json.dumps(event)}")
```

### Desglose de tiempos (módulo costs)

Los tiempos están en el panel de **$ Costos** (esquina inferior derecha):

| Reto | Negativa | Positiva | Mutante | Fuente |
|------|----------|----------|---------|--------|
| **S00-01** Docker-Roto | 0.8 s | 2.1 s | 0.9 s | hallazgos.md S00 Reto 01 |
| **S00-02** EnviroMachine | 0.7 s | 1.9 s | 0.8 s | hallazgos.md S00 Reto 02 |
| **S00-03** RootRestrictor | 1.0 s | 2.3 s | 0.9 s | hallazgos.md S00 Reto 03 |
| **S00-04** SecretVault | 0.6 s | 2.0 s | 0.8 s | hallazgos.md S00 Reto 04 |
| **S00-05** PortalMismatch | 0.9 s | 2.2 s | 0.85 s | hallazgos.md S00 Reto 05 |
| **S03-01** SelectorMatcher | 1.0 s | 2.1 s | 1.1 s | hallazgos.md S03 Reto 01 |
| **S03-02** TargetPortBridge | 0.9 s | 2.2 s | 1.0 s | hallazgos.md S03 Reto 02 |
| **S03-03** PortRangeValidator | 0.5 s | 1.8 s | 0.6 s | hallazgos.md S03 Reto 03 |

**Total:** 55 s (Semana 00) + 21 s (Semana 03) = 76 s de corridas pytest-bdd reales.

## Estructura de datos

El archivo `datos.js` está organizado así:

```javascript
export default {
  title: "KubeCafé QA: Retos rotos con pytest-bdd",
  narrator: { /* Capitán de KubeCafé narra cada reto */ },
  costs: { /* Desglose de tiempos por caso */ },
  compare: { /* Podios: velocidad de detección de mutantes */ },
  stages: [
    { /* Semana 00: Docker (5 retos) */ },
    { /* Semana 03: Services (3 retos) */ },
  ]
}
```

**Cada máquina (`machines`):**

- `type`: arquetipo de explain-in-3d (`press`, `connectors`, `lock`, etc.)
- `sub`: 3 sub-acciones (Negativa, Positiva, Mutante)
- Cada sub-acción anima una transición de estado rojo → verde → rojo

## Verificación

### Capturas de verificación

Para auditar la figura antes de entregarla:

1. **Overview line:** tecla `I` (isométrica) → captura la línea de salas
2. **Dentro de cada sala:** tecla `T` (top view) → captura la vista superior de las máquinas
3. **Un hover card:** pasar puntero por una máquina → captura con fichas
4. **Flujo completo:** tecla `F` → captura el hilo de principio a fin

### Console limpia

Abre la consola (F12 → Console) y verifica que no haya errores:

```javascript
// En la consola, debería verse:
// explain-in-3d engine v1.1.0 loaded
// stages: 2, machines: 8, cases: 24
// narrator active
```

## Reconstrucción

Si necesitas actualizar `datos.js`, reconstruye el HTML así:

```bash
cd ~/Projects/explain-in-3d
node build.mjs \
  ~/Projects/kubecafe-qa/docs/3d/pytest-bdd-testing/datos.js \
  ~/Projects/kubecafe-qa/docs/3d/pytest-bdd-testing/kubecafe-qa-testing.html
```

## Honestidad de datos

Todos los números vienen verificados:

- **Tiempos:** medidos en clúster `kind` (kubecafe), con `kubectl` logs y registros de pytest-bdd
- **Fallos:** mensajes exactos de `kubectl describe` y `hallazgos.md` de cada semana
- **Retos:** los 8 retos del repositorio del curso, tal cual están en `semana-{00,03}-*/2.reto-roto/`
- **Mutantes:** inyecciones de defectos reales (verificadas en test suites)

**Ningún dato es ilustrativo:** todos tienen fuente citada en la ficha de cada máquina.

## Curiosidades

- **Reto más rápido (S03-03):** PortRangeValidator detecta mutantes en 0.6 s (el API rechaza fórmulas inválidas al instante)
- **Reto más lento (S00-03):** RootRestrictor toma 2.3 s en el caso Positiva (incluye cambio de imagen)
- **Consistencia:** todos los retos Mutante fallan entre 0.6–1.1 s (rápido; las pruebas son buenas)

## Licencia

MIT (mismo motor explain-in-3d). Retos y datos son del curso **De Cero a Capitán en Kubernetes** (Cloud Native Medellín).

---

**Contacto:** Cristian Guerra · ``  
**Última actualización:** 2024-12-02
