**Estado: borrador, NO enviada.**

# Bitácora — Semana 06 (Helm)

Borrador documentado en `docs/bitacoras/semana-06.md` (primera persona, sin emojis). Queda solo documentada, como las demás; el envío por el formulario lo decide Cristian ([[LINEAMIENTOS]], punto 9).

- **Aprendizaje:** Helm empaqueta los manifiestos en un chart con perillas (`values.yaml`) para personalizar cada despliegue sin reescribir nada.
- **Lo más retador:** el `nindent` (la indentación del bloque de recursos al renderizar) y el flujo CLI de `upgrade`/`rollback`.
- **Aplicación en QA:** probar el rollback a propósito: desplegar una versión mala, verla en `helm history` y revertir con `helm rollback`.

Ver la bitácora completa en `docs/bitacoras/semana-06.md`. Semana asociada: [[semana-06]].
