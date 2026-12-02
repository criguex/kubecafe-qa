**Estado:** 6/6 retos verificados — validador oficial 6/6 y 33 casos PASA en `evidencias/semana-06/20261202-160852/` — [PR #186](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/186).

# Semana 06 — Empaquetado con Helm

Anterior: [[semana-05]]. Vuelve a [[Home]]. Esta es la última semana. Bitácora: [[bitacora-semana-06]] (borrador documentado, no enviada).

## Concepto

**Chart.yaml:** metadatos del paquete; en Helm v3, `apiVersion` debe ser `v2`, y `version`/`appVersion` deben ser SemVer real. **values.yaml:** valores por defecto que los templates referencian con `{{ .Values.<clave> }}`; un typo en el nombre de la clave no se detecta como error de sintaxis, el template renderiza ese campo vacío (`nil`). **templates/:** Go templates que Helm combina con `values.yaml` para producir el YAML final; `helm template` renderiza sin aplicar, `helm install`/`upgrade` sí aplican. **toYaml + nindent:** al inyectar un bloque multilínea hace falta `| nindent <N>` para reindentarlo al nivel correcto. Helm **no valida** que el selector/puertos del Service coincidan con las labels/containerPort reales del Deployment — es responsabilidad de quien escribe el Chart. **helm lint** valida sintaxis sin tocar el clúster; **helm history/rollback** permiten volver a una revisión anterior exacta; **helm test** (hook `helm.sh/hook: test`) corre un Pod de prueba después de instalar/actualizar.

Guía completa: `docs/guias/semana-06-helm.md`.

## Analogía KubeCafé

| Concepto técnico | En KubeCafé |
|---|---|
| Helm Chart | Kit de franquicia |
| `values.yaml` | Hoja de personalización por ciudad |
| `helm install` | Inaugurar la sucursal |
| Release + `helm history` | Bitácora de remodelaciones |
| `helm rollback` | Volver a la remodelación anterior |
| `helm test` | Inspección de calidad antes de abrir al público |

## Retos (según la guía de estudio; 4 Charts a reparar + 2 interactivos)

### Reto 01 — chart-metadata-roto

- **Síntoma:** `helm lint` falla antes de renderizar ningún template.
- **Verificado en evidencia real** (`evidencias/semana-06/20261202-160852/01-chart-metadata-roto/`): la negativa confirma que el lint del original falla; la positiva confirma `helm lint` limpio y, en vivo, `helm install` deja el Pod `Running`/`Ready`, 0 restarts; el mutante (mutar `apiVersion: v2` → `v1` con `bin/mutate_line.py`) hace que el lint vuelva a fallar — mutante detectado.
- **Causa raíz / arreglo (según la guía):** `apiVersion` debe ser `v2` para Helm v3, y `version` debe ser SemVer válido.

### Reto 02 — template-values-roto

- **Síntoma:** `helm template` renderiza el campo `image` sin su `tag` (sale vacío o `<nil>`).
- **Verificado en evidencia real:** la negativa confirma `nil pointer evaluating interface {}.tag` tanto en `helm lint` como en `helm install` real (`INSTALLATION FAILED`); la positiva confirma `helm lint` limpio.
- **Causa raíz / arreglo (según la guía):** el template referencia `.Values.imagen.tag` (typo) en vez de `.Values.image.tag`, el nombre real declarado en `values.yaml`.

### Retos 03 a 06

- **03 — template-indentacion-nindent:** bloque `resources` mal indentado al inyectarse; se corrige con `toYaml .Values.resources | nindent N`. El YAML renderizado queda válido.
- **04 — service-port-mismatch:** el puerto del Service no coincide con el `targetPort`/puerto real del contenedor; se alinea.
- **05 — helm-hook-test-roto (interactivo):** el Pod de `helm test` apunta a un puerto equivocado (9999); se corrige al puerto real del servicio y `helm test` pasa en vivo.
- **06 — helm-cli-upgrade-rollback (interactivo):** `values-prod` con un tag de imagen inexistente; se corrige y se ejecuta el flujo `helm install → upgrade → history → rollback` en vivo.

Detalle completo por reto (síntoma, diagnóstico, causa raíz, arreglo, lección) en `docs/semana-06/hallazgos.md`.

## Nota de verificación

La semana 06 está resuelta y verificada: el validador oficial del curso (`verificar-reto.sh criguex semana-06`) da **6/6 OK** y la corrida de evidencia conservada (`evidencias/semana-06/20261202-160852/`) tiene **33 casos PASA, 0 FALLA**, cubriendo los 6 retos más los chequeos estáticos y el validador oficial. El PR #186 se apoya en esa verificación.

Nota de proceso honesta ([[LINEAMIENTOS]], punto 5): la corrida automatizada del arnés quedó interrumpida (el proceso de fondo se reinició varias veces y hubo que detenerlo a mano), así que se descartaron las corridas parciales y se conservó la última completa. La verificación de fondo es el validador oficial 6/6, no solo el arnés.

## Evidencia

- Corrida completa: `evidencias/semana-06/20261202-160852/` (6 retos + estáticos + validador oficial, 33 PASA)
- Arnés: `qa/semana-06/run.sh`
- Validador oficial: `.../validador-oficial.log`, `.../evaluateUserProgress.log`

Método: el mismo de [[pruebas-negativa-positiva-mutante]] y [[trazabilidad-y-evidencia]] aplicado en las semanas 00-05.
