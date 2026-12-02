**Estado: borrador, documentada aquí, NO enviada** al formulario del curso.

# Bitácora — Semana 03 (Services, CoreDNS y Gateway API)

Vuelve a [[Home]]. Reto de la semana: [[semana-03]]. Fuente completa (idéntica): `docs/bitacoras/semana-03.md` y `docs/semana-03/bitacora-borrador.md`.

**Aprendizaje:** un `Service` puede crearse sin ningún error y aun así no enrutar nada, por tres motivos independientes que dan el mismo síntoma superficial ("no conecta") pero piden diagnósticos distintos: selector sin coincidencia, `targetPort` distinto del puerto real, y `nodePort` fuera de rango. En Gateway API, el `HTTPRoute` tiene dos condiciones separadas (`Accepted`, `ResolvedRefs`); si el `parentRef` no resuelve, `status.parents` queda vacío en vez de mostrar `Accepted: False`.

**Lo más retador:** el reto 04 (HTTPRoute roto) — lo difícil no fue encontrar el fallo, sino decidir cómo probarlo de verdad, porque un `curl` al Gateway da 404 en dos escenarios distintos. Ver [[oraculo-funcional]].

Texto completo en `docs/bitacoras/semana-03.md`.
