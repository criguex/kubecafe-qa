# Proyecto Final: mutantes del chart y triage

Los escenarios de [`proyecto_final.feature`](../../tests/features/proyecto_final.feature) instalan el chart real del curso en Kind con Cilium. Cada mutante es una copia del chart con un defecto puesto (definidos en `tests/screenplay/k8s_extra_proyecto_final.py`, con el diff en la bitácora de cada caso).

| Mutante | Qué cambia | Oráculo que lo mata | Estado |
|---|---|---|---|
| `sin-allow-caja-to-db` | quita la NetworkPolicy `allow-caja-to-db-only` | `helm install --wait` vence y la Caja no tiene réplicas listas (la base queda inalcanzable bajo default-deny) | muerto |
| `sin-pvc` | cambia `volumeClaimTemplates` por un `emptyDir` | tras borrar `bodega-db-0` el pedido desaparece y no existe el PVC | muerto |
| `caja-como-root` | `runAsUser: 0` en la Caja | PSS restricted la rechaza y el Release no queda Ready | muerto |
| `sin-default-deny` | quita la NetworkPolicy `default-deny-all` | un Pod de otro namespace alcanza un Pod del Release sin política propia | muerto |
| `hpa.enabled=false` | sin HPA | misma carga de CPU en el Barista: sigue en 1 réplica y no existe el HPA (con HPA llegó a 4) | muerto |
| `serviceMonitor.enabled=false` | sin ServiceMonitor | Prometheus no tiene el target `kubecafe-caja-monitor` (con el ServiceMonitor, `up`) | muerto |
| `gateway.gatewayName=gateway-fantasma` | parentRef roto | el HTTPRoute no queda Accepted y la ruta responde 404 (con el parentRef correcto, 200) | muerto |

Los tres últimos pertenecen al bonus Producción (`proyecto_final_produccion.feature`, corrida `evidencias/semana-pfp/`).

## Sobreviviente a un oráculo

`sin-default-deny` sobrevive al oráculo de «intruso a :5432 con timeout» (escenario `@sobreviviente`): la base sigue protegida por `allow-caja-to-db-only` (que selecciona al Pod de la base para Ingress) y por `allow-dns-egress` (que selecciona a todos los Pods para Egress), así que ese oráculo no distingue la presencia de `default-deny-all`. Clasificación: equivalente para ese oráculo por defensa en profundidad, no equivalente para el chart: el oráculo de ingreso entre namespaces lo mata. El escenario queda en la suite con su resultado real para que el hallazgo no se oculte.

## Hallazgo del arnés

El primer intento de «sin la Caja helm test falla» pasó en falso: `rollout status` vuelve antes de que los Pods de la Caja terminen y el Pod de `helm test` aún los alcanzaba. El oráculo se corrigió esperando a que los Pods desaparezcan (`kubectl wait --for=delete`), no relajando la aserción.
