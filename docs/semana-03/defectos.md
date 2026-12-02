# Defectos — Semana 03 (Services, CoreDNS y Gateway API) — criguex

Formato basado en el estilo de `restful-booker-quality-suite` (severidad/prioridad, esperado,
obtenido, impacto, reproducción). Solo se listan aquí defectos reales del curso o del validador
automático; los fallos sembrados a propósito dentro de `2.reto-roto/` NO cuentan como defecto.

## KCQA-001 — El validador oficial del reto 04 (semana-03) aprueba un `parentRef` a un Gateway
inexistente si su nombre contiene la subcadena `"kubecafe-gateway"`

- **Severidad:** Media (falso positivo de calificación: el bot puede dar por resuelto un reto que
  en el clúster real sigue roto).
- **Prioridad:** Media (no bloquea el curso, pero infla la confianza del estudiante y del
  ranking de `ASISTENTES.md` con una solución que no funciona).
- **Componente:** `scripts/generar-asistentes.js`, `CHALLENGE_VALIDATORS['semana-03'][3]` (reto
  `04-httproute-parentref-roto`), específicamente la condición `/kubecafe-gateway/.test(code)`.
- **Por qué es defecto:** la expresión regular `/kubecafe-gateway/` hace una coincidencia de
  **subcadena sin anclar** (no usa `^$` ni límites de palabra alrededor del nombre completo del
  Gateway). Cualquier `parentRefs.name` que simplemente *contenga* el texto `kubecafe-gateway`
  —aunque sea un Gateway totalmente distinto y que no existe en el clúster— satisface la regla,
  sin que el validador compruebe que ese nombre sea exactamente `kubecafe-gateway` (el único
  Gateway real instalado, ver `1.ejemplos/04-gateway-api-httproute.yaml`).
- **Esperado:** el validador debería aprobar el reto 04 únicamente cuando `parentRefs[].name` sea
  **exactamente** `kubecafe-gateway` (por ejemplo con una regex anclada como
  `/^\s*-?\s*name:\s*kubecafe-gateway\s*$/m`, o parseando el YAML en vez de usar regex sobre texto
  plano).
- **Obtenido:** con `parentRefs: [{name: "kubecafe-gateway-otro-inexistente"}]` y
  `backendRefs: [{name: cocina-svc, port: 80}]`, `CHALLENGE_VALIDATORS['semana-03'][3].validate(...)`
  devuelve `true` (reto "resuelto"), aunque ese Gateway no exista en ningún namespace del
  clúster.
- **Impacto:** un estudiante podría "resolver" el reto 04 ante el bot (ganar los +10 XP y pasar
  `verificar-reto.sh`) con un archivo que, aplicado de verdad contra un clúster con Cilium
  Gateway API, deja el `HTTPRoute` sin ningún `parentRef` resuelto
  (`status.parents` vacío, exactamente el mismo síntoma del defecto original, solo con otro
  nombre de Gateway inexistente). El validador no detecta esta variante del mismo fallo.
- **Reproducción:**
  1. Prueba offline contra el validador (sin tocar el clúster), guardada en
     `evidencias/semana-03/20261202-141345/99-hallazgo-validador-gateway-substring/prueba-offline-validador.sh`:
     construye un `HTTPRoute` con `parentRefs[0].name: kubecafe-gateway-otro-inexistente` y
     `backendRefs[0].port: 80`, lo pasa a
     `CHALLENGE_VALIDATORS['semana-03'].find(v => v.id === '04').validate(files)` y el resultado
     es `true`.
  2. Prueba en vivo contra el clúster (misma carpeta, `reproduccion-live.sh`): con el Gateway real
     `kubecafe-gateway` y el backend `cocina-svc` ya desplegados (idéntico al caso positivo del
     reto 04), se aplica ese mismo `HTTPRoute` "gameado" y
     `kubectl get httproute kubecafe-api-route -o jsonpath='{.status.parents}'` devuelve **vacío**
     (ningún `parentRef` resuelto) — es decir, en el clúster real el reto SIGUE roto, aunque el
     bot lo calificaría como resuelto.
  3. Nodos/Cilium sanos antes y después de la reproducción (no hubo que degradar el clúster para
     reproducir esto).
- **Nota:** este mismo patrón de regex sin anclar aparece también en los validadores 01 y 02
  (`/app:\s*kubecafe-barra/`, `/targetPort:\s*80\b/`), pero ahí el riesgo de falso positivo es
  mucho menor porque esas cadenas ya son prácticamente el valor completo del campo (no hay un
  "casi igual pero distinto" tan natural como con el nombre de un Gateway). Se deja como
  observación, no como un segundo defecto, porque no se logró construir un archivo
  razonable que pase esos dos validadores sin arreglar el fallo real.

Sin otros defectos nuevos detectados en el contenido de la semana-03 (README, YAML de
`1.ejemplos/` y `2.reto-roto/`, `.yamllint.yml`) ni en `verificar-reto.sh` / `test-validadores.js`:
los 4 retos se comportan en el clúster exactamente como describen sus comentarios y el README de
`2.reto-roto/`, y el smoke test oficial (`node scripts/test-validadores.js`) sigue confirmando que
los 4 archivos ORIGINALES rotos no pasan sus propios validadores.
