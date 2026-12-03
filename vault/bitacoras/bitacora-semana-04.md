**Estado: borrador, documentada aquí, NO enviada** al formulario del curso.

# Bitácora — Semana 04 (ConfigMaps, Secrets, Volumes y PV/PVC)

Vuelve a [[Home]]. Reto de la semana: [[semana-04]]. Fuente completa (idéntica): `docs/bitacoras/semana-04.md` y `docs/semana-04/bitacora-borrador.md`.

**Aprendizaje:** "la clave está mal" produce síntomas distintos según dónde vive esa clave: en una variable de entorno deja `CreateContainerConfigError` (el Pod existe, el contenedor no se crea); dentro de un volumen `configMap` deja `ContainerCreating` indefinido (el kubelet nunca termina de montar, el único rastro queda en `Events`). Un `PersistentVolume` estático exige que `storageClassName`, `accessModes` y capacidad coincidan exactamente con el PVC para enlazar.

**Lo más retador:** diferenciar los cuatro "sabores" de fallo de esta semana (ver detalle en `docs/bitacoras/semana-04.md`).

Texto completo en `docs/bitacoras/semana-04.md`.
