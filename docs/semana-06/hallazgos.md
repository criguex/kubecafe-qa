# Hallazgos — Semana 06 (Helm)

Soluciones verificadas con `helm lint`/`helm template`, `kubectl apply --dry-run=server`, el validador oficial del curso (6/6) y, en los retos interactivos, con `helm install`/`helm test` y el flujo `install → upgrade → history → rollback` en vivo en un clúster Kind. Evidencia: `evidencias/semana-06/20261202-160852/` (33 casos PASA).

| Reto | Síntoma | Diagnóstico | Causa raíz | Arreglo | Lección |
|---|---|---|---|---|---|
| 01 chart-metadata-roto | `helm lint` falla | `helm lint` muestra el error de metadatos | `Chart.yaml` con `apiVersion`/`version` inválidos | `apiVersion: v2` y una `version` SemVer válida (`x.y.z`) | Un chart es un paquete: sus metadatos deben ser válidos antes que cualquier plantilla |
| 02 template-values-roto | La imagen no se renderiza bien | `helm template` muestra un valor vacío donde va el tag | El template usa `.Values.imagen.tag` en vez de `.Values.image.tag` | Corregir la ruta del valor a `.Values.image.tag` | Las rutas de `values` son literales: una letra distinta y el valor llega vacío |
| 03 template-indentacion-nindent | El YAML renderizado queda mal indentado | `helm template | yamllint` falla | Falta `toYaml .Values.resources | nindent N` | Agregar `toYaml ... | nindent N` con la indentación correcta | `nindent` controla la sangría de un bloque incrustado; sin él, el YAML se rompe |
| 04 service-port-mismatch | El Service no apunta al contenedor | `helm template` muestra `port`/`targetPort` que no cuadran | El puerto del Service no coincide con el `targetPort`/`containerPort` | Alinear el puerto del Service con el del contenedor | Un Service solo sirve si su `targetPort` coincide con el puerto real del Pod |
| 05 helm-hook-test-roto | `helm test` falla | El hook de prueba apunta a un host/puerto que no responde | El pod de test usa un puerto equivocado (9999) | Apuntar el test al puerto real del servicio | `helm test` es un control de calidad del chart: debe probar el servicio de verdad |
| 06 helm-cli-upgrade-rollback | El `upgrade` despliega una versión rota | `helm history` muestra la revisión mala | `values-prod` con un tag de imagen inexistente | Corregir el tag y ejecutar el flujo CLI completo | `helm rollback` permite volver a una revisión buena en segundos, como el rollback de un Deployment pero para toda la app |

## Nota de proceso

La corrida automatizada del arnés quedó interrumpida (el proceso de fondo se reinició varias veces y se detuvo a mano). La corrida completa conservada (`20261202-160852`) cubre los 6 retos con 33 casos en verde, el validador oficial en 6/6 y los chequeos estáticos. El PR #186 se basa en las soluciones verificadas con el validador oficial del curso, no solo en el arnés.
