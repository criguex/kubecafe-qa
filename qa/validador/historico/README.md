# Oráculos de la caza del validador (2 y 3 de diciembre)

Estos siete scripts son las corridas exploratorias con las que se confirmó en Docker y en Kind cada defecto de [`docs/validador/informe.md`](../../../docs/validador/informe.md). Se guardan tal como se corrieron, porque son la evidencia del método, pero **no son portables**: suponen el clúster `kind-kubecafe` de war, rutas de war (`/root/k8s/...`, `/mnt/c/Users/...`) y un `dump.tgz` con los archivos de cada mutante.

| Script | Mutantes que mide | Qué agrega |
|---|---|---|
| `oraculo.sh` | V02–V07, V09–V12, N01–N03, OOM | Primera pasada: Docker (semana 00) y Kind (semanas 01 a 05) |
| `oraculo2.sh` | V12 (OOM), V10 | Barrido fino del límite de memoria de 25 a 30 Mi para ubicar el umbral del OOMKilled, y control de V10 con 1Gi, que debe quedar `Bound` |
| `oraculo3.sh` | V13, V14, B05, B07, B12, OOM | Mutantes agregados después de la primera pasada |
| `orac4.sh` | V16–V20, N06 | Segunda tanda de mutantes (`dump2.tgz`) |
| `orac5.sh` | V18, V20, N06 | Repite esos tres con namespaces únicos por corrida y 55 s de espera |
| `orac6.sh` | N06 | Aísla el falso negativo del `targetPort` con `rollout status` |
| `orac7.sh` | N06 | Lee el evento `FailedScheduling` y la condición `PodScheduled` para ver por qué el Pod no se programaba |

Los resultados de estas corridas están en [`evidencias/validador/`](../../../evidencias/validador/).

## Cómo se generaba el `dump.tgz`

```bash
DUMP=/tmp/dump FORK=~/k8s/Fundamentos-Kubernetes node qa/validador/mutantes.cjs
tar -czf dump.tgz -C /tmp/dump .
```

`mutantes.cjs` escribe en `$DUMP/<id>/` los archivos exactos de cada mutante; el oráculo los copia sobre el reto original y los construye o aplica. N06 no está en `mutantes.cjs` y no quedó registrado cómo se armó `dump2.tgz`: esa parte no se puede regenerar tal cual.

## Qué se puede reproducir sin war

- El veredicto del bot para cada mutante, sin clúster: `FORK=<clon del curso> node qa/validador/mutantes.cjs` y `node qa/validador/mutantes-extra.cjs`.
- El comportamiento real de los retos: la suite pytest-bdd de `tests/`, que corre en GitHub Actions con Kind (semanas 01 a 06) y con Docker (semana 00).
