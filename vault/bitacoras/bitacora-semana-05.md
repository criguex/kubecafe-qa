**Estado: borrador, documentada aquí, NO enviada** al formulario del curso.

# Bitácora — Semana 05 (Salud, Límites y Seguridad)

Vuelve a [[Home]]. Reto de la semana: [[semana-05]]. Fuente completa (idéntica): `docs/bitacoras/semana-05.md` y `docs/semana-05/bitacora-borrador.md`.

**Aprendizaje:** aprendí a leer el estado real de un Pod más allá de `Running`/`Ready` (`restartCount`, `lastState.terminated.reason`, `waiting.reason`) para distinguir un probe mal apuntado, un OOMKilled por límite bajo y un rechazo de admisión por `securityContext`, y a verificar permisos RBAC con `kubectl auth can-i --as=` en vez de leer el YAML y asumir.

**Lo más retador:** el reto de RBAC (04) — el nombre y la pista del reto sugerían que el `RoleBinding` también estaba mal enlazado, pero el único fallo real estaba en las reglas (`resources`/`verbs`) del `Role`.

**Duda (no bloqueante):** si el curso prefiere que el validador acepte cualquier ruta real (no solo `path: /`) para el reto 01 — reportado en [[validador-26-bugs]] como KCQA-S05-01.

Texto completo en `docs/bitacoras/semana-05.md`.
