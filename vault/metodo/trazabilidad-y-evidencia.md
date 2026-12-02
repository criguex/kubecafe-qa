# Trazabilidad y evidencia

Vuelve a [[Home]]. Relacionado: [[pruebas-negativa-positiva-mutante]], [[oraculo-funcional]], [[LINEAMIENTOS]] (punto 4).

## La idea

Todo deja rastro. Cada corrida de prueba guarda, con fecha exacta, el comando que se corrió y lo que salió — para que cualquiera pueda reproducirla o auditarla después, sin tener que confiar en un resumen.

## Qué queda guardado por cada corrida

Cada ejecución de `qa/semana-XX/run.sh` escribe en `evidencias/semana-XX/<timestamp>/` (formato `YYYYMMDD-HHMMSS`):

- `entorno.txt` — versión de `kubectl`/`docker`/`helm`, estado de los nodos del clúster.
- Una carpeta por reto, con los logs de `negativa`, `positiva` (y `positiva-live`/`positiva-install` cuando aplica) y `mutante`.
- `_resultados.ndjson` — un documento JSON por línea, uno por cada caso corrido, con: reto, caso, `req_id`, comando exacto, esperado, obtenido y estado (`PASA`/`FALLA`/`INFO`).
- La salida del validador oficial del curso (`validador-oficial.log`, `evaluateUserProgress.log`, `test-validadores.log`).

## La matriz REQ → caso → evidencia

A partir del `_resultados.ndjson` de cada corrida se genera una matriz de trazabilidad legible en Markdown (`docs/semana-XX/matriz-trazabilidad.md`), con columnas: `REQ-ID`, reto, caso, tipo, comando, esperado, obtenido, ruta de evidencia, estado.

### Ejemplo real (semana 00, generado por `qa/semana-00/run.sh`)

| REQ-ID | Reto | Caso | Comando | Esperado | Obtenido | Evidencia | Estado |
|---|---|---|---|---|---|---|---|
| REQ-02 | 02-variable-entorno-faltante | negativa | `docker run -d -p 18002:8080 kcqa-02-orig (sin -e); curl` | NO CUMPLE | NO CUMPLE (http=000) | `evidencias/semana-00/20261202-105738/02-variable-entorno-faltante/run-original.log` | PASA |
| REQ-02 | 02-variable-entorno-faltante | positiva | `docker run -d -p 18002:8080 kcqa-02-fix (sin -e); curl` | CUMPLE | CUMPLE (http=200) | `.../run-corregido.log` | PASA |
| REQ-02 | 02-variable-entorno-faltante | mutante | comentar `ENV APP_SECRET_TOKEN` en copia temporal; build+run; curl | NO CUMPLE (mutante MUERTO) | NO CUMPLE (http=000) | `.../mutante.log` | PASA |
| N/A (hallazgo QA sobre el bot) | 02-variable-entorno-faltante | hallazgo-validador-oficial | copiar el Dockerfile original sobre una copia descartable, correr `evaluateUserProgress` | se esperaría NO CUMPLE | CONFIRMADO: el bot marca "resuelto" aun con el Dockerfile 100% roto | `.../quirk-validador-oficial.log` | INFO |

Una fila `negativa` en PASA significa que la prueba detectó correctamente el bug del original. Una fila `mutante` en PASA significa que el mutante quedó MUERTO (detectado). Una fila en FALLA es una alarma real — en todas las corridas registradas de este proyecto no hubo ninguna.

## Reglas de higiene de la evidencia

- **Prefijos aislados:** todo lo que crea un arnés usa un prefijo propio (`kcqa-` en Docker, namespaces `kcqa-s0X-...` en Kubernetes) y se limpia al inicio y al final. Nunca toca el clúster real del curso ni contenedores de otros proyectos en la misma máquina.
- **Idempotencia:** cada arnés se puede correr varias veces seguidas y debe dar el mismo resultado (ver la cabecera de `qa/semana-00/run.sh`).
- **Contexto explícito:** tras el incidente de la semana 04 (otro proceso cambió el `current-context` compartido de `~/.kube/config`), todas las llamadas a `kubectl` fijan `--context` explícito — ver [[semana-04]].
- **Carpetas descartables para probar al validador:** cualquier prueba que necesite engañar al bot del curso (para confirmar un defecto) se hace en una carpeta fuera de la solución real, y se borra de inmediato tras verificar — nunca queda mezclada con el entregable.

## Dónde vive cada pieza

- Arnés: `qa/semana-XX/run.sh` (uno por semana) y `qa/validador/` (mutantes, oráculos, smoke test contra el bot).
- Utilidades de mutación: `bin/mutate_line.py`, `bin/mutate_service_selector.py`.
- Evidencia cruda: `evidencias/semana-XX/<timestamp>/` y `evidencias/validador/`.
- Matrices legibles: `docs/semana-XX/matriz-trazabilidad.md`.
