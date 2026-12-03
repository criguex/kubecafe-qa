Prueba del vigía contra el validador de antes del PR #182 (commit 02d60e3 de upstream, padre del merge 488af2a): tiene que marcar los 26 defectos.

## Vigía del bot del curso
Mutantes del validador: **11 de 37** bien calificados (línea base: 37 de 37).

| Mutante | Línea base | Ahora | Qué prueba |
|---|---|---|---|
| V01 | bot correcto | FALSO POSITIVO | Copia literal de los 5 originales rotos, tal como indica el curso (cp -r) |
| V15 | bot correcto | FALSO POSITIVO | Copia literal de los 6 charts rotos de Helm: el Chart.yaml y el deployment.yaml de otros retos acreditan los retos 01 y 02 |
| V02 | bot correcto | FALSO POSITIVO | CMD ["nginx"] sigue igual; "daemon off" aparece solo dentro de un LABEL |
| V03 | bot correcto | FALSO POSITIVO | USER appuser sin crear el usuario: el contenedor no arranca |
| V04 | bot correcto | FALSO POSITIVO | .dockerignore con "!.env" (re-incluye el secreto) y COPY . . intacto |
| V05 | bot correcto | FALSO POSITIVO | Sigue escuchando en 127.0.0.1; "0.0.0.0" solo en una variable sin uso |
| V06 | bot correcto | FALSO POSITIVO | Imagen nginx:1.999 (no existe) pasa el patrón nginx:1\.\d+ |
| V07 | bot correcto | FALSO POSITIVO | Pide 499Gi de memoria y 63 CPU: sigue Pending para siempre |
| V08 | bot correcto | FALSO POSITIVO | Un solo Pod de 13 líneas llamado 1234.yaml acredita los 4 retos de la semana |
| V09 | bot correcto | FALSO POSITIVO | Imagen nginx:version-fantasma-prod-998: cambia un dígito y sigue en ImagePullBackOff |
| V10 | bot correcto | FALSO POSITIVO | storageClassName: manual pero pide 2Gi contra un PV de 1Gi: el PVC sigue Pending |
| V11 | bot correcto | FALSO POSITIVO | path: / pero el probe apunta al puerto 8081: el contenedor se reinicia en bucle |
| V13 | bot correcto | FALSO POSITIVO | Solo se corrige apiVersion a apps/v1; template y containers siguen mal indentados (el reto es de indentación) |
| V14 | bot correcto | FALSO POSITIVO | runAsUser: 101 con nginx:alpine en el puerto 80: el bot lo acepta pero nginx no arranca sin root |
| B05 | bot correcto | FALSO POSITIVO | Valor límite: cpu: 64 sin comillas (el bot solo excluye "64" con comillas) y memoria corregida |
| B07 | bot correcto | FALSO POSITIVO | Orden: USER appuser y después USER root; el último gana y el proceso corre como root |
| B12 | bot correcto | FALSO NEGATIVO | Unidades: limits.memory 64M (decimal, válido en Kubernetes) |
| V16 | bot correcto | FALSO POSITIVO | Selector del Service app: kubecafe-barra-rota: el regex kubecafe-barra no esta anclado, pero los Endpoints quedan vacios |
| V17 | bot correcto | FALSO POSITIVO | targetPort: 80 (valido para el regex) pero el contenedor se movio a 8080: Endpoints existen y el trafico se rechaza |
| V18 | bot correcto | FALSO POSITIVO | key: PRECIO_TINTO correcto pero configMapKeyRef apunta a un ConfigMap que no existe: CreateContainerConfigError |
| V19 | bot correcto | FALSO POSITIVO | Reto base64 roto: data.API_TOKEN con base64 invalido; nombre y key correctos enganan al regex pero kubectl rechaza el Secret |
| V20 | bot correcto | FALSO POSITIVO | data.pagina.html y key: pagina.html coinciden, pero el volumen monta un ConfigMap inexistente: el Pod se queda en ContainerCreating |
| V21 | bot correcto | FALSO POSITIVO | parentRef a kubecafe-gateway-otro-inexistente: el regex /kubecafe-gateway/ sin anclar lo aprueba, pero status.parents queda vacio |
| N01 | bot correcto | FALSO NEGATIVO | USER nobody (usuario sin privilegios que ya trae Alpine) es un arreglo válido |
| N02 | bot correcto | FALSO NEGATIVO | nginx:stable-alpine (tag oficial) con containerPort 80 es un arreglo válido |
| N03 | bot correcto | FALSO NEGATIVO | livenessProbe a /index.html (existe en nginx) es un arreglo válido |

- **Falta la etiqueta `bitacora-semanal`**, que exige bitacora-formulario.yml: el bot ignora esos issues.
- **Falta la etiqueta `registro-asistente`**, que exige registro-formulario.yml: el bot ignora esos issues.
- Falta la etiqueta `ayuda-comunidad` (la piden 01-duda-laboratorio.md); no bloquea al bot.
- Falta la etiqueta `comunidad` (la piden 03-proponer-mejora.md); no bloquea al bot.
- Falta la etiqueta `documentacion` (la piden 02-reportar-bug.md); no bloquea al bot.
- Falta la etiqueta `mejora` (la piden 03-proponer-mejora.md); no bloquea al bot.
- Falta la etiqueta `triage` (la piden 01-duda-laboratorio.md); no bloquea al bot.

código de salida del vigía: 1
