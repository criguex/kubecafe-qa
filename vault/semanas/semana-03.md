**Estado:** resuelto — 4/4 retos, 14 PASA / 0 FALLA (dos corridas consecutivas) — [PR #183](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/183)

# Semana 03 — Services, CoreDNS y Gateway API

Anterior: [[semana-02]]. Vuelve a [[Home]]. Siguiente: [[semana-04]]. Bitácora: [[bitacora-semana-03]].

## Concepto

La IP de un Pod es efímera; un **Service** da una dirección estable que no cambia aunque los Pods de atrás sí cambien. Tipos: `ClusterIP` (interno), `NodePort` (rango `30000-32767` en todos los nodos), `LoadBalancer`. El Service encuentra sus Pods por `spec.selector`, igual que un Deployment; si no coincide con ninguna etiqueta, `kubectl get endpoints` muestra `<none>`. `port` es el puerto que expone el Service, `targetPort` el puerto real del contenedor — si no coinciden, hay Endpoints pero las conexiones fallan. **Gateway API** (`Gateway` + `HTTPRoute`) es el sucesor del `Ingress`: el `Gateway` administra la entrada, el `HTTPRoute` decide el enrutamiento y declara su `Gateway` padre vía `parentRefs` y su backend vía `backendRefs`, expuestos en `status.parents[].conditions` (`Accepted`, `ResolvedRefs`).

Guía completa: `docs/guias/semana-03-services.md`.

## Analogía KubeCafé

| Concepto técnico | En KubeCafé |
|---|---|
| `Service` (`ClusterIP`) | Mesero de barra fija |
| `Service` (`NodePort`) | Ventanilla directa en la fachada |
| `Endpoints` | Lista real de baristas conectados |
| CoreDNS | Directorio telefónico interno |
| `Gateway` | Puerta principal |
| `HTTPRoute` | Recepcionista |

## Retos

### Reto 01 — service-selector-roto

- **Síntoma:** `kubectl get endpoints barra-svc` → `<none>`, aunque el Deployment tiene 2/2 Pods `Running`.
- **Diagnóstico:** `kubectl describe svc barra-svc` → `Selector: app=barra-equivocada`; los Pods reales llevan `app=kubecafe-barra`.
- **Causa raíz:** el selector del Service quedó escrito como `barra-equivocada` en vez de `kubecafe-barra`.
- **Arreglo:** `spec.selector.app` → `kubecafe-barra`.
- **Lección:** un Service no valida en ningún momento que su selector "tenga sentido"; se crea sin error aunque apunte a cero Pods. Equivalente en producción: un typo en un selector (o una etiqueta que cambia en un refactor) deja un microservicio sin tráfico de forma silenciosa — sin error, sin evento, solo timeouts aguas arriba.

### Reto 02 — service-targetport-incorrecto

- **Síntoma:** el Service sí tiene Endpoints, pero `curl` falla con `Connection refused`.
- **Diagnóstico:** `TargetPort: 9090/TCP`, pero el contenedor expone `80`.
- **Causa raíz:** `targetPort: 9090` no coincide con el `containerPort: 80` real de nginx.
- **Arreglo:** `targetPort` → `80`.
- **Lección:** "Endpoints no vacíos" no es prueba de que el Service funcione; hay dos fallas distintas con el mismo síntoma superficial pero diagnósticos diferentes (reto 01: sin Endpoints; reto 02: Endpoints con el puerto equivocado).

### Reto 03 — nodeport-fuera-de-rango

- **Síntoma:** `kubectl apply` rechaza el Service completo.
- **Diagnóstico:** `provided port is not in the valid range. The range of valid ports is 30000-32767`.
- **Causa raíz:** `nodePort: 8080` fuera del rango permitido.
- **Arreglo:** `nodePort` → `30090`.
- **Lección:** a diferencia de los retos 01 y 02, este es un fallo de validación de esquema: el API server rechaza el objeto antes de crear nada.

### Reto 04 — httproute-parentref-roto

- **Síntoma:** `kubectl get httproute ... -o jsonpath='{.status.parents}'` devuelve **vacío**, no solo `Accepted: False`.
- **Diagnóstico:** el único Gateway real es `kubecafe-gateway`; `gateway-fantasma` no existe. Además, `cocina-svc` expone el puerto `80`, no el `8080` del `backendRef`.
- **Causa raíz (dos fallos independientes):** `parentRefs.name` apunta a un Gateway inexistente; `backendRefs[0].port` apunta a un puerto que el Service no tiene.
- **Arreglo:** `parentRefs.name` → `kubecafe-gateway`; `backendRefs[0].port` → `80`.
- **Lección:** cuando el `parentRef` no resuelve, el HTTPRoute ni aparece en `status.parents` de ningún Gateway. Un `curl` al Gateway no es prueba confiable: Envoy devuelve `404` tanto si no hay ruta como si la ruta llega pero el backend no tiene ese path. La señal confiable es `status.parents`, no el código HTTP crudo.

## Defecto encontrado en el validador del curso

**KCQA-001 (semana-03):** el validador del reto 04 aprueba un `parentRef` a un Gateway inexistente si su nombre simplemente *contiene* la subcadena `"kubecafe-gateway"` (regex `/kubecafe-gateway/` sin anclar). Con `parentRefs: [{name: "kubecafe-gateway-otro-inexistente"}]`, el validador devuelve `true` aunque ese Gateway no exista y el `HTTPRoute` real quede sin ningún `parentRef` resuelto. Severidad media, confirmado offline (contra el código del validador) y en vivo (contra el clúster real). Detalle en `docs/semana-03/defectos.md` y resumen en [[validador-26-bugs]] (caso V21).

**Nota de entorno (no es defecto del curso):** el clúster Kind no tenía ningún `CiliumLoadBalancerIPPool`, así que el Gateway quedó con `Programmed: False` / sin `EXTERNAL-IP`; la verificación del enlace HTTPRoute↔Gateway↔Service se hizo contra la `ClusterIP` interna que Cilium sí crea.

## Evidencia y trazabilidad

- Hallazgos: `docs/semana-03/hallazgos.md` · Defectos: `docs/semana-03/defectos.md` · Matriz: `docs/semana-03/matriz-trazabilidad.md`
- Evidencia: `evidencias/semana-03/20261202-141345/` (reproducción del defecto del validador en `99-hallazgo-validador-gateway-substring/`). `docs/semana-03/hallazgos.md` cita además una corrida `20261202-140612` con el mismo resultado (14/14 PASA) que no quedó guardada en `evidencias/` de este repo; solo se referencia aquí la carpeta que sí existe.

Método: [[pruebas-negativa-positiva-mutante]] y [[oraculo-funcional]] (status.parents de la API como oráculo, no el código HTTP).
