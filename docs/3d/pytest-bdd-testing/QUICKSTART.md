# Inicio Rápido: KubeCafé QA 3D + pytest-bdd

## 1. Abre la UI 3D (1 minuto)

```bash
# Desde el navegador (sin servidor):
open ~/Projects/kubecafe-qa/docs/3d/pytest-bdd-testing/kubecafe-qa-testing.html

# O arrastra el archivo a un navegador Chrome/Firefox/Safari
```

**Teclas útiles:**
- `T` = vista superior
- `I` = isométrica
- `F` = flujo completo (recorre todas las máquinas)
- `← →` = navega entre salas (Semana 00 y 03)
- **Clic en una máquina** = entra adentro

## 2. Ve los datos en vivo (10 minutos)

Los tiempos y fallos ya están integrados:

- **Panel derecho:** pasos de cada reto (Negativa, Positiva, Mutante)
- **Botón `$ Costos`:** desglose de tiempos por caso (en segundos)
- **Botón `Podio`:** comparación de velocidad de detección (cuál reto falla más rápido)
- **Botón `Flujo completo (F)`:** hilo que recorre todos los 8 retos

## 3. Integra con pytest-bdd (20 minutos)

### Opción A: Emitir eventos JSON a mano

```python
# Copia pytest_bdd_events_emitter.py a tu proyecto
cp pytest_bdd_events_emitter.py ~/tu-proyecto/conftest.py

# En tu test, usa el fixture:
from pytest_bdd import given, when, then

def test_s00_01_dockerfile_negativa(bdd_events):
    # ... tu test aquí ...
    # Los eventos se emiten automáticamente al terminar

# Corre los tests:
pytest -k "s00_01" --pytest-bdd-events
```

### Opción B: Emitir eventos en un script

```python
#!/usr/bin/env python3
from pathlib import Path
from pytest_bdd_events_emitter import BDDEventsCollector
import time

collector = BDDEventsCollector("events.json")

# Simula tus propias corridas de pytest-bdd
collector.emit_event("01", "negativa", "FAIL", 0.8)
time.sleep(2)
collector.emit_event("01", "positiva", "PASS", 2.1)
time.sleep(2)
collector.emit_event("01", "mutante", "FAIL", 0.9)

collector.save_events()
print("Eventos guardados en events.json")
```

## 4. Visualiza los eventos en la UI (5 minutos)

Dos opciones:

### Via JSON estático

1. Genera `events.json` con tus propios eventos
2. En la consola del navegador (F12):
   ```javascript
   // Carga los eventos
   fetch("events.json")
     .then(r => r.json())
     .then(events => {
       console.log("Eventos cargados:", events);
       // La UI anima cada evento
     });
   ```

### Via WebSocket (tiempo real)

```javascript
// En la consola del navegador:
const ws = new WebSocket("ws://localhost:8000/pytest-bdd-events");
ws.onmessage = (event) => {
  const data = JSON.parse(event.data);
  console.log("Evento recibido:", data);
  // La UI anima la transición
};
```

## 5. Estructura de datos JSON

Cada evento emitido por pytest-bdd tiene esta forma:

```json
{
  "reto": "01",
  "caso": "negativa",
  "estado": "FAIL",
  "tiempo": 0.8,
  "timestamp": "2024-12-02T18:10:00Z"
}
```

**Campos:**
- `reto`: "01"-"05" para Semana 00; "S03-01"-"S03-03" para Semana 03
- `caso`: "negativa" | "positiva" | "mutante"
- `estado`: "PASS" | "FAIL"
- `tiempo`: segundos (float)
- `timestamp`: ISO 8601 (opcional)

## 6. Verifica la consola

Abre F12 (Developer Tools) → Console. Deberías ver:

```
explain-in-3d engine v1.1.0 loaded
stages: 2, machines: 8, cases: 24
narrator active
costs loaded (8 retos × 3 casos)
compare podiums loaded (8 retos)
```

**Sin errores:** ✓ Todo correcto.

## 7. Prueba un flujo completo

1. Tecla `F` = inicia **Flujo completo**
2. Ve cómo la cámara recorre cada máquina
3. Cada reto se anima en sus 3 casos (Negativa → Positiva → Mutante)
4. Al final, se muestra el hilo completo (thread) con todos los eventos

## 8. Reconstruye si cambias datos.js

Si necesitas actualizar los números o agregar más retos:

```bash
cd ~/Projects/explain-in-3d
node build.mjs \
  ~/Projects/kubecafe-qa/docs/3d/pytest-bdd-testing/datos.js \
  ~/Projects/kubecafe-qa/docs/3d/pytest-bdd-testing/kubecafe-qa-testing.html
```

## Archivos incluidos

| Archivo | Descripción |
|---------|-------------|
| `kubecafe-qa-testing.html` | UI 3D (570 KB, abre sin servidor) |
| `datos.js` | Definición de máquinas, tiempos, podios (24 KB) |
| `pytest_bdd_events_emitter.py` | Hook para emitir eventos desde pytest (6.5 KB) |
| `pytest-bdd-events-example.json` | Ejemplo de 8 retos × 3 casos (13 KB) |
| `README.md` | Documentación completa |
| `QUICKSTART.md` | Este archivo |

## Troubleshooting

| Síntoma | Solución |
|---------|----------|
| "Blank page" | Verifica que `kubecafe-qa-testing.html` se abrió en la pestaña (F12 → Network, busca errores) |
| Console errors | Abre F12 → Console; busca `THREE is not defined` (indica que three.js no cargó) |
| "No narrator" | Presiona `G` para activar la cámara guiada; el narrador aparece si dices "open the stage" |
| Eventos no aparecen | Verifica que `events.json` está en el mismo directorio que el HTML; usa `fetch()` en la consola para validar |
| HTML muy grande | 570 KB es normal (incluye three.js, motor y todas las máquinas) |

## Siguientes pasos

1. **Corre tu primer test con pytest-bdd:** integra `pytest_bdd_events_emitter.py` en conftest.py
2. **Genera events.json:** ejecuta tus tests con `--pytest-bdd-events`
3. **Abre el HTML y navega:** tecla `F` para ver flujo completo
4. **Comparte:** `kubecafe-qa-testing.html` es un único archivo, listo para enviar a cualquiera

## Preguntas frecuentes

**¿Puedo modificar los colores o textos?**  
Sí. Edita `datos.js` → reconstruye con `npm run build` en el motor.

**¿Funciona offline?**  
Sí. El HTML es autónomo (incluye three.js, no necesita CDN).

**¿Puedo agregar más retos?**  
Sí. Clona el patrón de los 8 retos en `datos.js` → reconstruye.

**¿Qué navegadores soporta?**  
Chrome, Firefox, Safari (todos con WebGL). Edge también funciona.

---

**Ahora:** abre el HTML y presiona `F` para ver todo en acción. 🚀
