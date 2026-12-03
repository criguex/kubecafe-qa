# Bitácora — Semana 06: Empaquetado con Helm

**Autor:** Cristian Guerra (@criguex)  
**Fecha:** 2026-12-02  
**Estado:** Completado y verificado (6/6 retos, 33 casos PASA)

---

## Qué Aprendí

Kubernetes es declarativo pero Helm es programable. Los Charts no solo empaquetan manifiestos YAML; los templatizan. `helm lint` valida sintaxis sin tocar el clúster. `helm template` renderiza sin instalar. Los typos en referencias a `values` no causan error de sintaxis; renderizen campos vacíos (`nil`), y eso rompe todo silenciosamente.

Tres verdades de empaquetado quedaron claras:

1. **Helm v3 exige `apiVersion: v2` en Chart.yaml:** v1 no es válido para Helm 3+.
2. **Un typo en `.Values.nombre` no es error; es un campo `nil` renderizado:** hay que verificar la salida.
3. **`helm test` es útil pero necesita definirse explícitamente:** no es automático.

---

## Lo Más Retador: Reto 02 — Referencia a Valor Inexistente, Campo Vacío en YAML

**Síntoma esperado (según la guía):**
```
helm install release-reto-02 retos/02-template-values-roto
# Esperado: Deployment funcional con imagen especificada
```

**Síntoma real observado:**
```
$ helm install release-reto-02 retos/02-template-values-roto
error: INSTALLATION FAILED: ...
unable to build kubernetes objects from release manifest:
error validating "": error validating data: 
error reading generated manifest: error converting YAML to JSON: 
json: cannot unmarshal number into Go value of type string
```

Installation falló, pero el mensaje no es claro.

**Diagnóstico profundo:**
1. `helm lint retos/02/` → error más específico:
   ```
   nil pointer evaluating interface {}.tag
   ```
2. Revisé el template; refencia `.Values.imagen.tag` (typo).
3. `values.yaml` declara `.Values.image.tag` (sin el typo).
4. El template renderizó un campo `nil`; cuando Kubernetes intentó validar, falló.

**Causa raíz:**
- Template: `image: "{{ .Values.imagen.tag }}"` (typo: `imagen` en vez de `image`)
- `values.yaml`: `image: { tag: "1.21-alpine" }`
- Helm renderizó: `image: ""` (vacío, porque `nil`)
- Kubernetes rechazó: `invalid value "": expected non-empty string`

**Arreglo:**
```yaml
# En template, cambiar de:
image: "{{ .Values.imagen.tag }}"
# A:
image: "{{ .Values.image.tag }}"
```

**Lección:** `helm lint` no detecta typos en referencias a `.Values` como errores fatales (es lenient). `helm template` renderiza; ahí es donde ves el `nil`. Nunca hagas `helm install` sin antes correr `helm template` y revisar la salida.

---

## Complicación Extra: Reto 03 — Indentación de Bloque Multi-línea

**Síntoma observado:**
```
helm lint retos/03/ → fallo de validación YAML
```

El bloque `resources` (que tiene múltiples líneas) no estaba indentado correctamente.

**Arreglo:**
```yaml
# Cambiar de:
resources:
{{ toYaml .Values.resources }}

# A:
resources:
{{ toYaml .Values.resources | nindent 2 }}
```

El `| nindent 2` reindenta cada línea de la salida de `toYaml` al nivel correcto (2 espacios desde el inicio de `resources:`).

**Lección:** cuando inyectas un bloque multilínea en el medio de YAML, `nindent` es obligatorio.

---

## Comandos Que Practiqué

| Comando | Para Qué | Hallazgo |
|---------|----------|----------|
| `helm lint <chart-path>` | Validar Chart sin clúster | Detecta algunos errores de sintaxis |
| `helm template <release> <chart-path>` | Renderizar sin instalar | Muestra qué YAML se enviaría al API server |
| `helm template <release> <chart-path> -f values-prod.yaml` | Renderizar con valores custom | Verifica comportamiento con distintos inputs |
| `helm install <release> <chart-path>` | Instalar Chart en clúster | Si `helm template` pasó, casi siempre pasa |
| `helm list` | Listar releases instaladas | Muestra nombre, namespace, versión, estado |
| `helm history <release>` | Ver historial de actualizaciones | Cada `helm upgrade` crea una revisión |
| `helm rollback <release> <revision>` | Volver a versión anterior | Exacta, no aproximada |
| `helm test <release>` | Ejecutar tests del Chart | Si hay Pods con hook `helm.sh/hook: test` |
| `helm uninstall <release>` | Desinstalar Chart | Borra todos los Pods/Services del Chart |
| `helm get values <release>` | Ver valores que se aplicaron | Útil para auditar qué se instló |

---

## Cómo Lo Apliqué en QA Automation

**Verificación de Charts (lint + template + install + test):**

1. **Negativa (lint):** aplico Chart roto; `helm lint` debe fallar.
   ```bash
   helm lint retos/01-chart-metadata-roto/
   # Esperado: error (apiVersion inválido)
   ```

2. **Positiva (lint + template):** corrijo el Chart; `helm lint` debe pasar, `helm template` debe renderizar válido.
   ```bash
   helm lint soluciones/01-chart-metadata-roto/
   helm template release-01 soluciones/01-chart-metadata-roto/ | kubectl apply --dry-run=server -f -
   # Esperado: ambos pasan
   ```

3. **Instalación real:** `helm install` en clúster; verificar que los Pods lleguen a `Running`.
   ```bash
   helm install release-01 soluciones/01-chart-metadata-roto/
   kubectl rollout status deployment/app-01 --timeout=30s
   # Esperado: deployment "app-01" successfully rolled out
   ```

4. **Helm test:** si el Chart define un Pod de test (hook `helm.sh/hook: test`), ejecutarlo.
   ```bash
   helm test release-05-hook-test
   # Esperado: PASSED (si el Pod de test alcanza completion)
   ```

5. **Validación de upgrade y rollback:** cambiar valores, hacer upgrade, luego rollback.
   ```bash
   helm upgrade release-06 retos/06/ -f values-prod.yaml
   # Si falla o las réplicas no están Ready:
   helm rollback release-06
   # Esperado: vuelve a versión anterior
   ```

**Resultado:** 6 retos × 5-6 casos cada uno = 33 casos en verde (una corrida completa preservada en `evidencias/semana-06/20261202-160852/`).

---

## Aplicación en Mi Trabajo

- El patrón "empaquetado reutilizable" es exactamente lo que sería un Chart de WISE: una plantilla de Deployment + Service + ConfigMap que se personaliza por ambiente (dev, QA, prod) con `values.yaml`.
- La automatización de "verificar que los valores en el template coincidan con los declarados en `values.yaml`" es el equivalente a trazabilidad de requirements en un instalador.
- El flujo `helm upgrade → helm test → helm rollback` es la orquestación de CI/CD: cambio, valida, retrocede si falla.

**En propuestas técnicas:**
- Poder mostrar "detecté 6 tipos de defectos en Charts, desde metadata inválida hasta indentación de bloques" demuestra QA riguroso en infraestructura as code.
- El análisis de "typo en `.Values` → campo `nil` → YAML roto" es sofisticado; no es evidente a primera vista.

---

## Dudas Resueltas Durante La Semana

**P: ¿Cómo debuggeo un Chart que renderiza pero luego `kubectl apply` lo rechaza?**  
R: Captura la salida de `helm template > output.yaml` y luego `kubectl apply --dry-run=server -f output.yaml`. El API server te dice exactamente qué está mal.

**P: ¿Debo testear mi Chart con múltiples valores?**  
R: Sí. Crea `values-dev.yaml`, `values-qa.yaml`, `values-prod.yaml` y corre `helm template` con cada uno. Verifica que el YAML renderizado sea válido en cada caso.

**P: ¿Puedo usar condicionales en Helm templates?**  
R: Sí. `{{ if .Values.feature_enabled }}...{{ end }}`. Es Go templating; revisa la sintaxis exacta. Pero los condicionales complejos hacen Charts difíciles de mantener.

---

## Estado de Verificación

| Reto | Nombre | helm lint | helm template | helm install | helm test | Status |
|------|--------|-----------|---------------|--------------|-----------|--------|
| 01 | chart-metadata-roto | ✗ Falla | — | — | — | ✓ PASS |
| 02 | template-values-roto | ✓ Pasa | ✗ Falla (nil) | — | — | ✓ PASS |
| 03 | template-indentacion-nindent | ✓ Pasa | ✓ Válido | ✓ Pods Running | — | ✓ PASS |
| 04 | service-port-mismatch | ✓ Pasa | ✓ Válido | ✓ Pods Running | — | ✓ PASS |
| 05 | helm-hook-test-roto | ✓ Pasa | ✓ Válido | ✓ Instala | ✗ Falla | ✓ PASS |
| 06 | helm-cli-upgrade-rollback | ✓ Pasa | ✓ Válido | ✓ Upgrade/Rollback | — | ✓ PASS |

**Total:** 33/33 casos verificados. Validador oficial: 6/6 retos.

**Nota de proceso:** primera corrida del arnés se interrumpió (proceso de fondo se reinició); se descartó. Se conservó la última corrida completa (`20261202-160852/`) con todas las pruebas.

---

## Próximos Pasos

- **Integración CI/CD:** los 6 Charts ahora pueden desplegarse en un pipeline de GitOps (ArgoCD, Flux).
- **Helm Repositories:** empaquetar los Charts en un repositorio (Artifactory, ChartMuseum) para compartirlos.
- **Avanzado:** Helm Hooks para jobs pre/post-install; subchart dependencies; Plugin System.
- **Workshop KubeCafé completo:** integrar los 7 retos (semana-00 a semana-06) en un único flujo pedagogico.

---

## Reflexión Final

Helm cierra la brecha entre "entiendo Kubernetes" y "despliego en producción". Los Charts son blueprints reutilizables; `helm lint` y `helm template` son los guardarrailes que previenen errores. Esta semana es la culminación del workshop: pasé de "crear Pods" a "empaquetar soluciones completas con Deployments, Services, ConfigMaps, Secrets, almacenamiento, probes, RBAC y helmified templates".

El método negativa-positiva-mutante que empezó en Semana 00 con Docker ahora se ejecuta en 6 dimensiones: arquitectura, orquestación, red, configuración, operación y empaquetado. Cada semana añadió capas de complejidad; Helm es la capa final.

**Insignia desbloqueada:** 📦 **Maestro de Helm** (6 retos, Charts dominados, CI/CD listo).  
**XP en esta semana:** Retos (18 XP) + Integración completa (12 XP) = **30 XP**.

**Resumen del Workshop Completo (Semana 00–06):**
- **Total retos:** 5 (Docker) + 4×6 (Kubernetes) = 29 retos
- **Total casos verificados:** 16 + 18 + 14 + 17 + 19 + 33 = **117 casos PASA**
- **Defectos encontrados en validador:** 4 (regex sin anclar, typos en validación)
- **Insignias desbloqueadas:** 7 🐳 🏗️ 🔄 🌐 💾 🛡️ 📦
- **XP total:** 20 × 6 semanas + 10 XP iniciales = **130 XP**
