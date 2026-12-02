# Matriz de trazabilidad — Semana 06 (Helm)

Corrida de referencia: `evidencias/semana-06/20261202-160852/` — 33 casos PASA, 0 FALLA.
Validador oficial del curso: `scripts/verificar-reto.sh criguex semana-06` → 6/6 OK.

| REQ | Reto | Casos (negativa / positiva / mutante + estáticos) | Evidencia | Estado |
|---|---|---|---|---|
| El chart debe tener metadatos válidos | 01-chart-metadata-roto | lint falla con el original; lint pasa con el arreglo; mutante vuelve a fallar | `20261202-160852/01-chart-metadata-roto/` | PASA |
| La imagen debe renderizar con la ruta correcta de values | 02-template-values-roto | template vacío con el original; correcto con el arreglo; mutante detectado | `.../02-template-values-roto/` | PASA |
| El YAML renderizado debe ser válido (nindent) | 03-template-indentacion-nindent | yamllint falla; pasa con nindent; mutante detectado | `.../03-template-indentacion-nindent/` | PASA |
| El Service debe apuntar al puerto del contenedor | 04-service-port-mismatch | puertos no cuadran; alineados; mutante detectado | `.../04-service-port-mismatch/` | PASA |
| helm test debe probar el servicio real | 05-helm-hook-test-roto | test falla; pasa; mutante detectado | `.../05-helm-hook-test-roto/` | PASA |
| El flujo install/upgrade/history/rollback debe funcionar | 06-helm-cli-upgrade-rollback | upgrade rota; corregida; rollback a revisión buena | `.../06-helm-cli-upgrade-rollback/` | PASA |
| Validador oficial 6/6 | todos | `verificar-reto.sh` + `evaluateUserProgress` | `.../validador-oficial.log`, `.../evaluateUserProgress.log` | PASA |

Resumen: 33 PASA, 0 FALLA.
