# Plan para ponerse al día — "De Cero a Capitán en Kubernetes"

Generado: miércoles 2-dic-2026. Fuentes: clon local `~/Projects/Fundamentos-Kubernetes` (`git fetch upstream` ejecutado hoy, upstream = `edwinbermudez91/Fundamentos-Kubernetes`, commit `74627c6`), `gh` contra ese repo, y `yt-dlp` contra `@CloudNativeColombia`.

## Resumen (5 líneas)

Cristian está en `⛵ Marinero · 10 XP` (solo registro, issue #177, confirmado en `ASISTENTES.md` upstream, fila `#56`) y no ha resuelto ningún reto; el grupo en vivo va en la Semana 05 (sesión 11 grabada hoy, 2-dic) y las entregas por PR más avanzadas (karolrojas68, Cuburi) acaban de fusionar la Semana 04 hoy mismo. La brecha es de 7 módulos (00–06), con un techo de 400 XP posibles (10 registro + 320 retos + 70 bitácoras, verificado contra el badge "XP Disponible Hoy" del README y contra `scripts/generar-asistentes.js`), de los cuales a Cristian le faltan ~44 horas de trabajo enfocado (video + ejemplos + retos con rigor QA + bitácora), de las que la Semana 00 ya está prácticamente resuelta por otro agente (arnés QA) y solo falta revisarla y enviarla. Con 2 h entre semana y 4 h los sábados, el plan cierra las Semanas 00–04 (el frente actual de PRs fusionados) hacia el martes 16-dic y las Semanas 05–06 (el frente de las sesiones en vivo) hacia el miércoles 23-dic, dejando colchón porque **no existe en el repositorio, issues ni videos una fecha de cierre, certificado o evento final confirmado** (ver Hallazgos). Si Cloud Native Medellín confirma un cierre antes, hay que comprimir las Semanas 03–04 (las más pesadas) usando los sábados completos.

## Tabla por semana

Horas estimadas ya con el rigor QA que pide Cristian (reproducir el síntoma, aplicar el fix, reconfirmar con un negativo que el validador detecta el error original, variar un mutante sano, guardar logs). XP según `scripts/generar-asistentes.js` (+10 XP por reto validado, +10 XP bonus único por bitácora de la semana) y confirmado contra los badges del README (`+50/+40/+40/+40/+50/+40/+60 XP` de retos por semana).

| Semana | Horas (video / ejemplos / retos+QA / bitácora) | Entregables | XP máx. | Trampas conocidas (de PRs fusionados, sin copiar solución) |
|---|---|---|---|---|
| 00 — Fundamentos Docker | **Ya resuelta por otro agente** (arnés QA). Cristian: 0.5 revisión guía + 0.5 validar harness + 1.0 PR y bitácora = **2.0 h** | PR a upstream con `aportes-comunidad/soluciones-retos/criguex/semana-00/` (5 retos), bitácora (form o `bitacora.md`), evidencia copiada a `kubecafe-qa/evidencias/semana-00/` | 50 + 10 bitácora = 60 | Puerto/host desalineado (`0.0.0.0` vs `127.0.0.1`, reto 05); usuario no root UID 10001 exacto (reto 03); `.dockerignore` + `COPY` explícito sin `COPY . .` (reto 04); variable inyectada con `-e`/`--env-file` sin quedar en logs (reto 02); `CMD` nginx en foreground `daemon off` (reto 01). Fuente: commits `50e3e92`…`711bcf7` (fixes oficiales por reto) y PR #176 (cartapas) con 5 commits `fix:` de usuario/puerto/ENV/`.dockerignore`. |
| 01 — Arquitectura y Pods | 2.5 / 1.5 / 2.5 / 0.5 = **7.0 h** | PR con 4 retos + bitácora semana-01 | 40 + 10 = 50 | Confundir imagen `nginx` estándar (puerto 80) con `nginxinc/nginx-unprivileged` (puerto 8080) — el validador acepta ambas combinaciones pero exige que coincidan puerto+imagen (2 PRs distintos tuvieron que repetir este fix: `56f7317`, `fce43db`); typo de comando en el CrashLoopBackOff (`echo` vs variantes rotas); indentación YAML y `apiVersion: v1` en Pods (no `v2`); falta de `resources` en el Pod (fix `0798bb8`). |
| 02 — Deployments | 2.5 / 1.0 / 2.5 / 0.5 = **6.5 h** | PR con 4 retos + bitácora semana-02 | 40 + 10 = 50 | Selector del Deployment que no coincide con las labels del template (reto 01, trampa clásica de Deployments); tag de imagen inexistente que fuerza un rollback real (reto 02); `strategy.type: RollingUpdate` mal escrito/indentado (reto 03, ojo con mayúsculas tipo "Rollingupdates"); `apiVersion: apps/v1` (no `v1`) + `replicas` correcto (reto 04). |
| 03 — Services y Gateway API | 3.0 / 2.0 (omite ejemplos 08/09 de IA) / 3.0 / 0.5 = **8.5 h** | PR con 4 retos + bitácora semana-03 | 40 + 10 = 50 | Selector de Service que no apunta al Deployment correcto (reto 01, mismo patrón que semana 02); `targetPort` que no coincide con el `containerPort` real del Pod (reto 02, 9090 vs 80); `nodePort` fuera del rango válido 30000-32767 (reto 03) — cuidado además con colisión de `nodePort` entre semanas (ver hallazgo del commit `7a488d9` en semana-06); `HTTPRoute` con `parentRef` a un Gateway que no existe (reto 04). Gateway API es el concepto más nuevo para alguien que viene de redes Docker puras. |
| 04 — Configuración y Almacenamiento | 3.0 / 1.5 / 3.0 / 0.5 = **8.0 h** | PR con 5 retos + bitácora semana-04 | 50 + 10 = 60 | Nombre de `key` en ConfigMap que no coincide con el que lee el Pod (reto 01); nombre/clave exacta del `Secret` (`credenciales-kubecafe` / `API_TOKEN`, reto 02 — no inventar otro nombre); `storageClassName` debe ser `manual` y la capacidad del PVC debe caber en el PV para quedar `Bound` (reto 03); nombre del `volumeMount` debe ser idéntico al nombre en `spec.volumes` (reto 04, mismatch de nombres es la trampa típica de volúmenes); clave del archivo montado vía ConfigMap (`pagina.html`/`menu.html`) debe coincidir con el `key:` (reto 05). Nota: varios fixes posteriores (`f00ac48`, `020dc79`, `b5022f8`, `1a8df63`) fueron a los **pasos de los laboratorios oficiales**, no a soluciones de alumnos — confirma que conviene re-sincronizar el fork antes de seguir el README al pie de la letra. |
| 05 — Probes, Recursos y RBAC | 1.5 / 1.0 / 3.0 / 0.5 = **6.0 h** | PR con 4 retos + bitácora semana-05 | 40 + 10 = 50 | Sin PRs fusionados todavía (nadie del grupo pasó de semana-04 hoy), así que las trampas salen de los validadores, no de errores ya corregidos: ruta de `livenessProbe` debe existir de verdad (reto 01); límite de memoria debe ser ≥32Mi para no quedar en OOMKilled perpetuo (reto 02); `runAsNonRoot: true` exige además usuario no-root real, sea imagen unprivileged o `runAsUser` > 0 (reto 03); `Role` de RBAC necesita `get` **y** `list` sobre `pods`, no solo uno (reto 04). Riesgo de entorno: `kubectl top` necesita `metrics-server`, que Kind no trae por defecto (ver Hallazgos). |
| 06 — Helm | 0 (sin grabación aún) + 1.0 lectura / 0.75 / 3.5 (incluye el reto interactivo) / 0.5 = **5.75 h** | PR con 6 retos + bitácora semana-06; evidencia de `helm install/upgrade/history/rollback` real (no solo YAML) | 60 + 10 = 70 | `Chart.yaml` con `apiVersion: v2` y `version` semver (reto 01); plantilla debe usar `.Values.image.tag` con el nombre exacto, no un typo tipo `.Values.imagen.tag` (reto 02); `toYaml .Values.resources \| nindent N` con la indentación correcta (reto 03, clásico de Helm); puerto del Service debe coincidir con `targetPort`/`values.yaml` (reto 04); hook `helm.sh/hook: test` debe apuntar al puerto real, no a uno inventado (reto 05); el reto 06 es **interactivo**: hay que ejecutar de verdad `helm install`, `helm upgrade`, `helm history` y `helm rollback` contra el clúster kubecafe y que `values-prod.yaml` quede en una imagen válida — el validador revisa que esos 4 comandos existan en lo entregado, así que la evidencia (salida real de cada comando) es obligatoria para QA. Cuidado con reutilizar el mismo rango de `nodePort` que semana-04 (colisión real detectada y corregida en `7a488d9`). |

**Total estimado: ~44 h** (sin contar lo ya hecho por el otro agente en semana-00, que reduce el total "desde cero" en ~5-6 h).

## Calendario día por día (desde jueves 3-dic)

Supuestos: 2 h entre semana (lunes a viernes), 4 h los sábados, domingos libres. Las sesiones en vivo de Cloud Native Medellín han caído casi siempre en **miércoles y/o viernes** (ver Hallazgos sobre cadencia); si hay sesión en vivo ese día, úsala como el bloque de "video" del día en vez de ver la grabación después.

| Fecha | Día | Bloque | Semana |
|---|---|---|---|
| Jue 3-dic | 2 h | Revisar el arnés QA de semana-00 ya armado, correr `scripts/verificar-reto.sh criguex`, copiar evidencia a `kubecafe-qa/evidencias/semana-00/`, abrir PR y enviar bitácora semana-00. **Cierra Semana 00.** | 00 |
| Vie 4-dic | 2 h | Ver Sesión 3 (Arquitectura, 2:12:56, a 1.25x apoyado en la guía de estudio de sesiones 1-2 ya preparada) + leer README semana-01. Revisar si hay sesión en vivo hoy. | 01 |
| Sáb 5-dic | 4 h | Ver Sesión 4 (Laboratorio de Pods, 2:05:36). Correr los 7 ejemplos. Resolver los 4 retos con evidencia QA (positivo/negativo/mutante + logs `kubectl describe/logs/events`). Bitácora semana-01. **Cierra Semana 01.** | 01 |
| Dom 6-dic | — | Descanso | — |
| Lun 7-dic | 2 h | Ver Sesión 5 (Deployments, 2:04:03, 1.25x) + leer README semana-02 + correr 2-3 ejemplos. | 02 |
| Mar 8-dic | 2 h | Ver Sesión 6 (laboratorio Deployments) + terminar ejemplos + empezar retos 01-02. | 02 |
| Mié 9-dic | 2 h | Terminar retos 03-04 + bitácora semana-02. **Cierra Semana 02.** Revisar si hay sesión en vivo hoy (patrón miércoles). | 02 |
| Jue 10-dic | 2 h | Ver Sesión 7 (apertura de KubeCafé al público / Services, 2:03:41, 1.25x) + leer README semana-03 + ejemplos 01-04. | 03 |
| Vie 11-dic | 2 h | Ver Sesión 8 (laboratorio Gateway, 2:12:42) + ejemplos 05-07 y 10a/10b (se dejan 08/09, son el AI Gateway con Ollama, opcional) + empezar retos 01-02. Revisar sesión en vivo. | 03 |
| Sáb 12-dic | 4 h | Retos 03-04 con evidencia QA + bitácora semana-03. **Cierra Semana 03.** | 03 |
| Dom 13-dic | — | Descanso | — |
| Lun 14-dic | 2 h | Ver Sesión 9 (ConfigMaps/Secrets, 1:57:47, 1.25x) + ejemplos 01-04 de semana-04. | 04 |
| Mar 15-dic | 2 h | Ver las partes de Sesión 10 sobre Volúmenes/PV/PVC (2:06:47, puede saltarse StatefulSets/Probes si ya las vio en el resumen de semana-05) + ejemplos 05-08 + empezar retos 01-02. | 04 |
| Mié 16-dic | 2 h | Retos 03-05 (ojo con el nombre exacto de `volumeMount`/`key` y con el rango de `nodePort`) + bitácora semana-04. **Cierra Semana 04 — alcanza el frente actual de PRs fusionados.** | 04 |
| Jue 17-dic | 2 h | Ver completa la Sesión 11 (Probes/OOM/RBAC/NetworkPolicy, 1:48:14, grabada hoy 2-dic) — contenido nuevo y denso, no acelerar. Ejemplos 01-03 de semana-05. | 05 |
| Vie 18-dic | 2 h | Ejemplos 04-06 + retos 01-02. Revisar si hay sesión en vivo nueva (podría ser el laboratorio de semana-05 o el arranque de Helm). | 05 |
| Sáb 19-dic | 4 h | Retos 03-04 + bitácora semana-05. **Cierra Semana 05 — alcanza el frente de las clases en vivo.** Leer README de semana-06 (no hay video ni PDF todavía) y correr el ejemplo `kubecafe-chart`. | 05 / 06 |
| Dom 20-dic | — | Descanso | — |
| Lun 21-dic | 2 h | Retos 01-03 de Helm (Chart.yaml, `.Values.image.tag`, `nindent`). | 06 |
| Mar 22-dic | 2 h | Retos 04-05 (Service/puerto, hook de test). | 06 |
| Mié 23-dic | 2 h | Reto 06 interactivo (`helm install/upgrade/history/rollback` real contra el clúster, con evidencia) + bitácora semana-06 + cerrar matriz de trazabilidad completa. **Cierra Semana 06 — nivelado con el grupo.** | 06 |

Si Cloud Native Medellín confirma una fecha de cierre o evento final antes del 23-dic (no hay ninguna publicada hoy, ver Hallazgos), hay que comprimir usando los sábados completos de las semanas 03-04, que son las más pesadas.

## Qué videos ver completos, cuáles a 1.5x y cuáles saltar

**Completos, a velocidad normal** (contenido nuevo de Kubernetes, sin equivalente en Docker):
- Sesión 3 — Arquitectura de Kubernetes (`3lkGAh3rKUw`, 2:12:56)
- Sesión 4 — Laboratorio de Pods (`2kYy6mSASio`, 2:05:36)
- Sesión 7 — Services / apertura al público (`HiN30NBcqaE`, 2:03:41)
- Sesión 8 — Laboratorio Gateway API (`8r0UBkKjS5A`, 2:12:42)
- Sesión 9 — ConfigMaps/Secrets (`zVPJ5xNQJP8`, 1:57:47)
- Sesión 11 — Probes/RBAC/NetworkPolicy (`EthMG36cRjI`, 1:48:14) — es la más densa en seguridad y la más reciente, no acelerar.

**A 1.25x–1.5x** (ya domina la mecánica por Docker, o es repaso de algo ya visto):
- Sesión 1 — Docker sin Rodeos (`cHJLdvLTKGo`, 2:00:37)
- Sesión 2 — Taller práctico de Docker (`z2V8XDht4bI`, 3:37:42 — es la más larga del curso; saltar los minutos de `docker run`/`docker ps` básicos que ya domina y quedarse con redes multi-contenedor y Harbor)
- Sesión 5 y 6 — Deployments y su laboratorio (`TZwMY8Ywbxo`, `ggm5fUzUMds`) — el concepto de auto-reparación es nuevo, pero la mecánica de `kubectl apply`/`rollout` se aprende rápido viniendo de Docker Compose
- Sesión 10 — Volúmenes/StatefulSets/Probes (`8zVfXdADOSo`, 2:06:47) — la parte de Volúmenes repite semana-04 y la de Probes se repite a fondo en la Sesión 11

**Saltar el video y leer en su lugar** (la mecánica ya la maneja como SDET y está documentada igual de bien por escrito):
- "¿Cómo hacer un Pull Request en Github?" (`F3Mn3HN5GVk`, 16:36) → leer `CONTRIBUTING.md` (ya cubre fork/branch/commit/PR paso a paso)
- "¿Cómo subir los retos del repositorio?" (`EFtqCSYzgLI`, 11:56) → leer la sección de `scripts/verificar-reto.sh` en `CONTRIBUTING.md`, que es exactamente ese flujo

## Hallazgos y riesgos

1. **El formulario de bitácora SÍ existe y funciona en upstream — la sospecha inicial no se confirmó.** `.github/ISSUE_TEMPLATE/bitacora-semanal.yml` está presente tanto en `upstream/main` como en el fork `criguex/Fundamentos-Kubernetes` (ambos con el mismo contenido, el fork solo 1 commit detrás de upstream). Evidencia de que funciona en producción: issues #173, #175, #168, #161, #148, etc. son bitácoras reales creadas con esa plantilla y cerradas automáticamente por el bot (`.github/workflows/bitacora-formulario.yml`). Sí hubo un problema real en el pasado (commit `7946093`, "simplificar esquema... para reindexar formulario en GitHub", 10-nov), ya resuelto. **No es un hallazgo bloqueante**, pero como respaldo sigue disponible la alternativa por PR: copiar `aportes-comunidad/soluciones-retos/PLANTILLA-BITACORA.md` como `bitacora.md` dentro de la carpeta semanal.

2. **No hay fecha de cierre, certificado ni evento final publicado.** Revisé README, FAQ (`recursos/faq.md`), `CONTRIBUTING.md`, Discussions (deshabilitadas: `has_discussions: false`) e issues (búsqueda por "certificado", "cronograma", "horario", "fecha" sin resultados) y las descripciones de los últimos 4 videos: ninguno menciona un cierre, certificado o evento de graduación. Toda mención de "certificado" en el repo es sobre certificados TLS, no del curso. Esto es una ausencia real de dato, no una omisión mía.

3. **Cadencia inferida, no confirmada oficialmente.** Las 11 sesiones grabadas caen en: mié 28-oct, mié 4-nov (x2 el mismo día), vie 6-nov, jue 12-nov, vie 13-nov, mié 18-nov, vie 20-nov, mié 25-nov, vie 27-nov, mié 2-dic. Patrón: ~2 sesiones por semana, casi siempre miércoles + viernes (con una excepción jueves), aproximadamente 1 módulo completo (teoría + laboratorio) cada 2 sesiones. Con ese ritmo, Semana 06 (Helm) tomaría 2 sesiones más (~viernes 4-dic y miércoles 9-dic, sin confirmar), lo que ubicaría el fin de las clases en vivo alrededor del 9-11 de diciembre — dato **estimado por patrón, no confirmado por ningún anuncio**.

4. **Ollama/IA local es siempre opcional, nunca entra en el puntaje.** Aparece en ejemplos de semana-00 (`06-ia-local-ollama`), semana-01 (`06-pod-inferencia-ia-ollama.yaml`) y semana-03 (`08-gateway-ia-ollama-modelos.yaml`, y `09-bonus-...` explícitamente marcado "Bonus"). Ninguno de los `CHALLENGE_VALIDATORS` de `scripts/generar-asistentes.js` depende de Ollama: no suma XP, se puede posponer sin riesgo para el ranking. **Trivy** aparece como buena práctica recomendada en semana-00 (`recursos/guia-trivy-seguridad.md`) pero tampoco es parte de ningún validador. **Hadolint y kubeconform no se mencionan en ningún archivo del repositorio** (`git grep` sin resultados): no son requisito de este curso, pueden haberse mezclado con otro contexto.

5. **`metrics-server` (resuelto, verificado el 2-dic por el coordinador).** Kind no lo trae por defecto (el repo lo documenta en el commit `9b8c055`), pero `setup-lab.sh` lo instaló en el clúster `kubecafe` de war: `kubectl top nodes` responde con CPU y memoria de los 3 nodos.

6. **Helm (resuelto, verificado el 2-dic por el coordinador).** `helm version --short` en war devuelve `v3.19.0`; la semana 06 tiene la herramienta lista.

7. **Inconsistencia menor de documentación**: `CONTRIBUTING.md` y `ASISTENTES.md` describen el rango `⚓ Capitán K8s` como "7 Semanas al 100%", pero el código real (`scripts/generar-asistentes.js`, línea ~941) lo otorga con `completedWeeksCount >= 6`. No afecta el plan (Cristian necesita completar las 7 de todas formas para el XP máximo), pero vale la pena saber que el bot técnicamente podría asignar el rango con 6 semanas al 100%.

8. **Las instrucciones oficiales de los laboratorios han tenido bugs y se han corregido sobre la marcha** (ej. semana-04: commits `f00ac48`, `020dc79`, `b5022f8`, `1a8df63` corrigieron pasos del propio README, no soluciones de alumnos). Antes de seguir cualquier README al pie de la letra, conviene `git fetch upstream` y comparar con la versión local, tal como se hizo para este informe.

9. **No duplicar el trabajo en curso de otros agentes**: el arnés QA de semana-00, la figura 3D Docker→Kubernetes (`~/Projects/kubecafe-qa/docs/3d/de-docker-a-kubernetes/`) y la guía de estudio de sesiones 1-2 ya existen o están en construcción en `kubecafe-qa`. Este plan los referencia pero no los reescribe.

## Definición de "hecho" por semana (con mirada QA)

Para cada semana 01-06 (semana-00 solo requiere los puntos 5-6, porque 1-4 ya los hizo el otro agente):

1. **Diagnóstico documentado**: por cada reto roto, el síntoma observado (`kubectl describe/get/logs` o `docker logs`) y la causa raíz identificada por escrito antes de tocar el archivo.
2. **Prueba positiva**: el archivo corregido pasa `scripts/verificar-reto.sh criguex semana-XX` y el recurso queda en el estado esperado (`Running`, `Bound`, `Ready`, release de Helm `deployed`, etc.), con el comando y la salida guardados como evidencia.
3. **Prueba negativa**: reaplicar (en un namespace o release aparte, nunca sobre el original de `2.reto-roto/`) la versión rota original y confirmar que efectivamente falla de la forma descrita — para demostrar que el fix no es un "parche que también hubiera pasado roto".
4. **Mutante**: cambiar un valor sano del archivo corregido (ej. otro nombre de `key`, otro puerto válido, otra indentación) y confirmar que dicho cambio hace fallar el recurso o el validador — evidencia de que el test realmente discrimina y no es un falso positivo.
5. **Evidencia y trazabilidad**: logs y capturas de los tres pasos anteriores en `kubecafe-qa/evidencias/semana-XX/`, y una fila por reto en la matriz de trazabilidad (columnas sugeridas: reto, síntoma, causa raíz, comando de diagnóstico, fix aplicado, resultado de la prueba negativa, resultado del mutante, enlace al PR).
6. **Entrega**: PR a `edwinbermudez91/Fundamentos-Kubernetes` con solo `aportes-comunidad/soluciones-retos/criguex/semana-XX/` (sin tocar `ASISTENTES.md`, `README.md` ni `asistentes.json`, que el bot actualiza solo tras el merge) y bitácora semanal enviada (formulario o `bitacora.md`).

Una semana se considera "hecha" solo cuando los 6 puntos están completos y el PR está fusionado (o al menos abierto y pasando el check automático `validar-pr-estudiante.yml`).
