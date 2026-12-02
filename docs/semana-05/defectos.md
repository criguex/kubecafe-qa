# Defectos — Semana 05 (Operación, Límites y Seguridad)

Solo se documentan aquí defectos o inconsistencias reales del curso o del validador oficial (`scripts/generar-asistentes.js`), no los fallos sembrados a propósito en los 4 retos (esos están en `hallazgos.md`).

---

## KCQA-S05-01 — El validador del reto 01 rechaza una corrección válida (`path: /index.html`)

- **Severidad:** Baja (no bloquea el curso; el camino "oficial" `path: /` sí funciona y sí es aceptado).
- **Prioridad:** Baja.
- **Componente:** `scripts/generar-asistentes.js`, `CHALLENGE_VALIDATORS['semana-05'][0]` (reto 01, `liveness-probe-ruta-rota`).

**Por qué es un defecto:** el enunciado del propio curso (ver nota de la coordinación de este frente) acepta como corrección válida que el `livenessProbe.httpGet.path` apunte a cualquier ruta real que nginx sirva con 200, citando explícitamente `/` o `/index.html` como alternativas equivalentes. Sin embargo, la regex del validador (`/path:\s*\/\s*$/m`) solo acepta una línea que sea exactamente `path: /` (con espacio en blanco opcional y fin de línea inmediatamente después del `/`). Una solución tan válida y funcional como `path: /index.html` queda marcada como no resuelta por el bot, pese a que el Pod resultante quedaría igual de `Ready` y estable.

**Esperado:** el validador debería aceptar cualquier `path` que no sea `/ruta-inexistente-999` y que corresponda a una ruta real servida por nginx (por ejemplo, validar solo que `path` no contenga `ruta-inexistente-999` y que exista un `livenessProbe` con `httpGet`, en vez de exigir el valor literal `/`).

**Obtenido (reproducción real, ejecutada en `~/k8s/fk-s05` sobre el código real del validador):**
```js
const { CHALLENGE_VALIDATORS } = require('./scripts/generar-asistentes.js');
const v01 = CHALLENGE_VALIDATORS['semana-05'].find(c => c.id === '01');
v01.validate([{ relPath: '01-liveness-probe-ruta-rota.yaml', content: '...path: /...' }]);          // true
v01.validate([{ relPath: '01-liveness-probe-ruta-rota.yaml', content: '...path: /index.html...' }]); // false
```
Salida real obtenida: `Variante A (path: /) -> true` / `Variante B (path: /index.html) -> false`. Además se confirmó en el clúster `kind-kubecafe2` (namespace `kcqa2-s05-defcheck`, borrado al terminar) que un `nginx:alpine` sin configuración adicional responde `HTTP/1.1 200 OK` en `GET /index.html`, es decir, la variante B es una corrección comportamentalmente correcta que el validador rechaza.

**Impacto:** un estudiante que arregle el reto de forma igualmente correcta pero usando `/index.html` (o cualquier otra ruta real distinta de `/`) no recibe los `+10 XP` del reto 01 pese a que su Pod está sano; tendría que adivinar que el validador exige literalmente `/`.

**Reproducción:** ejecutar el snippet de arriba con `node` desde la raíz de `~/k8s/fk-s05` (requiere el `require('./scripts/generar-asistentes.js')`), o copiar la solución de criguex a una carpeta de prueba cambiando `path: /` por `path: /index.html` y correr `bash scripts/verificar-reto.sh criguex semana-05`.

---

## KCQA-S05-02 — La pista del reto 04 describe un "RoleBinding mal enlazado" que en realidad está bien enlazado desde el original

- **Severidad:** Muy baja (cosmético/documentación; no afecta la calificación ni el comportamiento).
- **Prioridad:** Baja.
- **Componente:** `semana-05-operacion-seguridad/2.reto-roto/README.md` (fila del reto 04) y el comentario-pista dentro de `04-rbac-permisos-insuficientes.yaml`.

**Por qué es un defecto:** el título del reto y su pista dicen literalmente "RBAC con permisos insuficientes **y RoleBinding mal enlazado**", sugiriendo dos fallos independientes. La inspección línea por línea del YAML original muestra que el `RoleBinding auditor-pods-binding` ya tenía `subjects[0].kind: ServiceAccount`, `subjects[0].name: auditor-reto-04` y `roleRef.name: auditor-pods-role` correctamente enlazados desde el inicio; el único fallo real está en las reglas (`resources`/`verbs`) del `Role`.

**Esperado:** la descripción del reto debería mencionar un solo fallo (las reglas del `Role`), o el YAML debería incluir también un `RoleBinding` genuinamente mal enlazado (por ejemplo, un `subjects[0].name` que no coincida con el `ServiceAccount`) para que la pista sea precisa.

**Obtenido:** `04-rbac-permisos-insuficientes.yaml` original, bloque `RoleBinding` (líneas 26-39 del archivo): `subjects` y `roleRef` ya apuntan correctamente a `auditor-reto-04` y `auditor-pods-role`; solo `rules` del `Role` (`resources: ["configmaps"]`, `verbs: ["create"]`) estaba mal.

**Impacto:** puede hacer que un estudiante pierda tiempo buscando un segundo fallo en el `RoleBinding` que no existe, aunque no bloquea la resolución del reto ni la calificación del bot.

**Reproducción:** leer `semana-05-operacion-seguridad/2.reto-roto/04-rbac-permisos-insuficientes.yaml` (líneas 26-39) y comparar `subjects`/`roleRef` del `RoleBinding` contra `metadata.name` del `ServiceAccount` y del `Role`: coinciden exactamente.
