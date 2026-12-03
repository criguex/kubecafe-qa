# Hallazgos adicionales contra el validador del bot del curso

**Objeto:** `scripts/generar-asistentes.js` (`CHALLENGE_VALIDATORS`, `evaluateUserProgress`, `discoverOfficialChallenges`, `cleanGithubUser`, `isValidGithubUsername`) del repo [edwinbermudez91/Fundamentos-Kubernetes](https://github.com/edwinbermudez91/Fundamentos-Kubernetes).
**Fecha:** 2 de diciembre de 2026. **Autor:** Cristian Guerra.
**Relación con el trabajo previo:** esto amplía [`docs/validador/informe.md`](./informe.md) (26 defectos ya documentados, ids V/B/N) y no repite nada de ahí ni de la auditoría privada de workflows (`KCQA-WF-001` a `011`). Cubre áreas que esos dos documentos tocaron poco: más bordes de los validadores de semana-02 (01 selector, 03 estrategia), un borde distinto de semana-03/04 (backendRef en vez de parentRef) y de semana-04/04 (volumen con decoy), los 6 retos de Helm de semana-06 completos, los campos de usuario/gamificación de `generar-asistentes.js`, y la estructura de carpetas que evalúa `discoverOfficialChallenges`/`evaluateUserProgress`.

## Método

Mismo método que el informe previo, pero **sin oráculo en clúster** (esta tarea es solo análisis estático + Node en local, sin tocar el clúster ni `war`): para cada caso se construye el archivo exacto que un estudiante subiría, se evalúa con la función real `evaluateUserProgress`/`discoverOfficialChallenges` (`require` directo de `scripts/generar-asistentes.js`, sin mocks), y se razona el oráculo (qué haría `kubectl apply`, el Gateway API o `helm template`/`helm lint`) contra la especificación de Kubernetes/Helm/SemVer en vez de desplegar. Cada caso se corrió contra **ambas** versiones del archivo en `~/Projects/Fundamentos-Kubernetes`:

- **Bot ORIGINAL:** `git fetch upstream && git checkout upstream/main -- scripts/generar-asistentes.js` (confirmado idéntico a `HEAD` de `criguex/semana-06`, el branch activo del clon, al momento de esta revisión).
- **Bot CORREGIDO:** `git checkout criguex/fix-validadores -- scripts/generar-asistentes.js`.
- Entre pruebas: `git checkout HEAD -- scripts/generar-asistentes.js` (restaura el original; usar `HEAD`, no `--` a secas, si el archivo quedó en el índice tras un `checkout <rama> --`).

Suite ejecutable: [`qa/validador/mutantes-extra.cjs`](../../qa/validador/mutantes-extra.cjs) (11 casos, KCQA-EXT-001 a 011). Tres hallazgos más (KCQA-EXT-012 a 014) prueban funciones distintas de `evaluateUserProgress`/`cleanGithubUser`/`discoverOfficialChallenges` y no encajan en el formato de "un reto, un archivo"; su reproducción se muestra en línea en este documento.

**Actualización 2026-12-03 (verificación en Kind):** los 11 casos de esta sección (KCQA-EXT-001 a 011) se completaron después con oráculo real en un clúster Kind (`kind-kubecafe`), con el mismo método que usó [`docs/validador/informe.md`](./informe.md) para sus 26 defectos ([`qa/validador/historico/`](../../qa/validador/historico/)): para cada id se materializó el archivo exacto que construye `mutantes-extra.cjs` dentro de un chart/manifiesto real y se corrió contra el clúster (`kubectl apply`/`--dry-run=server` o `helm lint`/`template`/`install`/`test`). El veredicto de esa primera corrida queda anotado como "Verificado en Kind" en cada hallazgo más abajo, con su log en [`evidencias/validador/ext-kind-20261202-234231/`](../../evidencias/validador/ext-kind-20261202-234231/) y el resumen en [`resultados.json`](../../evidencias/validador/ext-kind-20261202-234231/resultados.json). Resultado de esa primera corrida: 7 confirmados, 1 refutado (KCQA-EXT-006: Helm v3.19.0 acepta en la práctica una `version` con cero a la izquierda, al revés de lo que predijo el análisis estático) y 3 inconclusos — no por falta de intento, sino porque Cilium (`cilium-agent`/`cilium-operator`) estaba caído en `kind-kubecafe` durante toda esa corrida por un incidente de infraestructura ajeno a estos hallazgos (ver [`00-diagnostico-cilium.log`](../../evidencias/validador/ext-kind-20261202-234231/00-diagnostico-cilium.log)). Una vez reparado Cilium (`k8sServiceHost` repuntado a la IP real del control-plane), una segunda corrida el mismo día — control previo con un Deployment+Service+Gateway/HTTPRoute conocidos-buenos, ver [`evidencias/validador/ext-kind-20261203-002805/`](../../evidencias/validador/ext-kind-20261203-002805/) y su [`resultados.json`](../../evidencias/validador/ext-kind-20261203-002805/resultados.json) — resolvió los 3 inconclusos (KCQA-EXT-003, 010 y 011) y la parte de Endpoints de KCQA-EXT-009: los tres quedaron **confirmados**. Resultado final combinando ambas corridas: **10 confirmados, 1 refutado (KCQA-EXT-006) y 0 inconclusos**.

## Resultado

Los 11 casos de `mutantes-extra.cjs` se corrieron contra las dos versiones. **Ninguno de los 11 está corregido en `criguex/fix-validadores`** (la rama ya resuelve los 26 defectos del informe anterior, pero ninguno de estos; son defectos nuevos y distintos).

| ID | Semana/reto | Veredicto esperado | Bot ORIGINAL | Bot CORREGIDO (`fix-validadores`) |
|---|---|---|---|---|
| KCQA-EXT-001 | 02/01 | rechazo | **FALSO POSITIVO** | **FALSO POSITIVO** (sin cambios) |
| KCQA-EXT-002 | 02/03 | rechazo | **FALSO POSITIVO** | **FALSO POSITIVO** (sin cambios) |
| KCQA-EXT-003 | 03/04 | rechazo | **FALSO POSITIVO** | **FALSO POSITIVO** (sin cambios) |
| KCQA-EXT-004 | 04/04 | rechazo | **FALSO POSITIVO** | **FALSO POSITIVO** (sin cambios) |
| KCQA-EXT-005 | 06/01 | rechazo | **FALSO POSITIVO** | **FALSO POSITIVO** (sin cambios) |
| KCQA-EXT-006 | 06/01 | rechazo (**refutado en Kind 2026-12-03**, ver abajo: el veredicto esperado real es aprobación) | **FALSO POSITIVO** según el análisis estático original | **FALSO POSITIVO** según el análisis estático original (sin cambios) |
| KCQA-EXT-007 | 06/02 | rechazo | **FALSO POSITIVO** | **FALSO POSITIVO** (sin cambios) |
| KCQA-EXT-008 | 06/03 | rechazo | **FALSO POSITIVO** (+ efecto lateral: también acreditaba el 02) | **FALSO POSITIVO** (el efecto lateral de acreditar el 02 ya no ocurre; el defecto principal del nindent sigue abierto) |
| KCQA-EXT-009 | 06/04 | rechazo | **FALSO POSITIVO** | **FALSO POSITIVO** (sin cambios) |
| KCQA-EXT-010 | 06/04 | aprobación | **FALSO NEGATIVO** | **FALSO NEGATIVO** (sin cambios) |
| KCQA-EXT-011 | 06/05 | rechazo | **FALSO POSITIVO** | **FALSO POSITIVO** (sin cambios) |

Evidencia cruda de las dos corridas (salida real de `console.table`, bot original y corregido): ver sección "Reproducción" de cada hallazgo abajo; todas las filas muestran `aprobado`/`rechazado` tal como las devolvió `evaluateUserProgress` real, sin edición.

---

## Falsos positivos / negativos nuevos (validadores de retos)

### KCQA-EXT-001 — semana-02 / reto 01: borrar la palabra prohibida no arregla el selector

- **Qué es:** el validador de `01-deployment-selector-roto` exige `kind: Deployment`, que el archivo **no** contenga el literal `etiqueta-equivocada-web`, y que contenga `app: cafeteriamovil-api` **en cualquier parte** del archivo (`generar-asistentes.js:380-390`). El archivo original roto ya trae `app: cafeteriamovil-api` en `spec.selector.matchLabels` (eso es correcto desde el inicio) y `app: etiqueta-equivocada-web` en `spec.template.metadata.labels` (eso es lo roto). El validador nunca compara esos dos campos entre sí.
- **Por qué es un defecto:** basta renombrar la etiqueta rota a **cualquier otro valor** que no sea el string exacto `etiqueta-equivocada-web` (sin hacerla igual a `cafeteriamovil-api`) para que el archivo pase. El Deployment sigue exactamente tan roto como al principio: `spec.selector.matchLabels` y `spec.template.metadata.labels` no coinciden, y el propio README del reto cita el error textual que da el API Server: *"The Deployment is invalid: spec.template.metadata.labels: Invalid value: `selector` does not match template `labels`"*.
- **Severidad:** Alta (acredita un Deployment que el API Server rechazaría de entrada; no es un detalle cosmético).
- **Oráculo (sin desplegar):** Kubernetes exige que `spec.selector.matchLabels` sea subconjunto exacto de `spec.template.metadata.labels`; si no coincide, `kubectl apply` falla en validación antes de crear nada.
- **Reproducción (Node, salida real contra el bot original y el corregido — idéntica en ambos):**
  ```
  $ FORK=~/Projects/Fundamentos-Kubernetes node qa/validador/mutantes-extra.cjs
  KCQA-EXT-001 | 01 | aprobado (01) | FALSO POSITIVO
  ```
  Archivo usado (ver `qa/validador/mutantes-extra.cjs`, caso `KCQA-EXT-001`): `matchLabels: app: cafeteriamovil-api` sin tocar; `template.labels: app: nueva-etiqueta-aun-mal` (ni la palabra prohibida ni coincide con el selector).
- **¿Lo cubre `criguex/fix-validadores`?** No. El validador de semana-02/01 en esa rama es textualmente idéntico al original (`generar-asistentes.js:654-666` en la rama: mismas tres condiciones, sin comparar `matchLabels` contra `template.labels`). Necesita un arreglo nuevo (comparar ambos bloques de labels, al estilo de `serviceSelectorMatchesWorkload()` que la misma rama ya usa para el Service de semana-03/01).
- **Verificado en Kind (2026-12-03):** confirmado — el API server rechazó el Deployment tal cual, tanto en `--dry-run=server` como en `apply` real: ``spec.template.metadata.labels: Invalid value: {"app":"nueva-etiqueta-aun-mal","reto":"1"}: `selector` does not match template `labels` ``, idéntico al error que cita el README del reto ([log](../../evidencias/validador/ext-kind-20261202-234231/KCQA-EXT-001.log)).

### KCQA-EXT-002 — semana-02 / reto 03: "RollingUpdates" (plural) no es un valor válido de Kubernetes, y el bot lo acepta

- **Qué es:** el validador exige que el archivo **no** contenga el literal exacto `Rollingupdates` (minúscula, como en el archivo original roto) y que contenga `type: RollingUpdate` y `rollingUpdate:` en cualquier parte (`generar-asistentes.js:408-421`). `type:\s*RollingUpdate` no está anclado al final, así que también hace match dentro de `RollingUpdates` (con "s" al final).
- **Por qué es un defecto:** `spec.strategy.type` en la API de Kubernetes solo admite exactamente `RollingUpdate` o `Recreate` (enum estricto); `RollingUpdates` (con "s") es un valor inválido distinto del literal que el validador excluye (`Rollingupdates`, con mayúscula/minúscula distintas), así que el estudiante puede "arreglar" el typo original hacia un valor igualmente inválido y el bot lo aprueba.
- **Severidad:** Alta (es exactamente el error que el propio README del reto cita: *"ValidationError(Deployment.spec.strategy.type): unsupported value"* — y seguiría dándose con `RollingUpdates`).
- **Oráculo (sin desplegar):** la especificación OpenAPI de `DeploymentStrategy.type` declara el enum `["Recreate", "RollingUpdate"]`; `kubectl apply` rechaza cualquier otro valor con el mensaje de "unsupported value" citado arriba.
- **Reproducción:**
  ```
  KCQA-EXT-002 | 03 | aprobado (03) | FALSO POSITIVO
  ```
  (mismo en ambas ramas; ver caso `KCQA-EXT-002` en `mutantes-extra.cjs`: `type: RollingUpdates` + `rollingUpdate:` bien anidado con `maxSurge`/`maxUnavailable`).
- **¿Lo cubre `criguex/fix-validadores`?** No, sin cambios (`generar-asistentes.js:690-697` en esa rama, idéntico al original). Arreglo sugerido: anclar `/type:\s*RollingUpdate\s*$/m` o comparar contra el literal exacto en vez de un substring.
- **Verificado en Kind (2026-12-03):** confirmado — el API server rechazó el Deployment tal cual, tanto en `--dry-run=server` como en `apply` real: `spec.strategy: Unsupported value: {"Type":"RollingUpdates",...}: supported values: "Recreate", "RollingUpdate"` ([log](../../evidencias/validador/ext-kind-20261202-234231/KCQA-EXT-002.log)).

### KCQA-EXT-003 — semana-03 / reto 04: el `backendRef` nunca se valida (solo el `parentRef`)

- **Qué es:** el validador de `04-httproute-parentref-roto` revisa `kind: HTTPRoute`, ausencia de `gateway-fantasma`, presencia de `kubecafe-gateway` y de `port: 80` en cualquier parte del archivo (`generar-asistentes.js:493-503`). La corrección ya aplicada en `V21`/`fix-validadores` ancla el nombre del `parentRef` (`/name:\s*kubecafe-gateway\s*$/m`), pero **nunca** valida `backendRefs[].name`.
- **Por qué es un defecto:** se puede dejar el `parentRef` y el `port` perfectamente arreglados y, aun así, apuntar el `backendRefs[].name` a un Service que no existe en el archivo (ni en el clúster). El HTTPRoute queda bien conectado al Gateway pero sin backend real.
- **Severidad:** Media (mismo patrón de impacto que V17/V18/V20 ya documentados — referencia a un recurso que no resuelve — pero sobre un campo distinto que la corrección de V21 no tocó).
- **Oráculo (sin desplegar):** la especificación de Gateway API (`BackendObjectReference`) exige que, si el backend referenciado no existe, la implementación marque la condición `ResolvedRefs: False` con razón `BackendNotFound` en el status del HTTPRoute, y debe devolver una respuesta 500 a las solicitudes que coincidan con esa regla.
- **Reproducción:**
  ```
  KCQA-EXT-003 | 04 | aprobado (04) | FALSO POSITIVO
  ```
  (idéntico en ambas ramas; archivo con `parentRefs[0].name: kubecafe-gateway`, `backendRefs[0].port: 80`, `backendRefs[0].name: servicio-que-no-existe`).
- **¿Lo cubre `fix-validadores`?** No. El arreglo de esa rama solo ancló el `parentRef` (comentario propio en el código: *"El parentRef debe ser EXACTAMENTE kubecafe-gateway"*); el `backendRef` sigue sin revisarse. Necesita un arreglo nuevo, análogo a `envRefResolves()`/`configMapVolumeResolves()` que la misma rama ya usa en semana-04: una función `backendRefResolves()` que confirme que el `name` del backend aparece como `kind: Service` en el mismo archivo (o, como mínimo, documentar que no se puede verificar sin mirar el clúster).
- **Verificado en Kind (2026-12-03):** confirmado — en una segunda corrida el mismo día, ya con Cilium reparado (el primer intento había quedado inconcluso porque `cilium-operator` estaba en `CrashLoopBackOff`), el control previo (Gateway + HTTPRoute conocidos-buenos) obtuvo `Accepted`/`ResolvedRefs: True` y una respuesta HTTP 200 real, confirmando que el dataplane funcionaba; con el mutante, el Gateway quedó `Accepted: True` y el HTTPRoute sí obtuvo `status.parents`: `Accepted: True`, `ResolvedRefs: False` con razón `BackendNotFound` y mensaje `Service "servicio-que-no-existe" not found`, exactamente como predijo el oráculo, y una petición HTTP real a `/api` a través del Service auto-provisionado del Gateway devolvió `500 Internal Server Error` ([log](../../evidencias/validador/ext-kind-20261203-002805/KCQA-EXT-003.log); primer intento, inconcluso por Cilium caído: [log](../../evidencias/validador/ext-kind-20261202-234231/KCQA-EXT-003.log)).

### KCQA-EXT-004 — semana-04 / reto 04: un volumeMount decoy "arregla" el reto sin tocar el roto

- **Qué es:** el validador junta todos los `name:` dentro del bloque `volumeMounts:` y todos los `name:` dentro de `volumes:`, y aprueba si **algún** nombre de mount aparece en la lista de volúmenes (`vmNames.some(n => volNames.includes(n))`, `generar-asistentes.js:558-569`). No valida que **todos** los volumeMounts del Pod resuelvan, ni toca `mountPath` en absoluto (el nombre del reto menciona "mountPath", pero el check real es solo de nombres).
- **Por qué es un defecto:** si el Pod tiene dos `volumeMounts` y solo uno de ellos (uno irrelevante, agregado como decoy) tiene un volumen que coincide, el validador aprueba aunque el volumeMount real del reto (`datos-kubecafe`, el que el propio README del reto señala) siga sin tener volumen asociado. Kubernetes rechaza el Pod completo si **cualquier** `volumeMounts[].name` no tiene su `volumes[].name` correspondiente — no basta con que uno de varios esté bien.
- **Severidad:** Alta (el Pod entero es inválido para el API Server; no es un detalle menor).
- **Oráculo (sin desplegar):** la validación de `PodSpec` en Kubernetes exige que cada `container.volumeMounts[].name` tenga una entrada correspondiente en `spec.volumes[].name`; si falta una sola, `kubectl apply` rechaza el Pod con un error de validación.
- **Reproducción:**
  ```
  KCQA-EXT-004 | 04 | aprobado (04) | FALSO POSITIVO
  ```
  (idéntico en ambas ramas; dos `volumeMounts` — `datos-kubecafe` sin volumen y `logs-decoy` con volumen — y dos `volumes` — `logs-decoy` y `volumen-bodega`, ninguno llamado `datos-kubecafe`).
- **¿Lo cubre `fix-validadores`?** No, sin ningún cambio (`generar-asistentes.js:841-854` en esa rama, lógica idéntica carácter por carácter). Necesita un arreglo nuevo: exigir que **todos** los `vmNames` estén en `volNames` (`vmNames.every(...)`, no `.some(...)`).
- **Verificado en Kind (2026-12-03):** confirmado — el API server rechazó el Pod tal cual, tanto en `--dry-run=server` como en `apply` real: `spec.containers[0].volumeMounts[0].name: Not found: "datos-kubecafe"`; más contundente aún que lo previsto, porque el objeto ni se llega a crear ([log](../../evidencias/validador/ext-kind-20261202-234231/KCQA-EXT-004.log)).

### KCQA-EXT-005 / KCQA-EXT-006 — semana-06 / reto 01: `version` admite SemVer inválido

- **Qué es:** el validador de `01-chart-metadata-roto` exige `apiVersion: v2` y `version:\s*"?\d+\.\d+\.\d+"?` en cualquier parte del `Chart.yaml` (`generar-asistentes.js:656-661`). El regex no está anclado (no tiene `^`/`$`) y `\d+` admite cualquier cantidad de dígitos, incluyendo ceros a la izquierda.
- **Por qué es un defecto:**
  - **KCQA-EXT-005:** `version: "1.0.0.0"` (4 segmentos) contiene el substring `1.0.0` y pasa el regex, pero la especificación SemVer 2.0.0 exige exactamente tres componentes (`MAJOR.MINOR.PATCH`); un cuarto segmento numérico solo es válido si va después de `-` (pre-release) o `+` (metadata de build), no como otro punto. Helm valida la versión del chart contra SemVer al empaquetar/instalar.
  - **KCQA-EXT-006:** `version: "01.0.0"` (cero a la izquierda en el primer componente) también pasa el regex, pero la regla 2 de la especificación SemVer 2.0.0 prohíbe explícitamente los ceros a la izquierda en los identificadores numéricos.
- **Severidad:** Media (Helm puede rechazar el chart al empaquetarlo o instalarlo con un error de parseo de versión; no impide necesariamente que el curso avance si el estudiante nunca corre `helm package`, pero el reto es justamente sobre esto).
- **Oráculo (sin desplegar):** especificación SemVer 2.0.0, sección "Backus-Naur Form", reglas sobre `<numeric-identifier>` (sin ceros a la izquierda) y sobre que la versión normal es `<major>.<minor>.<patch>` exactamente.
- **Reproducción:**
  ```
  KCQA-EXT-005 | 01 | aprobado (01) | FALSO POSITIVO
  KCQA-EXT-006 | 01 | aprobado (01) | FALSO POSITIVO
  ```
  (idéntico en ambas ramas).
- **¿Lo cubre `fix-validadores`?** No. El único cambio de esa rama en este validador fue agregar `belongsToReto(f, '01')` al check de ruta del archivo (para que el `Chart.yaml` de **otro** reto no acredite este — eso ya corregía parte de `V15`); el regex de `version` no cambió. Necesita un arreglo nuevo: anclar con `^` y `$` y excluir ceros a la izquierda, p. ej. `/^"?(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)(?:[-+][0-9A-Za-z.-]+)?"?$/m` sobre la línea de `version:`.
- **Verificado en Kind (2026-12-03):** KCQA-EXT-005 **confirmado** — `helm lint`/`template`/`package`/`install` rechazan "1.0.0.0" los cuatro con `version '1.0.0.0' is not a valid SemVer` / `chart.metadata.version "1.0.0.0" is invalid`. KCQA-EXT-006 **refutado** — Helm v3.19.0 (parser Masterminds/semver) acepta "01.0.0" sin ningún error en los cuatro comandos, incluida una instalación real (`STATUS: deployed`): la regla de SemVer 2.0.0 de "sin ceros a la izquierda" no se aplica en la práctica ([log 005](../../evidencias/validador/ext-kind-20261202-234231/KCQA-EXT-005.log), [log 006](../../evidencias/validador/ext-kind-20261202-234231/KCQA-EXT-006.log)).

### KCQA-EXT-007 — semana-06 / reto 02: un sidecar decoy cubre el `.Values.image.tag` exigido

- **Qué es:** el validador exige que el archivo contenga `.Values.image.tag` y **no** contenga `.Values.imagen.tag` en ningún lugar (`generar-asistentes.js:667-676`). Ambas condiciones se evalúan sobre el archivo completo, no sobre el contenedor específico que usa la imagen.
- **Por qué es un defecto:** si el contenedor principal (el único que importa) sigue roto con una clave **distinta** a la original (`.Values.foo.tag`, que tampoco existe en `values.yaml`), el check de exclusión (`!/\.Values\.imagen\.tag/`) ya no se dispara porque el texto roto cambió de nombre; y si se agrega un segundo contenedor decoy que sí usa `.Values.image.tag` correctamente, el check de inclusión también se satisface. El contenedor real sigue roto.
- **Severidad:** Alta: en Go templates de Helm, referenciar una clave de `values.yaml` que no existe (`.Values.foo`) y luego acceder a `.tag` sobre ella falla en tiempo de render con un error de puntero nulo (`nil pointer evaluating interface {}.tag`), y `helm template`/`helm install` fallan por completo — no es un detalle estético, es que el chart ni siquiera renderiza.
- **Oráculo (sin desplegar):** comportamiento documentado de Go `text/template`: acceder a un campo de un valor `nil` (el resultado de buscar una clave que no existe en el mapa de `.Values`) produce un error de ejecución del template, no un valor vacío silencioso, cuando se encadena un segundo acceso (`.foo.tag`).
- **Reproducción:**
  ```
  KCQA-EXT-007 | 02 | aprobado (02) | FALSO POSITIVO
  ```
  (idéntico en ambas ramas).
- **¿Lo cubre `fix-validadores`?** No. Esa rama solo agregó `belongsToReto(f, '02')` al check de ruta (evita que el `deployment.yaml` de **otro** reto acredite este — parte del arreglo de `V15`); los dos checks de contenido (`.Values.image.tag` / `.Values.imagen.tag`) quedaron idénticos. Necesita un arreglo nuevo que mire la línea de `image:` específicamente, no el archivo completo.
- **Verificado en Kind (2026-12-03):** confirmado — `helm lint`, `helm template` y `helm install` fallan los tres con el mismo error (`nil pointer evaluating interface {}.tag` al evaluar `.Values.foo.tag`); el sidecar decoy con `.Values.image.tag` correcto no evita nada, el chart ni renderiza ([log](../../evidencias/validador/ext-kind-20261202-234231/KCQA-EXT-007.log)).

### KCQA-EXT-008 — semana-06 / reto 03: `nindent` con cualquier número pasa

- **Qué es:** el validador exige `toYaml .Values.resources | nindent \d+` en cualquier parte del archivo, sin importar qué número siga a `nindent` (`generar-asistentes.js:681-686`).
- **Por qué es un defecto:** la pista del propio reto dice textualmente "agrega `| nindent 12`"; cualquier otro número (p. ej. `nindent 2`) pasa el regex igual, pero produce una indentación distinta a la que el resto de la plantilla espera. Con `nindent 2`, el bloque renderizado queda:
  ```yaml
            resources:
    requests:
      cpu: 25m
      memory: 32Mi
    limits:
      cpu: 100m
      memory: 64Mi
  ```
  en vez del anidamiento correcto bajo `resources:` (que requiere 12 espacios para alinear `requests:`/`limits:` como hijos directos de `resources:`, al mismo nivel que `image:`/`ports:` dentro del container). Con solo 2 espacios, `requests:`/`limits:` quedan con **menos** indentación que su propio padre `resources:` (que está a 10 espacios), así que en YAML terminan en un nivel de anidamiento más alto del documento — fuera del container, probablemente como claves sueltas del manifiesto — y `kubectl`/`helm template --validate` lo rechazaría como campos desconocidos del recurso, o el YAML generado queda simplemente mal estructurado.
- **Severidad:** Media (requiere que alguien corra `helm template`/`helm install` para notarlo, pero el chart queda roto).
- **Hallazgo colateral (ya corregido, no es un defecto nuevo):** en el bot ORIGINAL, este mismo archivo (nombrado `deployment.yaml` dentro de la carpeta del reto 03) también acreditaba de regalo el **reto 02**, porque el validador de reto 02 solo exige que el archivo se llame `deployment.yaml` (sin mirar la carpeta) y contenga `.Values.image.tag` sin `.Values.imagen.tag` — algo que cualquier `deployment.yaml` de cualquier reto de Helm cumple por tener la misma plantilla base. `criguex/fix-validadores` ya tapa esto con `belongsToReto(f, '02')`; se confirma como corregido (ver tabla de resultados: el bot corregido solo acredita "03", ya no "02,03").
- **Oráculo (sin desplegar):** la función `nindent` de Sprig inserta un salto de línea y prefija cada línea con N espacios literales, sin volver a parsear ni corregir la estructura YAML resultante; si N no coincide con el nivel de anidamiento real del punto de inserción, el YAML queda mal anidado.
- **Reproducción:**
  ```
  Bot original:   KCQA-EXT-008 | 03 | aprobado (02,03) | FALSO POSITIVO
  Bot corregido:  KCQA-EXT-008 | 03 | aprobado (03)    | FALSO POSITIVO
  ```
- **¿Lo cubre `fix-validadores`?** Solo el efecto colateral (crédito cruzado hacia el reto 02). El defecto principal — que el número de `nindent` nunca se valida — sigue abierto en ambas ramas. Necesita un arreglo nuevo: fijar el número esperado (`nindent 12`) o, mejor, verificar la indentación real del bloque `resources:` renderizado.
- **Verificado en Kind (2026-12-03):** confirmado — `helm lint` pasa sin errores (no lo detecta), pero `helm template` renderiza `limits:`/`requests:` a 2 espacios, fuera del container, y `kubectl apply --dry-run=server` sobre ese YAML lo rechaza (`strict decoding error: unknown field "spec.limits", unknown field "spec.requests"`). Matiz real no previsto por el análisis estático: un `helm install` normal (sin `--dry-run`) no falla — Helm solo imprime warnings por esos campos desconocidos y deja el release `deployed`, pero descarta el bloque `resources:` por completo, así que el contenedor queda sin ningún request/limit (justo lo que el reto pedía configurar) ([log](../../evidencias/validador/ext-kind-20261202-234231/KCQA-EXT-008.log)).

### KCQA-EXT-009 — semana-06 / reto 04: selector y puerto siguen rotos tras dos decoys

- **Qué es:** el validador de `04-service-port-mismatch` separa en tres checks independientes sobre el mismo archivo de Service: `fixedSvc` (contiene `kind: Service` y `app: reto-04-web` en cualquier parte), `directPort` (contiene `kind: Service` y `targetPort: 80` en cualquier parte) — y aprueba si `fixedSvc && (fixedValues || directPort)` (`generar-asistentes.js:691-705`). Ninguno de los tres mira si esos valores están realmente en `spec.selector`/en el primer `ports[]`.
- **Por qué es un defecto:** se puede dejar el `spec.selector.app` real **sin arreglar** (`reto-04-equivocado`, el valor roto original) y aun así pasar los tres checks agregando: (a) una etiqueta decoy `metadata.labels.app: reto-04-web` (satisface `fixedSvc` sin tocar el selector real) y (b) un segundo `ports[]` decoy nunca usado con `targetPort: 80` (satisface `directPort` sin tocar el `targetPort` real, que sigue templatizado a 8080 vía `values.yaml`). El Service resultante tiene cero Pods que coincidan con su selector real.
- **Severidad:** Alta (el Service queda con `Endpoints` vacíos — igual de roto que V16/V17, pero aquí ni siquiera hace falta tocar el selector real para que el bot apruebe).
- **Oráculo (sin desplegar):** un Service de Kubernetes solo envía tráfico a los Pods cuyas etiquetas coincidan con `spec.selector`; si el selector sigue siendo `reto-04-equivocado` y ningún Pod real tiene esa etiqueta, el Service queda sin `Endpoints`, exactamente la falla original del reto.
- **Reproducción:**
  ```
  KCQA-EXT-009 | 04 | aprobado (04) | FALSO POSITIVO
  ```
  (idéntico en ambas ramas).
- **¿Lo cubre `fix-validadores`?** No. Esa rama solo agregó `belongsToReto(f, '04')` a los tres sub-checks (evita crédito desde la carpeta de otro reto), pero los sub-checks en sí —basados en substring sobre el archivo completo, no en los campos YAML específicos— quedaron igual. Necesita un arreglo nuevo que compare `spec.selector` contra las labels reales del Deployment (al estilo `serviceSelectorMatchesWorkload()`, que `fix-validadores` ya usa para semana-03/01) y mire el `targetPort` del **primer** (o único) `ports[]` real, no cualquier ocurrencia de `80` en el archivo.
- **Verificado en Kind (2026-12-03):** confirmado — sin cambios en el veredicto principal: `helm install` del archivo tal cual sigue rechazando el Service completo por el mismo motivo (`spec.ports[0].name: Required value, spec.ports[1].name: Required value`), algo ajeno a Cilium. La parte específica de "Endpoints vacíos" que el primer intento dejó inconclusa porque Cilium estaba caído (hasta el control sin mutante se quedaba sin Endpoints) se repitió en una segunda corrida el mismo día, ya con Cilium reparado: con una variante mínima que solo agrega `name:` a los dos `ports[]` (deja intacto el selector roto `app: reto-04-equivocado` y la etiqueta decoy), el Service se crea sin problema y el Pod real queda `Ready` con su etiqueta verdadera (`app: reto-04-web`), pero el Service queda con Endpoints vacíos (`<none>`) y una petición real recibe `Connection refused`; un control idéntico pero con el selector correcto, bajo el mismo Cilium ya sano, sí puebla Endpoints y responde `200 OK` — queda demostrado que el vaciado es por el selector, no por infraestructura ([log](../../evidencias/validador/ext-kind-20261203-002805/KCQA-EXT-009.log); primer intento, con la parte de Endpoints inconclusa por Cilium caído: [log](../../evidencias/validador/ext-kind-20261202-234231/KCQA-EXT-009.log)).

### KCQA-EXT-010 — semana-06 / reto 04: falso negativo — `targetPort` por nombre es un arreglo válido que el bot rechaza

- **Qué es:** mismo validador que KCQA-EXT-009. `directPort`/`fixedValues` buscan literalmente el dígito `80`; nunca contemplan que `targetPort` en Kubernetes puede ser un **nombre** de puerto (string) en vez de un número, siempre que ese nombre coincida con un `containerPort` nombrado en el Pod destino.
- **Por qué es un defecto (falso negativo):** un estudiante que arregla el Service usando `targetPort: http` (referenciando un `ports: [{name: http, containerPort: 80}]` agregado al Deployment) produjo una solución **válida y funcionalmente idéntica** a usar `targetPort: 80`, pero el bot la rechaza porque nunca aparece el literal `80` en ningún archivo relevante.
- **Severidad:** Media (penaliza una práctica recomendada de Kubernetes — nombrar puertos — con cero XP para un estudiante que resolvió el reto correctamente).
- **Oráculo (sin desplegar):** la especificación de `ServicePort.targetPort` (tipo `IntOrString`) permite explícitamente un nombre de puerto, que el kube-proxy resuelve contra el `name` del `containerPort` correspondiente en los Pods seleccionados; es un mecanismo soportado y documentado, no un atajo frágil.
- **Reproducción:**
  ```
  KCQA-EXT-010 | 04 | rechazado | FALSO NEGATIVO
  ```
  (idéntico en ambas ramas; ver caso `KCQA-EXT-010`: `deployment.yaml` con `ports: [{name: http, containerPort: 80}]`, `service.yaml` con `selector.app: reto-04-web` y `targetPort: http`, `values.yaml` con `service.targetPort: http`).
- **¿Lo cubre `fix-validadores`?** No, sin cambios. Mismo arreglo recomendado que KCQA-EXT-009 (comparar campos reales en vez de substrings) resolvería esto también, aceptando tanto el número como el nombre si coincide con el `containerPort` nombrado.
- **Verificado en Kind (2026-12-03):** confirmado — en una segunda corrida el mismo día, ya con Cilium reparado (el primer intento había quedado inconcluso porque el Pod se quedaba en `ContainerCreating` sin red por la caída de Cilium), `helm lint`/`helm template`/`helm install` siguen aceptando `targetPort: http` sin objeción de esquema y esta vez el Pod llegó a `Ready`, el Service quedó con Endpoints poblados y una petición HTTP real por el nombre corto del Service devolvió `200 OK`: el arreglo alternativo funciona de punta a punta, igual que `targetPort: 80` ([log](../../evidencias/validador/ext-kind-20261203-002805/KCQA-EXT-010.log); primer intento, inconcluso por Cilium caído: [log](../../evidencias/validador/ext-kind-20261202-234231/KCQA-EXT-010.log)).

### KCQA-EXT-011 — semana-06 / reto 05: el host del hook nunca se valida, solo el puerto

- **Qué es:** el validador exige la anotación `helm.sh/hook: test`, ausencia del literal `9999`, y presencia de `.Values.service.port` **o** de `:80` en cualquier parte del archivo (`generar-asistentes.js:710-718`). No valida contra qué **host** apunta el `wget` del hook, solo el puerto.
- **Por qué es un defecto:** se puede dejar el `wget` apuntando a un host que no existe (`servicio-que-no-existe`, en vez del Service real `{{ .Release.Name }}-reto-05-svc`) y usar `.Values.service.port` para el puerto; el validador aprueba porque solo mira el puerto. `helm test` fallaría igual que con el puerto original mal puesto, solo que por resolución de DNS en vez de conexión rechazada.
- **Severidad:** Media (`helm test` sigue fallando — el reto interactivo sigue "roto" en la práctica aunque el bot lo acredite).
- **Oráculo (sin desplegar):** el hook `helm.sh/hook: test` ejecuta el Pod definido y Helm evalúa su resultado (`Succeeded`/`Failed`); si el comando dentro del Pod intenta resolver un nombre de host que no corresponde a ningún Service/DNS real del namespace, `wget` falla con un error de resolución de nombre antes de siquiera intentar conectar.
- **Reproducción:**
  ```
  KCQA-EXT-011 | 05 | aprobado (05) | FALSO POSITIVO
  ```
  (idéntico en ambas ramas).
- **¿Lo cubre `fix-validadores`?** No, sin cambios (`generar-asistentes.js:1000-1012` en esa rama, idéntico salvo el guard de `belongsToReto`). Necesita un arreglo nuevo: exigir que el host dentro de la URL coincida con `{{ .Release.Name }}-reto-05-svc` (o, de forma más genérica, con el nombre del Service real del chart).
- **Verificado en Kind (2026-12-03):** confirmado — en una segunda corrida el mismo día, ya con Cilium reparado (el primer intento había quedado inconcluso porque ningún Pod, con host correcto o incorrecto, podía arrancar su red), el control con el host real terminó en `helm test` → `Phase: Succeeded` (log con la respuesta real de nginx), y el mutante con el host inventado terminó en `Phase: Failed` con el Pod del hook esta vez `Running` y el log del contenedor `wget` mostrando exactamente el error de resolución de nombre que predijo el oráculo: `wget: bad address 'servicio-que-no-existe:80'` — queda aislada la falla de DNS específica del hallazgo, distinta de la falla general de infraestructura del primer intento ([log](../../evidencias/validador/ext-kind-20261203-002805/KCQA-EXT-011.log); primer intento, inconcluso por Cilium caído: [log](../../evidencias/validador/ext-kind-20261202-234231/KCQA-EXT-011.log)).

---

## Hallazgos en campos de usuario / gamificación (fuera del formato de mutante)

### KCQA-EXT-012 — `evaluateUserProgress`: dos carpetas de la misma semana, una se ignora en silencio

- **Qué es:** la búsqueda de la carpeta de una semana usa `weekDirs.find(d => d.isDirectory() && d.name.toLowerCase().startsWith(weekKey))` (`generar-asistentes.js:832-834`) — toma la **primera** carpeta que coincida, según el orden que devuelva `fs.readdirSync` (alfabético en los sistemas de archivos probados), y descarta cualquier otra carpeta que también empiece por ese `weekKey`, sin aviso ni combinación de contenidos.
- **Por qué es un defecto:** es un escenario realista, no forzado: un estudiante que primero crea `semana-02/`, lo abandona a medias, y luego crea `semana-02-intento-final/` con el trabajo completo, nunca recibirá crédito por el segundo — el bot evalúa únicamente `semana-02/` (alfabéticamente primero) y listo. El resultado depende del orden alfabético de los nombres de carpeta, no de cuál tiene el trabajo real o más reciente.
- **Severidad:** Media (puede costarle XP real a un estudiante sin ningún error visible en el PR ni en los logs del bot).
- **Reproducción (Node, contra el bot real — mismo resultado en ambas ramas, el código no cambió en `fix-validadores`):**
  ```js
  // carpeta A: "semana-02" con solo el reto 01 resuelto
  // carpeta B: "semana-02-viejo-intento" con los retos 02, 03 y 04 resueltos
  const r = bot.evaluateUserProgress('kcqa-dup', { 'semana-02': challenges['semana-02'] });
  // -> { weekDirName: 'semana-02', solvedCount: 1, solvedNums: ['01'] }
  // Los retos 02/03/04 de "semana-02-viejo-intento" NUNCA se evalúan.
  ```
- **¿Lo cubre `fix-validadores`?** No; esta parte del código (la búsqueda de `matchingWeekDir`) es idéntica en ambas ramas. Arreglo sugerido: si hay más de una carpeta que coincide, combinar los archivos de todas (o, como mínimo, usar la de fecha de modificación más reciente) y avisarlo en el reporte generado.

### KCQA-EXT-013 — `cleanGithubUser`: el filtro de placeholder usa substring, no coincidencia exacta

- **Qué es:** `cleanGithubUser` descarta el valor y usa el fallback si `val.toLowerCase().includes('tu-usuario')` es verdadero (`generar-asistentes.js:106`) — un `includes()`, no una comparación exacta contra el placeholder literal `tu-usuario` que usan las plantillas del formulario.
- **Por qué es un defecto:** cualquier usuario de GitHub real cuyo nombre **contenga** la subcadena `tu-usuario` en cualquier posición (prefijo, sufijo o en medio) es rechazado como si hubiera dejado el placeholder sin llenar, aunque haya escrito un usuario real y válido.
- **Severidad:** Baja (el universo de usuarios de GitHub reales afectados es minúsculo, pero es una comparación objetivamente más amplia de lo que debería ser, y el mismo patrón —`.includes()` en vez de `===`— se repite en `cleanLinkedin()` para `tu-perfil`/`tu-usuario`, línea 140-141).
- **Reproducción:**
  ```js
  cleanGithubUser('tu-usuario-real', 'FALLBACK'); // -> 'FALLBACK' (es un username válido para GitHub: 15 caracteres, alfanumérico+guiones, sin guion al borde)
  isValidGithubUsername('tu-usuario-real');        // -> true (si no pasara por el filtro de placeholder, sería válido)
  ```
- **¿Lo cubre `fix-validadores`?** No aplica / no se tocó; `cleanGithubUser` es idéntica en ambas ramas.

### KCQA-EXT-014 — `discoverOfficialChallenges`: el escaneo de respaldo no distingue retos de carpetas de mantenimiento (defecto latente, hoy no explotable)

- **Qué es:** cuando una semana **no** tiene entrada en `CHALLENGE_VALIDATORS`, `discoverOfficialChallenges` escanea `2.reto-roto/` y cuenta como reto oficial cualquier archivo **o subcarpeta** cuyo nombre empiece con dos dígitos y un guion (`/^(\d{2})-/`, `generar-asistentes.js:766-770`), sin distinguir si es un archivo de reto real o, por ejemplo, una subcarpeta de notas internas.
- **Por qué es un defecto:** si alguna vez se agrega una semana nueva al curso sin escribirle un validador de contenido en `CHALLENGE_VALIDATORS` (cae en esta ruta de respaldo) y esa semana tiene, dentro de `2.reto-roto/`, una subcarpeta de mantenimiento con un nombre como `99-notas-internas/`, el bot la contaría como un reto oficial más (`totalExpected` aumenta en 1) que ningún estudiante podrá resolver nunca, haciendo IMPOSIBLE el 100% de esa semana para todo el curso.
- **Severidad:** Baja, y **hoy no es explotable**: verifiqué que las 7 semanas actuales (`semana-00` a `semana-06`) tienen todas su propia entrada en `CHALLENGE_VALIDATORS`, así que esta ruta de respaldo es código muerto en la práctica actual. Queda documentado por si se agrega una semana futura sin validador propio.
- **Reproducción (monkeypatch en memoria, sin tocar el repo real; confirmé que el repo quedó limpio después con `git status`):**
  ```js
  delete bot.CHALLENGE_VALIDATORS['semana-04']; // fuerza la ruta de respaldo, sin tocar disco
  // ... agrego temporalmente una subcarpeta real 99-carpeta-de-mantenimiento-no-es-un-reto/
  //     dentro de semana-04-configuracion-almacenamiento/2.reto-roto/
  bot.discoverOfficialChallenges()['semana-04'];
  // sin la subcarpeta: ["01","02","03","04","05"]
  // con la subcarpeta:  ["01","02","03","04","05","99"]   <- "99" nunca es resoluble
  ```
- **¿Lo cubre `fix-validadores`?** No aplica (código sin cambios; además hoy es inalcanzable para las 7 semanas reales).

---

## Verificado y confirmado SIN defecto (resultados negativos honestos)

Por pedido explícito, estas hipótesis se probaron contra el bot real y **no** encontraron ningún defecto nuevo:

- **¿Se puede contar dos veces el mismo reto con nombres de carpeta como `01-...` y `reto-01-...`?** No. `evaluateUserProgress` recorre `CHALLENGE_VALIDATORS[weekKey]` una vez por semana y hace `if (v.validate(files, weekPath)) solvedNums.push(v.id)` — `validate()` devuelve un booleano (`files.some(...)`), así que `push` ocurre **como máximo una vez** por id de reto, sin importar cuántos archivos distintos satisfagan la condición. Verificado empíricamente con dos archivos distintos que ambos satisfacen el reto 01 de semana-02: `solvedNums` sigue teniendo un solo `"01"`.
- **Umbral de la bitácora (40 vs. 41 caracteres):** el código exige estrictamente `> 40` (`generar-asistentes.js:839,922`). Verificado: exactamente 40 caracteres no cuenta, 41 sí. No hay ningún lugar en el repo (README, formularios, `ASISTENTES.md`) que documente un mínimo de caracteres distinto con el que esto contradiga; es un umbral interno sin contrato publicado que viole, así que no se reporta como defecto.
- **Umbral de rango Marinero → Timonel (1 semana completa vs. 2):** el código exige `completedWeeksCount >= 2` para Timonel (`generar-asistentes.js:944`). Verificado empíricamente: con exactamente 1 semana al 100% el rango es `⛵ Marinero`; con exactamente 2, `🧭 Timonel`. Coincide exactamente con la tabla documentada ("2+ Semanas al 100%", línea 1563). Sin defecto.
- **Umbral de rango Timonel → Capitán (5 vs. 6 vs. 7 semanas):** el código exige `completedWeeksCount >= 6` (`generar-asistentes.js:942`). El desajuste entre el código (6) y la documentación/texto generado (7 semanas) **ya está documentado** como `KCQA-VAL-02` en `docs/validador/informe.md` y reconfirmado vigente como `KCQA-WF-009` en la auditoría privada de workflows; no se cuenta aquí como hallazgo nuevo.
- **`isValidGithubUsername` en los bordes de longitud (39/40/41 caracteres) y de guiones:** el regex (`generar-asistentes.js:119`) permite como máximo 39 caracteres totales (1 + hasta 38 repeticiones), exactamente el máximo real de un username de GitHub. Verificado: 39 caracteres válido, 40 y 41 inválidos. También verificado correcto: rechaza guion inicial, guion final y guiones dobles consecutivos (`ab--cd`), que son exactamente las tres reglas reales de GitHub para usernames. Sin defecto — el regex está bien construido.
- **`cleanGithubUser`/estructura de carpetas con mayúsculas/minúsculas:** tanto la búsqueda de la carpeta del usuario (`d.name.toLowerCase() === cleanUser.toLowerCase()`) como la de la carpeta de semana (`d.name.toLowerCase().startsWith(weekKey)`) son case-insensitive y funcionaron correctamente en las pruebas (carpeta `KCQA-Case` encontrada para el usuario `kcqa-case`; carpeta `SEMANA-02-EXTRA-TRABAJO` encontrada para `semana-02`). Sin defecto.

## Alcance no verificado / limitaciones

- En la revisión original (2 dic) no se ejecutó ningún `helm lint`, `helm template`, `helm install` ni `kubectl apply`/`--dry-run` real: todos los oráculos de esa tarea eran razonamiento contra la especificación de Kubernetes/Gateway API/Helm/SemVer, no verificación en clúster (según lo pedido entonces: solo análisis estático + Node en local), menos fuerte que el oráculo en Kind que usó `docs/validador/informe.md` para sus 26 defectos. **Actualización 2026-12-03:** esto se repitió con oráculo real en Kind para los 11 casos (ver la línea "Verificado en Kind" de cada hallazgo más arriba); 7 quedaron confirmados, 1 refutado (KCQA-EXT-006) y 3 inconclusos (KCQA-EXT-003, 010, 011) por una caída de Cilium ajena a estos hallazgos durante esa corrida, no por falta de intento — ver `evidencias/validador/ext-kind-20261202-234231/00-diagnostico-cilium.log`.
- No se revisó semana-00, semana-01 ni semana-05 en profundidad (no estaban en el alcance pedido); solo se tocaron de forma incidental al leer `CHALLENGE_VALIDATORS` completo.
- No se probó el comportamiento de `buildSocialBadgesString`, `generateStudentPortfolioReadme` ni el resto de las funciones de generación de Markdown/insignias: el alcance pedido era puntaje/rangos y estructura de carpetas, no la capa de presentación (y la inyección de markdown/HTML en esos campos ya la cubrió la auditoría privada de workflows, `KCQA-WF-001/002`).
- KCQA-EXT-014 es honestamente de severidad baja y hoy **no explotable** (código muerto mientras las 7 semanas tengan validador propio); se documenta por completitud, no porque represente un riesgo actual.

---

## Addendum 2026-12-02 (segunda tanda) — verificado contra el validador/script reales

Dos hallazgos nuevos de una sesión posterior. A diferencia de KCQA-EXT-001..011 en su primera tanda (2 dic, solo análisis estático; verificados después en Kind el 3 dic, ver "Verificado en Kind" en cada hallazgo más arriba), estos **se ejecutaron** desde el principio: EXT-016 contra el `CHALLENGE_VALIDATORS` real en Node, y EXT-015 por lectura directa del script con la rama Python del propio código como oráculo de "cómo debía hacerse". Esto amplía el alcance que la sección anterior dejó fuera (`verificar-reto.sh` y la construcción de `RegExp` dinámicos).

### KCQA-EXT-015 — `verificar-reto.sh` interpola el nombre de archivo dentro del código Ruby (rompe con apóstrofos; inyección Ruby local)

- **Archivo:** `scripts/verificar-reto.sh`, línea 70 (rama de respaldo que corre solo si `yamllint` no está pero `ruby` sí).
- **Código:**
  ```sh
  ruby -ryaml -e "YAML.load_stream(File.read('$yml'))"
  ```
  `$yml` (un nombre de archivo encontrado por `find` dentro de la carpeta del estudiante) se incrusta **dentro del fuente Ruby**, entre comillas simples. La rama gemela de Python en la línea 75 lo hace bien, pasándolo como argumento: `python3 -c "...open(sys.argv[1])..." "$yml"`. Esa asimetría es la prueba del defecto: una de las dos ramas está escrita de forma segura y la otra no.
- **Impacto 1 (correctitud):** cualquier archivo `.yaml`/`.yml` con un apóstrofo en el nombre (p. ej. `jose's-reto.yaml`) rompe el `File.read('...')` y el script lo reporta como "Error de sintaxis YAML" aunque el YAML sea válido — falso error de sintaxis.
- **Impacto 2 (seguridad, local):** un nombre de archivo diseñado cierra la cadena `'...'` e inyecta Ruby arbitrario, que se ejecuta en la máquina de quien corre el verificador. Escenario realista: alguien clona/verifica la carpeta de otra persona o una rama descargada.
- **Severidad:** media y **local**. No es RCE en CI: el único workflow que menciona el script, `lint-yaml.yml:45`, solo hace `bash -n scripts/verificar-reto.sh` (chequeo de sintaxis, no lo ejecuta). La lectura de `find ... -print0` con `while IFS= read -r -d ''` sí está bien hecha (null-delimited).
- **Arreglo propuesto:** pasar el nombre como argumento, igual que la rama Python: `ruby -ryaml -e 'YAML.load_stream(File.read(ARGV[0]))' "$yml"`.
- **¿Lo cubre `fix-validadores` / el arreglo de saneo?** No. Ese arreglo toca `generar-asistentes.js` y `bitacora-formulario.yml`, no `verificar-reto.sh`.

### KCQA-EXT-016 — nombres capturados se interpolan en `new RegExp` sin escapar: el `.` queda como comodín y aprueba nombres que no coinciden (falso positivo)

- **Archivo:** `scripts/generar-asistentes.js`. Funciones `configMapVolumeResolves` (línea 429) y `envRefResolves` (línea 389), que construyen `new RegExp(\`name:\\s*${nombre}\\b\`)` con `nombre` capturado del YAML del estudiante por `([A-Za-z0-9._-]+)`. El charset **sí deja pasar el punto**, que en un `RegExp` significa "cualquier carácter".
- **Consecuencia:** una referencia a un recurso llamado `app.conf` casa con un recurso que de verdad se llama `appXconf` (u `app-conf`, `app9conf`, …). Kubernetes exige coincidencia exacta de nombre, así que el Pod se queda en `ContainerCreating`, pero el bot da el reto por resuelto.
- **Reproducción (contra el validador REAL, `CHALLENGE_VALIDATORS['05-configmap-volumen-roto']`):**
  ```
  Caso A (ConfigMap 'app-conf', referencia 'app-conf')   -> bot: true  | K8s: monta OK          (correcto)
  Caso B (ConfigMap 'appXconf', referencia 'app.conf')   -> bot: true  | K8s: ContainerCreating (FALSO POSITIVO)
  ```
  El PoC arma un manifiesto Pod+ConfigMap donde el volumen referencia `name: app.conf` mientras el ConfigMap se llama `appXconf`, y `val(files)` devuelve `true`. Script: `qa/validador/poc-regex-dinamico.cjs`.
- **Alcance del mismo patrón:** afecta a `configMapVolumeResolves` (probado) y `envRefResolves` (mismo código, mismo charset con punto, para `configMapKeyRef`/`secretKeyRef`). `targetPortMatchesContainer` usa charset `[A-Za-z0-9-]` (sin punto), así que ahí no aplica; `serviceSelectorMatchesWorkload` compara con `Array.includes` literal, no con regex, así que tampoco.
- **No es ReDoS:** se consideró y se descartó. Ese mismo charset `[A-Za-z0-9._-]` **no** deja pasar los metacaracteres de cuantificación (`+ * { } ( ) |`), así que no se puede inyectar un patrón de backtracking catastrófico por esta vía. Se reporta solo como falso positivo, no como DoS.
- **Severidad:** media (correctitud; alcanzable en CI porque `evaluateUserProgress` corre en cada PR). Gatillo estrecho (hace falta que los nombres difieran justo donde la referencia tiene un `.`), pero es un defecto real de la misma familia que los 26 del informe.
- **Arreglo propuesto:** escapar el valor antes de interpolarlo —`const esc = s => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')`— o comparar el nombre de forma literal (sin construir un `RegExp` a partir de datos del usuario).
- **¿Lo cubre `fix-validadores`?** No. El informe de los 26 corrigió la *lógica estructural* (que la referencia apunte a un recurso existente), pero dejó la construcción del `RegExp` sin escapar, que es lo que abre este falso positivo residual.

## Addendum 2026-12-03 — regresión del endurecimiento de los workflows

### KCQA-EXT-017 — Desde el commit 8719f4c el bot ignora las bitácoras y los registros nuevos: exige etiquetas que no existen en el repo

- **Archivos:** `.github/workflows/bitacora-formulario.yml` y `.github/workflows/registro-formulario.yml` (línea 18, el `if:` del job); formularios `.github/ISSUE_TEMPLATE/bitacora-semanal.yml` y `registro-asistente.yml`.
- **Qué cambió:** hasta `bf870ee` la condición de la bitácora era `contains(labels, 'bitacora-semanal') || startsWith(title, '📔 Bitácora')`. En `8719f4c` (2026-12-02 23:24 UTC, endurecimiento de seguridad) quedó solo la etiqueta. El registro exige `registro-asistente`.
- **Por qué falla:** ninguna de las dos etiquetas existe en el repo (11 activas, 0 archivadas). GitHub solo agrega las etiquetas de un formulario si ya existen ([documentación de issue forms](https://docs.github.com/en/communities/using-templates-to-encourage-useful-issues-and-pull-requests/syntax-for-issue-forms#top-level-syntax)), así que el issue llega sin etiqueta y el job queda `skipped`.
- **Reproducción:** la bitácora de la semana 00 enviada con el formulario oficial (issue #187, 2026-12-03 02:49 UTC) quedó sin etiquetas, y la corrida 47022781564 del workflow de bitácora terminó en `skipped`: sin comentario, sin XP y sin cerrar. Esperado: lo que pasó con la #175, comentada y cerrada por `github-actions[bot]` cuando la condición por título todavía existía.
- **Evidencia:** [`evidencias/validador/etiquetas-faltantes/`](../../evidencias/validador/etiquetas-faltantes/): la #187 sin etiquetas, la corrida en `Skipped` y la lista de etiquetas del repo.
- **Alcance:** toda bitácora y todo registro nuevos, de cualquier estudiante, desde `8719f4c`. El caso del registro se deduce del código (mismo patrón); no se probó enviando un registro. Las plantillas piden además otras cinco etiquetas inexistentes (`ayuda-comunidad`, `triage`, `documentacion`, `mejora`, `comunidad`) que no bloquean nada, solo dejan los issues sin clasificar.
- **Severidad:** alta para la gamificación (bloquea XP y portafolios de todo el curso); el arreglo es inmediato.
- **Arreglo propuesto:** crear las etiquetas `bitacora-semanal` y `registro-asistente`. Los issues que ya llegaron sin etiqueta se procesan al agregársela (el workflow escucha `labeled`). No volver a la condición por título, que es la que se quitó por seguridad.
- **Reportado:** [issue #188](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/issues/188) en el repo del curso, el 2026-12-03, con esta evidencia. La bitácora afectada es la [#187](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/issues/187).
