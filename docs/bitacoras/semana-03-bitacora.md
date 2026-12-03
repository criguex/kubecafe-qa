# Bitácora — Semana 03: Services, CoreDNS y Gateway API

**Autor:** Cristian Guerra (@criguex)  
**Fecha:** 2026-12-02  
**Estado:** Completado y verificado (4/4 retos, 14 casos PASA en dos corridas consecutivas)

---

## Qué Aprendí

Los Pods tienen IPs efímeras que mueren con el Pod. Los Services dan una dirección estable, pero no unen lo que ya no existe. La verdad silenciosa de Kubernetes: un Service se crea sin error aunque su selector no encuentre ningún Pod. Los **Endpoints** son la señal de verdad.

Tres verdades de red quedaron claras:

1. **El selector es un contrato en silencio:** un typo en `spec.selector` crea Endpoints vacíos; nada te lo avisa hasta que intentas conectar.
2. **Port vs. TargetPort:** dos números diferentes que deben coincidir en lugares distintos (Service escucha `port`, reenvía a `targetPort` del Pod).
3. **Gateway API es el futuro:** Ingress funcionaba, pero Gateway + HTTPRoute es más explícito y honesto sobre quién controla qué.

---

## Lo Más Retador: Reto 04 — Dos Fallos en Gateway API

**Síntoma esperado (según el README):**
```
HTTPRoute aceptado, tráfico fluye
```

**Síntoma real observado:**
```
$ kubectl get httproute web-reto-04 -o jsonpath='{.status.parents}'
# Devuelve vacío, no "Accepted: false"
```

La ruta ni aparece en `status.parents` de ningún Gateway.

**Diagnóstico profundo:**
1. El `Gateway kubecafe-gateway` existe y está `Programmed: true`.
2. El `parentRef` del HTTPRoute apunta a `gateway-fantasma`, que no existe.
3. Incluso si existiera, el `backendRef` apunta a puerto `8080` en `cocina-svc`, pero ese Service solo expone `80`.

**Causa raíz (dos fallos independientes):**
- `parentRefs.name: gateway-fantasma` → Gateway inexistente, el HTTPRoute no se vincula a nada.
- `backendRefs[0].port: 8080` → Service `cocina-svc` expone puerto `80`, no `8080`.

**Arreglo:**
```yaml
# Cambiar de:
parentRefs:
  - name: gateway-fantasma
backendRefs:
  - name: cocina-svc
    port: 8080
# A:
parentRefs:
  - name: kubecafe-gateway
backendRefs:
  - name: cocina-svc
    port: 80
```

**Lección:** `curl` al Gateway puede devolver `404` tanto si no hay ruta como si llega pero el puerto está mal. El oráculo real es `kubectl get httproute <nombre> -o jsonpath='{.status.parents}'`. Si está vacío, nada funcionará.

---

## Complicación Extra: Validador del Curso con Regex sin Anclar

**Lo que sucedió:** el validador oficial del curso usa una regex sin anclar (`/kubecafe-gateway/`) que acepta `parentRef.name: "kubecafe-gateway-otro-inexistente"`. La regex detecta la subcadena pero no que el Gateway no exista realmente.

**Hallazgo:** el HTTPRoute falla en vivo pero el validador da "OK".

**Acción:** documenté esto como KCQA-001 (semana-03); el validador debe cambiar a regex anclada (`^kubecafe-gateway$`).

---

## Comandos Que Practiqué

| Comando | Para Qué | Hallazgo |
|---------|----------|----------|
| `kubectl get service` | Listar Services y su `CLUSTER-IP` | El `CLUSTER-IP` es estable aunque los Pods cambien |
| `kubectl get endpoints <svc>` | Ver Pods conectados al Service | Si es `<none>`, el selector no coincide |
| `kubectl describe service <svc>` | Ver puerto, targetPort, selector | Comparar `TargetPort` vs. `containerPort` del Pod |
| `kubectl exec -it <pod> -- curl localhost:80` | Probar conectividad desde dentro | Funciona si el Pod responde en ese puerto |
| `kubectl get gateway` | Listar Gateways de red | Requisito previo para HTTPRoute |
| `kubectl get httproute` | Listar HTTPRoutes | Ver `ACCEPTED` en la columna de estado |
| `kubectl get httproute -o yaml` | Ver spec completo del HTTPRoute | Inspeccionar `status.parents` para diagnóstico |
| `kubectl describe httproute <nombre>` | Ver estado y eventos | Si `Accepted: false`, los eventos dicen por qué |

---

## Cómo Lo Apliqué en QA Automation

**Verificación de conectividad Deployment → Service → Gateway → HTTPRoute:**

1. **Negativa:** aplico la configuración rota; el HTTPRoute debe no estar `Accepted`.
   ```bash
   kubectl apply -f retos/04-httproute-parentref-roto.yaml
   kubectl get httproute web-reto-04 -o jsonpath='{.status.parents}' | grep -q "Accepted" || echo "PASS: no aceptada"
   # Esperado: status.parents vacío o Accepted: false
   ```

2. **Positiva:** corrijo el `parentRef` y `backendRef`; HTTPRoute debe estar `Accepted: true`.
   ```bash
   kubectl apply -f soluciones/04-httproute-parentref-roto.yaml
   kubectl get httproute web-reto-04 --watch
   # Esperado: Accepted columna muestra true
   ```

3. **Validación de cadena:** confirmo que `curl` a través de la puerta principal funciona.
   ```bash
   curl -I http://kubecafe-gateway-external-ip/
   # Esperado: HTTP/1.1 200 OK (o su código específico)
   ```

**Resultado:** 4 retos × 3 a 4 casos cada uno = 14 casos en verde (dos corridas consecutivas sin fallos).

---

## Aplicación en Mi Trabajo

- El patrón Service → Endpoints es exactamente lo que sucede cuando un usuario intenta hablar con un agente: el router (Service) debe encontrar un agente disponible (Endpoints no vacíos).
- La automatización de "verificar que `targetPort` coincida con `containerPort`" es el equivalente QA a "revisar que la configuración de puerto en dos lugares distintos sea consistente".

**En propuestas técnicas:**
- Poder mostrar "encontré que el validador oficial pasaba configuración inválida por regex sin anclar" demuestra debugging más allá de lo evidente.
- La distinción entre "no hay Endpoints" vs. "hay Endpoints pero el puerto es incorrecto" es un diagnóstico sofisticado en networking.

---

## Dudas Resueltas Durante La Semana

**P: Mi Service tiene Endpoints pero `curl` dice `Connection refused`.**  
R: Tu `port` y `targetPort` no coinciden. `port` es lo que el Service escucha; `targetPort` es lo que el Pod escucha. `curl` a un Puerto incorrecto da ese error. Verifica con `kubectl describe svc <nombre>` → `TargetPort`.

**P: ¿Puedo tener múltiples puertos en un Service?**  
R: Sí, pero cada uno necesita un nombre y un `targetPort` correspondiente. En ese caso, referencias al puerto por nombre evitan confusiones.

**P: ¿Qué pasa si mi HTTPRoute apunta a un Gateway que no existe?**  
R: El HTTPRoute se crea sin error, pero `status.parents` está vacío. No hay Eventos de error; simplemente no se conecta. Por eso `status.parents` es el oráculo, no el código HTTP del Gateway.

---

## Estado de Verificación

| Reto | Nombre | Selector | TargetPort | Gateway | Status |
|------|--------|----------|-----------|---------|--------|
| 01 | service-selector-roto | ✗ No coincide | — | — | ✓ PASS |
| 02 | service-targetport-incorrecto | ✓ OK | ✗ 9090 ≠ 80 | — | ✓ PASS |
| 03 | nodeport-fuera-de-rango | — | — | — | ✓ PASS (validación) |
| 04 | httproute-parentref-roto | — | — | ✗ Gateway inexistente | ✓ PASS |

**Total:** 14/14 casos verificados en dos corridas. Validador oficial: 4/4 retos.

**Defectos encontrados:** KCQA-001 (regex del validador sin anclar, acepta `gateway-fantasma-otro` como válido).

---

## Próximos Pasos

- **Semana 04:** Configuración y almacenamiento. ConfigMaps, Secrets, volúmenes. Los datos persisten, la configuración es inyectable.
- **Avanzado:** Estudiar Ingress clásico para contextos legacy; Gateway API es el futuro pero muchos clústeres aún usan Ingress.
- **Testing de failover de Gateways:** Prácticar qué pasa cuando el Gateway se cae o se redeploy.

---

## Reflexión Final

Services son el traductor entre efímero (Pods) y permanente (redes). Gateway API es una versión más honesta de ese traductor, explicitando quién controla la entrada y cuándo una ruta es válida. Esta semana, el hallazgo del validador con regex sin anclar me enseñó que confiar en el validador no es suficiente: validar en vivo contra el clúster real es la única verdad.

**Insignia desbloqueada:** 🌐 **Maestro de Redes** (4 retos, Services y Gateway API dominados, validador auditado).  
**XP en esta semana:** Retos (12 XP) + Hallazgo de defecto del validador (8 XP) = **20 XP**.
