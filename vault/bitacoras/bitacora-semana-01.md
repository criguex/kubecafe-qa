**Estado: borrador, documentada aquí, NO enviada** al formulario del curso.

# Bitácora — Semana 01 (Arquitectura de Kubernetes y Pods)

Vuelve a [[Home]]. Reto de la semana: [[semana-01]]. Fuente completa (idéntica): `docs/bitacoras/semana-01.md` y `docs/semana-01/bitacora-borrador.md`.

**Aprendizaje:** un Pod puede tener varios defectos independientes, y uno puede tapar al otro: mientras `containerPort: 80809` (fuera de rango) estuvo roto en el reto 1, el API server ni dejaba crear el Pod, así que el error de imagen inexistente ni alcanzaba a mostrarse. `Pending` casi siempre se explica en la tabla de `Events` de `kubectl describe pod`, con una de tres causas: taints/tolerations, nodeSelector/affinity o recursos.

**Lo más retador:** el reto 3 (`pod-pendiente-infinito`) — pedía `cpu: "64"` / `memory: "500Gi"`, muy por encima de lo que los 2 workers del clúster pueden dar (12 cpu / ~39Gi cada uno).

Texto completo en `docs/bitacoras/semana-01.md`.
