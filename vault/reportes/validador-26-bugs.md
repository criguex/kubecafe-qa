# Validador del bot: 26 defectos encontrados

Vuelve a [[Home]]. Resume: `docs/validador/informe.md`. Método: [[pruebas-negativa-positiva-mutante]], [[oraculo-funcional]]. Reportado como: [issue #181](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/issues/181), arreglo en [PR #182](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/182).

## Objeto de la prueba

`scripts/generar-asistentes.js` (`CHALLENGE_VALIDATORS`) del repo del curso — el código que decide cuántos XP gana cada estudiante por cada reto.

## Pregunta

El bot dice OK o FAIL por cada reto. ¿Ese veredicto coincide con lo que pasa de verdad cuando el archivo corre en Docker o en Kubernetes?

## Método (resumen)

1. **Mutantes del validador:** 37 casos (`qa/validador/mutantes.cjs`) en seis familias — inyección de defectos, valores límite, arreglos válidos alternativos, copia literal, escenarios inconsistentes, y el smoke test oficial.
2. **Oráculo funcional:** cada mutante se construyó o aplicó en Docker 29 y Kind v1.34 (1 control-plane, 2 workers, Cilium), midiendo comportamiento real (ver [[oraculo-funcional]]).
3. **Corrección y regresión:** los validadores corregidos entraron como prueba de regresión en `scripts/test-validadores.js`, confirmando que las pruebas nuevas fallan con el validador original y pasan con el corregido.
4. **No regresión:** se evaluó a los 21 estudiantes del repo con el validador original y el corregido, revisando cada diferencia una por una.

## Resultado

| | Validador original | Validador corregido |
|---|---|---|
| Casos | 37 | 37 |
| Falsos positivos (aprueba algo roto) | **22** | 0 |
| Falsos negativos (rechaza algo válido) | **4** | 0 |
| Casos donde el bot acierta | 11 | 37 |

### Falsos positivos más relevantes (el bot da XP y el archivo sigue roto)

| ID | Semana / reto | Mutante | Lo que pasa de verdad |
|---|---|---|---|
| V01 | 00 / 02 y 05 | Copia literal de los 5 originales, sin tocar nada | El README del reto 02 ya trae las palabras que busca el regex; el `app.py` de los retos 02-04 ya escucha en 0.0.0.0:8080. Ambos retos quedan aprobados sin arreglar nada |
| V03 | 00 / 03 | `USER appuser` sin crear el usuario | `unable to find user appuser`, el contenedor no arranca |
| V04 | 00 / 04 | `.dockerignore` con `!.env` (lo reincluye) | `.env` presente en la imagen con 4 credenciales |
| V08 | 01 / 01-04 | Un solo Pod de 13 líneas llamado `1234.yaml` | Acredita los 4 retos de la semana; ninguno se arregló |
| V16 | 03 / 01 | Selector `app: kubecafe-barra-rota` | `Endpoints` del Service vacíos (regex `kubecafe-barra` sin anclar) |
| V21 | 03 / 04 | `parentRef` a `kubecafe-gateway-otro-inexistente` | `status.parents` del HTTPRoute vacío — ver [[semana-03]] |
| V19 | 04 / 02 | `data.API_TOKEN` con base64 inválido | `kubectl apply` falla: `illegal base64 data at input byte 2` |
| V15 | 06 / 01 y 02 | Copia literal de los 6 charts | El Chart.yaml/deployment.yaml de otros retos acredita los retos 01 y 02 |

### Falsos negativos (el bot rechaza un arreglo válido)

| ID | Semana / reto | Arreglo | Lo que pasa de verdad |
|---|---|---|---|
| N01 | 00 / 03 | `USER nobody` | Corre con UID 65534 y `curl` 200 |
| N02 | 01 / 01 | `nginx:stable-alpine` | `Running`, `Ready` |
| N03 | 05 / 01 | `livenessProbe` a `/index.html` | `Ready`, 0 reinicios — ver [[semana-05]] |
| B12 | 05 / 02 | `limits.memory: 64M` (unidad decimal) | Estable |

## Defectos del proceso de prueba del curso (no del contenido, del arnés de verificación)

- **KCQA-VAL-01:** `test-validadores.js` filtraba archivos por `${id}-` y llamaba `validate()` sin `weekPath`, así que nunca probaba lo que de verdad sube un estudiante (`cp -r` de toda la carpeta). Corregido: el test simula la copia literal de cada semana, suma 23 casos de regresión.
- **KCQA-VAL-02:** `ASISTENTES.md`/`CONTRIBUTING.md` dicen 7 semanas para el rango Capitán; el código exige `completedWeeksCount >= 6`. Reportado, no corregido — decisión del instructor.

## Corrección propuesta (en el PR)

| Defecto | Cambio |
|---|---|
| Crédito cruzado entre retos | `belongsToReto()` busca el número como token en el primer segmento de la ruta; cada validador mira solo su propia carpeta |
| Palabras en lugar de comportamiento | Se comparan cantidades reales (MiB, cores), el último `USER`, la línea real que arranca el proceso, tags de nginx que existen, indentación real del Deployment, que el PVC quepa en el PV, que el probe apunte al puerto del contenedor |
| Referencias cruzadas (semanas 03 y 04) | El selector del Service apunta a un workload real; el targetPort existe como containerPort; las referencias a ConfigMap/Secret/volumen resuelven contra un recurso del archivo; el Secret es base64 válido; el `parentRef` del HTTPRoute apunta exactamente a `kubecafe-gateway` |
| Smoke test | Simulación de la copia literal + 23 casos de regresión |

## No regresión sobre los 21 estudiantes reales

18 quedan igual. Tres pierden el reto 05 de la semana 00 (en los tres casos el bot original daba crédito a algo que no funciona: uno sin carpeta del reto, dos con `curl` devolviendo `000` en el puerto real). Ningún estudiante de las semanas 01-06 cambia. Los nombres no se publican; el instructor puede reproducir la comparación.

## Performance / ReDoS (revisado aparte)

Se alimentó cada validador con entradas adversarias de hasta ~1MB buscando backtracking catastrófico (`qa/validador/redos.cjs`). No se encontró ReDoS explotable; detalle en [[oraculo-funcional]].

## Fuentes

- Informe completo: `docs/validador/informe.md`
- Suite de mutantes: `qa/validador/mutantes.cjs`
- Oráculos: `qa/validador/historico/` (ver su README)
- Evidencia: `evidencias/validador/`
