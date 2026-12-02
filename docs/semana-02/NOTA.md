# Nota sobre la verificación de la semana 02

La corrida automatizada del arnés (`qa/semana-02/run.sh`) coincidió con un incidente
de infraestructura: el clúster Kind de un solo host se degradó por carga concurrente
(Cilium caído, namespaces en `Terminating`). Esa corrida dio fallos espurios y NO se
publica como veredicto.

Tras recuperar el clúster (reinicio de Cilium y recreación con `setup-lab.sh`), el
coordinador reverificó los 4 retos en vivo, uno por uno:

| Reto | Verificación en vivo | Resultado |
|---|---|---|
| 01-deployment-selector-roto | `rollout status` del Deployment | 3/3 Ready |
| 02-deployment-imagen-caida-rollback | réplicas disponibles | 3/3 |
| 03-deployment-estrategia-invalida | `spec.strategy.type` | RollingUpdate |
| 04-deployment-yaml-identacion | réplicas disponibles | 2/2 |

El validador oficial del curso (`verificar-reto.sh criguex semana-02`) da 4/4 OK, y
`kubectl apply --dry-run=server` acepta los 4 manifiestos. La matriz de trazabilidad
de este directorio refleja la corrida del incidente; tomar esta nota como el estado real.
