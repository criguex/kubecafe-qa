**Estado: borrador, documentada aquí, NO enviada** al formulario del curso.

# Bitácora — Semana 02 (Deployments, réplicas y autorreparación)

Vuelve a [[Home]]. Reto de la semana: [[semana-02]]. Fuente completa: `docs/bitacoras/semana-02.md`.

**Aprendizaje:** un Deployment es un contrato de estado deseado, no una orden de una sola vez. Si la etiqueta del `template` no coincide con el `selector.matchLabels`, el Deployment no reconoce sus propios Pods; si la estrategia o la indentación están mal, el API server rechaza el objeto antes de que exista cualquier réplica.

**Lo más retador:** el reto 2 (imagen caída y rollback) — con `maxUnavailable` bien puesto, las réplicas sanas siguen sirviendo mientras el rollout nuevo no avanza.

**Duda para revisar en clase:** confirmar en vivo el detalle de `maxSurge`/`maxUnavailable` durante un rollout atascado (se verificó tras el incidente de infraestructura de esta semana — ver [[semana-02]] — y se quiere repetir con calma).

Texto completo en `docs/bitacoras/semana-02.md`.
