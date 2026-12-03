# Triage de mutantes sobrevivientes (borrador por operador; la clasificación final la hace un humano)

- `01-pod-con-errores:01-pod-con-errores.yaml:30:k8s_puerto_mas_uno` (01-pod-con-errores, 01-pod-con-errores.yaml:30): `- containerPort: 80` -> `- containerPort: 81`. cambia un puerto declarado; si el oráculo de ese reto no golpea justo ese puerto, candidato a equivalente.
- `03-pod-pendiente-infinito:03-pod-pendiente-infinito.yaml:28:k8s_recurso_x100` (03-pod-pendiente-infinito, 03-pod-pendiente-infinito.yaml:28): `memory: "128Mi"` -> `memory: "12800Mi"`. multiplica el recurso x100; si sobrevive, revisar si el clúster de CI tenía capacidad de sobra.
- `04-pod-yaml-molesto:04-pod-yaml-molesto.yaml:23:k8s_puerto_mas_uno` (04-pod-yaml-molesto, 04-pod-yaml-molesto.yaml:23): `- containerPort: 80` -> `- containerPort: 81`. cambia un puerto declarado; si el oráculo de ese reto no golpea justo ese puerto, candidato a equivalente.
