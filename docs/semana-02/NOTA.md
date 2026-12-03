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
`kubectl apply --dry-run=server` acepta los 4 manifiestos.

## Corrida completa del 2 de diciembre en la noche

Con el clúster sano se corrió el arnés completo, solo contra `kind-kubecafe` (con un
`KUBECONFIG` propio, para no depender del contexto activo de la máquina):

1. `evidencias/semana-02/20261202-221927/`: 16 PASA, 1 FALLA, 1 INFO. La FALLA no era de la
   solución sino del arnés: en el mutante del reto 02 la lógica estaba invertida y marcaba
   "CUMPLE" cuando el rollout no terminaba. El `mutante.log` de esa corrida muestra que el
   mutante sí murió: 0/3 disponibles, `ErrImagePull` y `timed out waiting for the condition`.
   Se corrigió la línea 308 de `qa/semana-02/run.sh`. Lo más probable es que el error ya
   estuviera en la corrida del incidente y quedara escondido entre los fallos atribuidos al
   clúster.
2. `evidencias/semana-02/20261202-222806/`: 17 PASA, 0 FALLA, 1 INFO, con el arnés corregido.
   La matriz de trazabilidad de este directorio es la de esta corrida.

Las dos corridas se conservan: la primera es la evidencia del error en la prueba y de su
corrección.
