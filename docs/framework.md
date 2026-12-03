# El framework de pruebas: pytest-bdd + Screenplay

Cómo están armadas las pruebas de `tests/` y cómo se agrega un reto nuevo. Para el método (negativa, positiva y mutante contra un oráculo) ver el [README](../README.md#por-qué-así).

## Las piezas

Un **escenario** en Gherkin describe un caso en español. Cada frase es un **paso** de Python que no habla directamente con Docker ni con el clúster: se lo pide a un **actor**. El actor tiene **habilidades** (saber usar Docker, kubectl o Helm), ejecuta **tareas** (construir, aplicar, mutar, instalar) y responde **preguntas** que miden el comportamiento real (¿sigue corriendo?, ¿qué uid?, ¿qué código HTTP?). La aserción siempre se hace sobre la respuesta de una pregunta, nunca sobre el texto del archivo.

```
Escenario (tests/features/*.feature)
  └─ Paso (tests/steps/semana_0X.py)
       └─ Actor (tests/screenplay/actor.py)
            ├─ Habilidad: UseDocker · UseKubectl · UseHelm
            ├─ Tarea: BuildImage · ApplyManifest · HelmInstall · …
            └─ Pregunta: ContainerRunning · PodPhase · CanI · …  →  aserción
```

### Habilidades

| Habilidad | Para qué |
|---|---|
| `UseDocker(timeout, log)` | Corre `docker` y `curl` y deja cada comando en la bitácora del caso. |
| `UseKubectl(timeout, log, context)` | Corre `kubectl` con el `KUBECONFIG` del entorno. Si existe `KCQA_CONTEXT`, lo pasa como `--context` en cada llamada: nunca depende del contexto activo de la máquina. |
| `UseHelm(timeout, log, context)` | Lo mismo para `helm` (`--kube-context`). |

### Tareas

| Docker (semana 00) | Kubernetes y Helm (semanas 01 a 06) |
|---|---|
| `BuildImage(tag, context)` | `CreateNamespace(name)`, `DeleteNamespace(name, timeout)` |
| `RunContainer(name, image, host_port, container_port)` | `ApplyManifest(path, namespace)` y `ServerDryRun(path, namespace)`: el código de salida es el dato |
| `Mutate(path, before, after)`, `RemoveFile(path)` | `MutateManifest(path, before, after)`, `MutateManifestAfterMarker(path, marker, before, after)` |
| `Wait(seconds)` | `WaitSeconds(seconds)`, `RunClientPod(namespace, name, image)`, `DeletePod(namespace, name)` |
| | `HelmLint`, `HelmTemplate`, `HelmInstall`, `HelmUpgrade`, `HelmRollback`, `HelmTest` |

### Preguntas

| Docker | Kubernetes y Helm |
|---|---|
| `ContainerRunning(name)` | `PodPhase`, `PodReady`, `PodRestartCount`, `PodWaitingReason`, `PodTerminatedReason`, `PodIP` |
| `HttpStatus(url)` | `HttpStatusFromPod(namespace, pod, url)`: HTTP visto desde un Pod cliente dentro del clúster |
| `UserId(image)` | `EndpointsSubsets(namespace, service)`, `PvcPhase(namespace, pvc)` |
| `FileReadable(image, path)` | `CanI(verb, resource, namespace, as_user)`, `ExecInPod(namespace, pod, command_args)` |
| | `HttpRouteParents`, `HttpRouteConditionStatus`, `DeploymentReadyReplicas`, `DeploymentImage`, `SchedulingEvents` |
| | `JsonPath(kind, name, expr, namespace)`: escotilla genérica cuando ninguna de las anteriores aplica |

Lo que solo usa una semana vive en `tests/steps/k8s_extra_semana_0X.py` (por ejemplo `RolloutStatus` y `RolloutUndo` en la 02, `MutateLineAt` en la 05). Si dos semanas necesitan lo mismo, se sube a `tests/screenplay/`.

## Anatomía de un reto

Cada reto tiene, como mínimo, tres escenarios con la misma pregunta:

```gherkin
@semana_03
Característica: Semana 03, Services, CoreDNS y Gateway API: cada reto se prueba tres veces

  @negativa
  Escenario: Reto 01 negativa: el selector equivocado deja los Endpoints vacíos
  @positiva
  Escenario: Reto 01 positiva: con el selector corregido hay Endpoints y el Service responde 200
  @mutante
  Escenario: Reto 01 mutante: revertir el selector del Service lo vuelve a romper
    Dado el reto "01-service-selector-roto" con mi solución
    Y le reintroduzco el defecto "selector" en el manifiesto tras el marcador "name: barra-svc":
      | antes               | despues               |
      | app: kubecafe-barra | app: barra-equivocada |
    Cuando aplico el manifiesto
    Y espero 5 segundos
    Entonces los Endpoints de "barra-svc" están vacíos
```

(Extracto de [`semana_03_services_gateway.feature`](../tests/features/semana_03_services_gateway.feature); los pasos de la negativa y la positiva están en el archivo.)

- **Negativa:** el archivo tal como lo entrega el curso. Tiene que fallar la aserción.
- **Positiva:** la solución entregada. Tiene que pasarla.
- **Mutante:** una copia temporal de la solución con el defecto puesto de nuevo, declarado como tabla dentro del escenario. Tiene que volver a fallar. Un reto con varios defectos tiene un mutante por defecto.

Cada escenario corre en su propio namespace `kcqa-bdd-s0X-…`, que se borra al terminar, y deja en `evidencias/semana-0X/pytest-bdd-<fecha>/` su log, una fila en `resultados.json`, `junit.xml`, `pytest.log` y `entorno.txt`.

## Agregar un reto

1. **Escenarios.** Agregar negativa, positiva y mutantes al `.feature` de la semana. La etiqueta `@semana_0X` va en la Característica y cada escenario lleva la de su caso (`@negativa`, `@positiva`, `@mutante`). Los valores esperados salen de reproducir el fallo de verdad, no de leer el archivo.
2. **Pasos.** Reutilizar los pasos que ya existen en `tests/steps/semana_0X.py`; si hace falta uno nuevo, escribirlo con las tareas y preguntas de arriba. Si falta una pregunta, crearla en `k8s_extra_semana_0X.py`.
3. **Cableado.** `tests/test_semana_0X.py` ya enlaza el `.feature` con `scenarios()`; una semana nueva necesita su propio archivo y su marca en `pytest.ini`.
4. **Correr.** `FORK=<clon del curso> bash tests/run.sh semana-0X` en una máquina con Docker y Kind, o hacer push y dejar que lo corra el workflow [BDD K8s](../.github/workflows/bdd-k8s.yml). Lo que necesite Cilium o Gateway API se marca `@requiere_gateway`: el job `gateway` de BDD K8s lo corre en un clúster armado con el `setup-lab.sh` del curso.
5. **Evidencia.** Guardar la carpeta de la corrida en `evidencias/` y regenerar el reporte con `python3 scripts/reporte.py`; el CI falla si la tabla del README no coincide.

## Reglas

- Una aserción no se debilita para que pase. Si un caso falla, se investiga primero el oráculo (la prueba) y después el sujeto (la solución), y se reporta lo que salga.
- Todo reto lleva mutante. Si el mutante sobrevive, la prueba está ciega y no se publica.
- Lo que el entorno de CI no puede correr se marca y se corre en otro lado, nunca se borra.
- Cada número publicado sale de `evidencias/` por script.
