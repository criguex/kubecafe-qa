# Pruebas mutantes contra el validador del bot del curso

**Objeto:** `scripts/generar-asistentes.js` (`CHALLENGE_VALIDATORS`) del repo [edwinbermudez91/Fundamentos-Kubernetes](https://github.com/edwinbermudez91/Fundamentos-Kubernetes), el código que decide cuántos XP gana cada estudiante.
**Fecha:** 2 de diciembre de 2026. **Autor:** Cristian Guerra.

## Pregunta

El bot dice ✅ OK o ❌ FAIL por cada reto. ¿Ese veredicto coincide con lo que pasa de verdad cuando el archivo corre en Docker o en Kubernetes?

## Método

1. **Mutantes del validador.** Se arma una carpeta de estudiante temporal con un archivo diseñado a propósito y se evalúa con `evaluateUserProgress`, igual que en un PR. Seis familias de casos:
   - **Inyección de defectos (V):** un archivo que sigue roto pero contiene las palabras que busca el regex.
   - **Valores límite (B):** el borde exacto de cada regla.
   - **Arreglos válidos alternativos (N):** soluciones correctas escritas de otra forma.
   - **Copia literal:** la carpeta del reto copiada tal cual, como indica el curso, sin arreglar nada.
   - **Escenarios inconsistentes:** manifiestos cuyo texto engaña al regex pero cuyos recursos no se resuelven entre sí (selector que casi coincide, referencias a un ConfigMap o Secret inexistente, base64 inválido).
2. **Oráculo funcional.** Un veredicto del bot no se reporta como defecto hasta que Docker o el clúster lo confirman. Cada mutante se construyó o se aplicó en Docker 29 y en Kind v1.34 (1 control-plane, 2 workers, Cilium) y se midió su comportamiento real: estado del contenedor, `id -u`, `curl`, `kubectl get/describe`, eventos, Endpoints, reinicios, motivo de terminación, fase del PVC, error de `kubectl apply` y `--dry-run=server`.
3. **Corrección y regresión.** Se corrigieron los validadores, cada caso entró como prueba de regresión en `scripts/test-validadores.js` y se comprobó en las dos direcciones: las pruebas nuevas **fallan** con el validador original y **pasan** con el corregido.
4. **No regresión sobre estudiantes reales.** Se evaluó a los 21 estudiantes del repo con el validador original y con el corregido, y se revisó una por una cada diferencia.

Suite: [`qa/validador/mutantes.cjs`](../../qa/validador/mutantes.cjs). Oráculo: [`qa/validador/historico/`](../../qa/validador/historico/) (corridas de war, ver su README). Evidencia: [`evidencias/validador/`](../../evidencias/validador/).

## Resultado

| | Validador original | Validador corregido |
|---|---|---|
| Casos | 37 | 37 |
| Falsos positivos (aprueba algo roto) | **22** | 0 |
| Falsos negativos (rechaza algo válido) | **4** | 0 |
| Casos donde el bot acierta | 11 | 37 |

### Falsos positivos (el bot da XP y el archivo sigue roto)

| ID | Semana / reto | Mutante | Oráculo (lo que pasa de verdad) |
|---|---|---|---|
| V01 | 00 / 02 y 05 | Copia literal de los 5 originales | El README del reto 02 ya trae `APP_SECRET_TOKEN` y `-e`; el `app.py` de los retos 02 a 04 ya escucha en 0.0.0.0:8080. Ambos retos quedan aprobados sin tocarlos |
| V02 | 00 / 01 | `CMD ["nginx"]` igual; "daemon off" en un `LABEL` | Contenedor `exited 0` |
| V03 | 00 / 03 | `USER appuser` sin crear el usuario | `unable to find user appuser`, no arranca |
| V04 | 00 / 04 | `.dockerignore` con `!.env` y `COPY . .` | `.env` presente en la imagen con 4 credenciales |
| V05 | 00 / 05 | `HOST = "127.0.0.1"`; `"0.0.0.0"` en una variable sin uso | `curl` desde el host: `000` |
| B07 | 00 / 03 | `USER appuser` y luego `USER root` | `id -u` = 0 |
| V06 | 01 / 01 | `nginx:1.999` | `ImagePullBackOff` |
| V07 | 01 / 03 | 499Gi y 63 CPU | `Pending`: `Insufficient cpu` |
| B05 | 01 / 03 | `cpu: 64` sin comillas | `Pending`: `Insufficient cpu` |
| V08 | 01 / 01-04 | Un solo Pod de 13 líneas llamado `1234.yaml` | Acredita los 4 retos; ninguno se arregló |
| V09 | 02 / 02 | `version-fantasma-prod-998` | `ImagePullBackOff`, 0 réplicas disponibles |
| V13 | 02 / 04 | Solo `apiVersion: apps/v1`; la indentación sigue rota | `kubectl apply`: `unknown field "containers", unknown field "template"` |
| V16 | 03 / 01 | Selector `app: kubecafe-barra-rota` (el regex `kubecafe-barra` no está anclado) | `Endpoints` del Service vacíos |
| V17 | 03 / 02 | `targetPort: 80` válido, pero el contenedor se movió a 8080 | `curl` al Service sin respuesta |
| V18 | 04 / 01 | `key: PRECIO_TINTO` correcta, pero el ConfigMap referenciado no existe | Pod no llega a Running (`ContainerCreating`/`CreateContainerConfigError`) |
| V19 | 04 / 02 | Reto base64-roto: `data.API_TOKEN` con base64 inválido, nombre y key correctos | `kubectl apply`: `illegal base64 data at input byte 2`; el Secret no se crea |
| V20 | 04 / 05 | `data.pagina.html` y `key: pagina.html` coinciden, pero el volumen monta un ConfigMap inexistente | Pod atascado en `ContainerCreating` |
| V21 | 03 / 04 | `parentRef` a `kubecafe-gateway-otro-inexistente` (el regex `/kubecafe-gateway/` no está anclado) | `status.parents` del HTTPRoute vacío (Gateway inexistente) |
| V10 | 04 / 03 | `storageClassName: manual` con 2Gi contra un PV de 1Gi | PVC `Pending`; control con 1Gi: `Bound` |
| V11 | 05 / 01 | `path: /` y el probe al puerto 8081 | `CrashLoopBackOff`, `Liveness probe failed ... connection refused` |
| V14 | 05 / 03 | `runAsUser: 101` con `nginx:alpine` | `CrashLoopBackOff`: `mkdir "/var/cache/nginx/client_temp": Permission denied` |
| V15 | 06 / 01 y 02 | Copia literal de los 6 charts | El `Chart.yaml` y el `deployment.yaml` de otros retos acreditan los retos 01 y 02 |

### Falsos negativos (el bot rechaza un arreglo válido)

| ID | Semana / reto | Arreglo | Oráculo |
|---|---|---|---|
| N01 | 00 / 03 | `USER nobody` | Corre con UID 65534 y `curl` 200 |
| N02 | 01 / 01 | `nginx:stable-alpine` | `Running`, `Ready` |
| N03 | 05 / 01 | `livenessProbe` a `/index.html` | `Ready`, 0 reinicios |
| B12 | 05 / 02 | `limits.memory: 64M` (unidad decimal) | Estable |

### Valores límite donde el bot ya acierta

- **nodePort:** 29999 y 32768 rechazados; 30000 y 32767 aceptados.
- **Memoria (reto OOM):** barrido fino en Kind: el proceso del reto se cae hasta 27Mi (OOMKilled) y es estable desde 28Mi. El bot exige 32Mi; rechazar 28–31Mi es un margen de seguridad razonable, porque el consumo cambia según el runtime y la arquitectura. Se mantiene y queda documentado; no se cuenta como defecto.
- **N05** (semana 04 / reto 01 resuelto con `key: MONEDA`, que sí existe): el bot lo acepta, correcto.

## Defectos del proceso de prueba del curso

- **KCQA-VAL-01. El smoke test aísla cada reto.** `test-validadores.js` filtra los archivos por `${id}-` y llama a `validate()` sin `weekPath`, así que nunca prueba lo que de verdad sube un estudiante (`cp -r` de toda la carpeta). Por eso no detectaba V01 ni V15. Corregido: el test simula la copia literal de cada semana y suma 23 casos de regresión.
- **KCQA-VAL-02. Rango Capitán: la documentación y el código no coinciden.** `ASISTENTES.md` y `CONTRIBUTING.md` dicen 7 semanas; el código exige `completedWeeksCount >= 6`. Se reporta y no se corrige, porque la decisión es del instructor.

## Corrección propuesta (PR al curso)

| Defecto | Cambio |
|---|---|
| Crédito cruzado (`/0?1/` suelto, archivos de otro reto) | `belongsToReto()` busca el número como token en el primer segmento de la ruta; cada validador mira solo su propia carpeta |
| Palabras en lugar de comportamiento | Se comparan cantidades (`toMiB`, `toCores`), el último `USER`, la línea real que arranca el proceso, tags de nginx que existen, la indentación del Deployment, que el PVC quepa en el PV y que el probe apunte al puerto del contenedor |
| Referencias cruzadas (semanas 03 y 04) | El selector del Service apunta a un workload real; el targetPort existe como containerPort; configMapKeyRef, secretKeyRef y el volumen configMap resuelven contra un recurso del archivo; el Secret `data:` es base64 válido; el `parentRef` del HTTPRoute apunta exactamente a `kubecafe-gateway` |
| Smoke test | Simulación de la copia literal + 23 casos de regresión |

## No regresión sobre los 21 estudiantes

18 quedan igual. Tres pierden el reto 05 de la semana 00, y en los tres el bot original daba crédito a un reto que no funciona:

- **Uno no tiene carpeta del reto 05:** el crédito venía del `app.py` de los retos 02 y 03.
- **Dos tienen la carpeta, pero con el comando del propio reto** (`docker run -p 8080:8080` y `curl localhost:8080`) **el `curl` devuelve `000`:** uno sigue en `127.0.0.1` y el otro dejó la app en el puerto 5000.

Ningún estudiante de las semanas 01 a 06 cambia. Los nombres no se publican aquí; el instructor puede reproducir la comparación con el validador original y el corregido.

## Nota de infraestructura (no es del curso)

La verificación con el oráculo se hizo en un clúster Kind de un solo host. La carga concurrente de varias pruebas a la vez degradó el CNI (Cilium) y dejó namespaces en `Terminating`; se recuperó reiniciando Cilium y liberando esos namespaces. No afecta a los hallazgos (cada uno se confirmó antes), pero es un recordatorio: las corridas contra un Kind compartido deben ser secuenciales.

## Performance / ReDoS

Se alimentó cada validador con entradas adversarias crecientes (hasta archivos de ~1MB) para buscar backtracking catastrófico (`qa/validador/redos.cjs`). **No se encontró ReDoS:** los regex son lineales sobre entradas realistas. El único caso que se desvía, `04-volumen-mountpath-roto`, llega a ~100ms solo con un archivo sintético de miles de nombres idénticos de varios KB cada uno (comparación de cadenas O(n·longitud)); con nombres normales un archivo de 1MB se evalúa en ~11ms. No es explotable para colgar el runner; se deja anotado como nota de rendimiento, no como defecto.
