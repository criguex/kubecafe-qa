[Read in English](README.en.md)

![kubecafe-qa: los retos rotos del workshop De Cero a Capitán en Kubernetes, cada uno probado con un caso negativo, uno positivo y uno mutante, con un oráculo que mide en vez de leer](docs/assets/banner.svg)

## Explicado para un niño de 8 años

El curso es una cafetería gigante. Cada semana entrega máquinas de café dañadas para que uno las arregle, y un robot revisa las tareas y reparte puntos. Yo arreglé las máquinas, pero además probé cada una tres veces: que la dañada de verdad no sirve, que la arreglada sí sirve, y que si la vuelvo a dañar a propósito, la prueba se da cuenta. En el camino descubrí que el robot no prendía las máquinas: solo leía las instrucciones. Por eso a veces aprobaba máquinas que seguían dañadas.

![Historia animada: el robot del curso aprueba una máquina de café dañada porque leyó una palabra en las instrucciones; al prenderla, curl devuelve 000000; de 37 trampas el robot falla 26 y con el arreglo acierta las 37](docs/assets/explained.gif)

[Versión MP4](docs/assets/explained.mp4) · fuente: [`docs/scenes/explained.html`](docs/scenes/explained.html)

**Un ejemplo real de este repo**

- **Imagina** el reto 02 de Docker: la app necesita una clave, `APP_SECRET_TOKEN`, y el `Dockerfile` del curso no la trae. Sin ella la app no arranca.
- **Qué pasa:** copié los cinco retos sin arreglar nada, como indica el curso, y el validador del bot dio por resueltos el 02 y el 05 ([caso V01](evidencias/validador/mutantes-bot-original.json)). El README del reto ya traía la palabra que el validador buscaba.
- **Qué hace el proyecto:** levanta el contenedor y le pide la página con `curl`. Con el original responde `000000` (nada), con el arreglo `200`, y con el defecto reintroducido otra vez `000000` ([corrida 20261202-105738](evidencias/semana-00/20261202-105738/02-variable-entorno-faltante/asserts.txt)).
- **Qué ganamos:** de 37 trampas armadas para el validador, se equivocó en 26: aprobó 22 cosas rotas y rechazó 4 arreglos válidos. Con el arreglo que propuse acierta las 37, y el curso lo aceptó ([PR #182](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/182)).

**Palabras difíciles**

| Palabra | Qué significa |
| --- | --- |
| Contenedor | Un programa empacado con todo lo que necesita, que corre igual en cualquier computador |
| Kubernetes | El gerente de muchos contenedores: los reparte, los vigila y los reemplaza si se caen |
| Reto roto | Un archivo que el curso entrega dañado a propósito para que uno lo arregle |
| Prueba negativa | Probar el archivo dañado: tiene que fallar, o la prueba no ve el problema |
| Prueba mutante | Volver a dañar el arreglo a propósito: la prueba tiene que notarlo |
| Oráculo | Lo que decide si algo está bien mirando lo que pasa de verdad, no lo que dice el papel |
| Validador | El robot del curso que revisa las tareas y da puntos (XP) |

Más palabras, con el reto donde aparece cada una: [glosario](docs/glosario.md).

---

**Laboratorio de QA sobre el workshop [De Cero a Capitán en Kubernetes](https://github.com/edwinbermudez91/Fundamentos-Kubernetes) de Cloud Native Medellín.** Los 32 retos rotos del curso y el Proyecto Final KubeCafé Express, resueltos y probados con un caso negativo, uno positivo y uno mutante contra un oráculo que mide el contenedor o el clúster. Cada número de este README sale de `evidencias/` y el CI revisa que siga coincidiendo.

## Qué es

Soy Cristian Guerra, ingeniero de QA en Medellín. Tomé el workshop como un sistema bajo prueba: los retos, mis soluciones y también el validador que reparte los puntos. Las soluciones se entregaron en siete PR al repo del curso, uno por semana, más el Proyecto Final ([PR #222](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/222)) y su bonus Producción ([PR #230](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/230)). Dos veces el arreglo fue para el propio validador del curso: [PR #182](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/182) para el de las semanas y [PR #224](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/224) para el del Proyecto Final. Este repo guarda cómo se probó cada una y la evidencia.

## Por qué así

- **El validador del curso busca texto.** Revisa cada reto con expresiones regulares sobre los archivos. Un archivo puede tener la palabra correcta y seguir roto. Por eso el veredicto aquí no sale de leer el archivo sino de correrlo: `docker inspect`, `id -u`, `curl`, `kubectl get`, `helm lint`.
- **Una prueba que solo pasa no demuestra nada.** El caso negativo demuestra que la prueba ve el defecto en el original. El mutante demuestra que lo sigue viendo cuando el defecto vuelve a aparecer dentro del arreglo. Si el mutante pasa, la prueba está ciega y no se publica.
- **"Pasa" sin comando ni log es una opinión.** Cada caso guarda el comando exacto, lo esperado, lo obtenido y su log en `evidencias/semana-XX/<fecha>/`.
- **Los números escritos a mano se desvían.** La tabla de avance, el banner y el [reporte](https://criguex.github.io/kubecafe-qa/docs/reporte/) los genera `scripts/reporte.py` desde la evidencia, y el CI falla si alguno deja de coincidir.

```mermaid
flowchart LR
  A["Retos rotos del curso<br/>(fork de Fundamentos-Kubernetes)"] --> B["Arnés por semana<br/>qa/semana-XX/run.sh"]
  A --> C["pytest-bdd + Screenplay<br/>tests/ (7 semanas + Proyecto Final)"]
  V["Validador del bot<br/>generar-asistentes.js"] --> M["37 mutantes<br/>qa/validador/"]
  B --> O{"Oráculo<br/>docker · curl · kubectl · helm"}
  C --> O
  M --> O
  O --> E["evidencias/<br/>logs + resultados.json"]
  E --> R["scripts/reporte.py"]
  R --> H["docs/reporte/index.html"]
  R --> T["tabla de avance y banner"]
  R --> CI["CI: --check"]
```

## Cómo funciona

![Animación: un reto roto pasa por los casos negativo, positivo y mutante; el oráculo mide; la evidencia queda en resultados.json y el reporte se verifica en CI. La terminal muestra líneas reales de la corrida 20261202-105738](docs/assets/how-it-works.gif)

La terminal muestra líneas reales de la corrida [`20261202-105738`](evidencias/semana-00/20261202-105738/resultados.json), recortadas a reto, caso y resultado ([MP4](docs/assets/how-it-works.mp4) · fuente: [`docs/scenes/how-it-works.html`](docs/scenes/how-it-works.html)).

Dos retos de la semana 00, con los valores medidos:

| Caso | Qué se corre | Reto 03, contenedor como `root` (`id -u`) | Reto 05, puerto y host (`curl`) |
|---|---|---|---|
| Negativa | El archivo original del curso | `0`: no cumple, como se espera | `000000`: no cumple |
| Positiva | Mi arreglo | `10001`: cumple | `200`: cumple |
| Mutante | Mi arreglo con el defecto reintroducido | `0`: la prueba lo detecta | `000000` con `HOST=127.0.0.1`: lo detecta |

Fuente: [`asserts.txt` del reto 03](evidencias/semana-00/20261202-105738/03-contenedor-como-root/asserts.txt) y [del reto 05](evidencias/semana-00/20261202-105738/05-puerto-y-host-desalineado/asserts.txt). En Kubernetes el oráculo cambia pero la regla es la misma: con el selector roto del reto 03-01 el Service se queda sin Endpoints, el chart del reto 06-01 no pasa `helm lint` con `apiVersion: v1`, y así con cada reto.

## Medido en este repo

<!-- avance:inicio -->
| Semana | Tema | Retos | Última corrida del arnés | Casos | Entrega |
|---|---|---|---|---|---|
| 00 | Docker | 5 | [`20261202-105738`](evidencias/semana-00/20261202-105738) | 16 PASA · 0 FALLA | [PR #178](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/178) |
| 01 | Arquitectura y Pods | 4 | [`20261202-121020`](evidencias/semana-01/20261202-121020) | 18 PASA · 0 FALLA | [PR #179](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/179) |
| 02 | Deployments | 4 | [`20261202-222806`](evidencias/semana-02/20261202-222806) | 17 PASA · 0 FALLA | [PR #180](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/180) |
| 03 | Services y Gateway API | 4 | [`20261202-141345`](evidencias/semana-03/20261202-141345) | 14 PASA · 0 FALLA | [PR #183](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/183) |
| 04 | Configuración y almacenamiento | 5 | [`20261202-151010`](evidencias/semana-04/20261202-151010) | 17 PASA · 0 FALLA | [PR #184](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/184) |
| 05 | Salud, recursos y RBAC | 4 | [`20261202-151729`](evidencias/semana-05/20261202-151729) | 19 PASA · 0 FALLA | [PR #185](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/185) |
| 06 | Helm | 6 | [`20261202-160852`](evidencias/semana-06/20261202-160852) | 33 PASA · 0 FALLA | [PR #186](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/186) |
| PF | Proyecto Final: KubeCafé Express | 6 | [`pytest-bdd-20261209-230855`](evidencias/semana-pf/pytest-bdd-20261209-230855/pytest.log) (pytest-bdd) | 16 PASA · 0 FALLA | [PR #222](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/222) |
| PF+ | Proyecto Final: bonus Producción | 3 | [`pytest-bdd-20261209-230801`](evidencias/semana-pfp/pytest-bdd-20261209-230801/pytest.log) (pytest-bdd) | 6 PASA · 0 FALLA | [PR #230](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/230) |

**32 retos** semanales: 134 casos PASA y 0 FALLA en la última corrida de cada semana. El Proyecto Final y su bonus suman 22 casos PASA y 0 FALLA más, en pytest-bdd. Tabla generada por `scripts/reporte.py` desde `evidencias/`; el CI falla si deja de coincidir.
<!-- avance:fin -->

El detalle caso por caso, con el log de cada fila, está en el **[reporte de evidencia](https://criguex.github.io/kubecafe-qa/docs/reporte/)**, publicado en GitHub Pages (fuente: [`docs/reporte/index.html`](docs/reporte/index.html)).

## pytest-bdd y Screenplay

Las 7 semanas y el Proyecto Final también están escritos como especificación ejecutable, con pytest-bdd y el patrón Screenplay: escenarios en Gherkin en español ([`tests/features/`](tests/features/)) que repiten las aserciones y las mutaciones del arnés bash. Los pasos no hablan con Docker ni con el clúster: un actor con las habilidades `UseDocker`, `UseKubectl` y `UseHelm` ejecuta tareas (`BuildImage`, `ApplyManifest`, `MutateManifest`, `HelmInstall`…) y responde preguntas que miden (`ContainerRunning`, `PodPhase`, `EndpointsSubsets`, `HttpStatusFromPod`, `CanI`, `HttpRouteParents`…). El mutante se declara en el propio escenario:

```gherkin
@mutante
Escenario: Reto 03 mutante: sin USER vuelve a ser root
  Dado el reto "03-contenedor-como-root" con mi solución
  Y le reintroduzco el defecto en "Dockerfile":
    | antes        | despues        |
    | USER appuser | # USER appuser |
  Cuando construyo la imagen
  Y pregunto con qué usuario corre el contenedor
  Entonces el usuario es root
```

```python
@when("pregunto con qué usuario corre el contenedor")
def preguntar_usuario(actor, caso):
    pregunta = UserId(caso.imagen)
    caso.respuesta = actor.asks_for(pregunta)
    caso.comandos.append(pregunta.command)
```

Dónde corren:

- **GitHub Actions, en cada push y cada lunes:** la semana 00 en el workflow [QA](.github/workflows/qa.yml) y las semanas 01 a 06 en [BDD K8s](.github/workflows/bdd-k8s.yml), un job por semana, cada uno con su propio Kind de 3 nodos.
- **GitHub Actions, con el laboratorio del curso:** los 4 escenarios de Gateway API de la semana 03 (`@requiere_gateway`) corren en el job `gateway` de BDD K8s, que levanta el clúster con el mismo `setup-lab.sh` del curso (Kind, Cilium y Gateway API) y todas sus respuestas por defecto. Antes solo corrían en war; esas corridas siguen en `evidencias/semana-03/`.
- **GitHub Actions, Proyecto Final:** tres jobs más en BDD K8s.
  - `proyecto-final` instala el chart real del curso en un Kind con Cilium (las 3 imágenes entran con `kind load`, sin Harbor) y corre [`proyecto_final.feature`](tests/features/proyecto_final.feature): `helm test`, la hora pico sin pedidos duplicados, la persistencia tras borrar `kubecafe-bodega-db-0`, el intruso a `:5432`, el 403 de `/api/internal/claim` y Pod Security `restricted`.
  - `produccion` corre [`proyecto_final_produccion.feature`](tests/features/proyecto_final_produccion.feature) con kube-prometheus-stack: el HPA escala, el target de la Caja queda UP en Prometheus y la ruta por Gateway API responde 200.
  - `validador` corre `qa/validador/proyecto-final/casos.sh` contra el validador del curso.

![Animación: Gherkin, pasos, actor, tareas y preguntas; la terminal reproduce la salida de pytest -v de la corrida pytest-bdd-20261202-205905 en war, con los 15 escenarios PASSED](docs/assets/bdd.gif)

La animación reproduce línea por línea el [`pytest.log`](evidencias/semana-00/pytest-bdd-20261202-205905/pytest.log) de una corrida de la semana 00 ([MP4](docs/assets/bdd.mp4) · fuente: [`docs/scenes/bdd.html`](docs/scenes/bdd.html)). Corridas guardadas como evidencia:

<!-- bdd:inicio -->
| Corrida | Dónde | pytest | Duración | Casos en resultados.json | Entorno |
|---|---|---|---|---|---|
| [`semana-00/pytest-bdd-20261202-205905`](evidencias/semana-00/pytest-bdd-20261202-205905/pytest.log) | war | 15 passed | 135.05 s | 15 PASA · 0 FALLA | Docker 29.1.3, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-00/pytest-bdd-20261202-210117`](evidencias/semana-00/pytest-bdd-20261202-210117/pytest.log) | war | 15 passed | 156.51 s | 15 PASA · 0 FALLA | Docker 29.1.3, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-00/pytest-bdd-20261209-131649`](evidencias/semana-00/pytest-bdd-20261209-131649/pytest.log) | Mac mini | 15 passed, 160 deselected | 41.06 s | 15 PASA · 0 FALLA | Docker 29.8.2, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-01/pytest-bdd-20261203-061040`](evidencias/semana-01/pytest-bdd-20261203-061040/pytest.log) | GitHub Actions | 17 passed, 94 deselected | 325.67 s | 17 PASA · 0 FALLA | Kubernetes v1.37.0, Helm v4.3.2, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-02/pytest-bdd-20261203-061035`](evidencias/semana-02/pytest-bdd-20261203-061035/pytest.log) | GitHub Actions | 13 passed, 98 deselected | 159.27 s | 13 PASA · 0 FALLA | Kubernetes v1.37.0, Helm v4.3.2, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-03/pytest-bdd-20261203-012640`](evidencias/semana-03/pytest-bdd-20261203-012640/pytest.log) | war | 4 passed, 107 deselected | 85.16 s | 4 PASA · 0 FALLA | Kubernetes v1.34.0, Helm v3.19.0, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-03/pytest-bdd-20261203-061033`](evidencias/semana-03/pytest-bdd-20261203-061033/pytest.log) | GitHub Actions | 10 passed, 101 deselected | 289.68 s | 10 PASA · 0 FALLA | Kubernetes v1.37.0, Helm v4.3.2, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-03/pytest-bdd-20261203-195008`](evidencias/semana-03/pytest-bdd-20261203-195008/pytest.log) | GitHub Actions | 4 passed, 155 deselected | 79.09 s | 4 PASA · 0 FALLA | Kubernetes v1.37.0, Helm v4.3.2, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-04/pytest-bdd-20261203-061047`](evidencias/semana-04/pytest-bdd-20261203-061047/pytest.log) | GitHub Actions | 16 passed, 95 deselected | 368.68 s | 16 PASA · 0 FALLA | Kubernetes v1.37.0, Helm v4.3.2, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-05/pytest-bdd-20261203-061044`](evidencias/semana-05/pytest-bdd-20261203-061044/pytest.log) | GitHub Actions | 13 passed, 98 deselected | 349.77 s | 13 PASA · 0 FALLA | Kubernetes v1.37.0, Helm v4.3.2, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-06/pytest-bdd-20261203-061046`](evidencias/semana-06/pytest-bdd-20261203-061046/pytest.log) | GitHub Actions | 23 passed, 88 deselected | 521.30 s | 23 PASA · 0 FALLA | Kubernetes v1.37.0, Helm v4.3.2, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-pf/pytest-bdd-20261209-184447`](evidencias/semana-pf/pytest-bdd-20261209-184447/pytest.log) | GitHub Actions | 16 passed, 159 deselected | 1252.73 s | 16 PASA · 0 FALLA | Kubernetes v1.37.0, Helm v4.3.3, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-pf/pytest-bdd-20261209-230855`](evidencias/semana-pf/pytest-bdd-20261209-230855/pytest.log) | GitHub Actions | 16 passed, 165 deselected | 1302.65 s | 16 PASA · 0 FALLA | Kubernetes v1.37.0, Helm v4.3.3, pytest 9.2.0, pytest-bdd 9.0.1 |
| [`semana-pfp/pytest-bdd-20261209-230801`](evidencias/semana-pfp/pytest-bdd-20261209-230801/pytest.log) | GitHub Actions | 6 passed, 175 deselected | 882.87 s | 6 PASA · 0 FALLA | Kubernetes v1.37.0, Helm v4.3.3, pytest 9.2.0, pytest-bdd 9.0.1 |
<!-- bdd:fin -->

Los valores medidos coinciden con los del arnés bash. Al migrar aparecieron dos errores en las pruebas nuevas, no en las soluciones: `helm history` sin `-n`, que siempre leía 0 revisiones, y el mutante sin `nindent` de la semana 06, que la primera versión solo revisaba con yamllint; ese YAML queda válido en sintaxis pero no en esquema, así que se agregó `kubectl apply --dry-run=server`, como ya hacía el arnés bash.

## Mutación: ¿las pruebas detectan un arreglo roto?

Los mutantes del Gherkin los escribí a mano: 44 escenarios `@mutante` entre los 32 retos y el Proyecto Final. Esta otra capa los genera solos: `tests/mutacion/operadores.py` cambia una línea de mi solución (borrar una instrucción, quitar `USER`, cambiar un puerto, multiplicar un recurso ×100…) y le pregunta al mismo oráculo de la `@positiva` de ese reto si el requisito se sigue cumpliendo. Si se cumple, el mutante **sobrevive**: o la prueba tiene una brecha o el cambio no importa para lo que pide el reto. Corre en GitHub Actions (`.github/workflows/mutacion.yml`) para las semanas 00 y 01.

<!-- mutacion:inicio -->
| Semana | Corrida | Mutantes | Muertos | Sobreviven: equivalentes · fuera del alcance · entorno · sin clasificar | Puntaje | Sin equivalentes |
|---|---|---|---|---|---|---|
| 00 | [`20261203-152115`](evidencias/mutacion/00/20261203-152115/resultados.json) ([CI](https://github.com/criguex/kubecafe-qa/actions/runs/47137478304)) | 29 | 11 | 14 · 4 · 0 · 0 | 38 % | 11/15 = 73 % |
| 01 | [`20261203-152150`](evidencias/mutacion/01/20261203-152150/resultados.json) ([CI](https://github.com/criguex/kubecafe-qa/actions/runs/47137478304)) | 19 | 16 | 2 · 0 · 1 · 0 | 84 % | 16/17 = 94 % |

Cada sobreviviente está clasificado a mano, con su motivo, en [`evidencias/mutacion/clasificacion.json`](evidencias/mutacion/clasificacion.json). «Sin equivalentes» descuenta solo los que no cambian lo que el reto pide; los de fuera del alcance y de entorno siguen contando como vivos. Tabla generada por `scripts/reporte.py`; el CI falla si un sobreviviente queda sin clasificar.
<!-- mutacion:fin -->

La primera corrida real ([`20261203-150105`](evidencias/mutacion/00/20261203-150105/resultados.json), [CI](https://github.com/criguex/kubecafe-qa/actions/runs/47133384367)) mató solo 7 de 29 en la semana 00. Los sobrevivientes mostraron que tres positivas pedían menos que la misión de su README: la del reto 01 no miraba que nginx sirviera el `index.html` del reto, la del 03 no comprobaba que la app respondiera y la del 04 no revisaba que `app.py` se copiara. Se endurecieron esas positivas, sin tocar los operadores, y la semana 00 pasó a 11 de 29.

En el Proyecto Final los mutantes son copias del chart del curso con un defecto puesto: sin la NetworkPolicy `allow-caja-to-db-only`, sin `default-deny-all`, la Caja como `runAsUser: 0` y un `emptyDir` en lugar del PVC. Los 4 mueren. `sin-default-deny` sobrevive a un oráculo, el del intruso a `:5432`, porque la base sigue protegida por su propia política; lo mata otro, el de entrada desde otro namespace. Ese caso queda en la suite con su resultado real, y el bonus Producción suma 3 mutantes más, los 3 muertos: HPA apagado, ServiceMonitor apagado y un `parentRef` roto. Detalle en [`docs/proyecto-final/TRIAGE.md`](docs/proyecto-final/TRIAGE.md).

## Hallazgos

- **Validador del bot: 26 defectos de 37 mutantes** (22 falsos positivos, 4 falsos negativos), cada uno confirmado en Docker o en Kind antes de reportarlo. Informe: [docs/validador/informe.md](docs/validador/informe.md). Reportado en el [issue #181](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/issues/181); el arreglo, que suma 23 casos de regresión al smoke test del curso y califica bien los 37 mutantes, entró en el [PR #182](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/182).
- **Validador del Proyecto Final: 4 falsos positivos.** `verificar-proyecto-final.sh` aprobaba una entrega con la bitácora vacía, sin las 2 capturas, con las 4 respuestas de arquitectura sin llenar o con el `repoURL` de otro dueño (comparaba por subcadena). Reportado en el [issue #223](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/issues/223) y corregido en el [PR #224](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/224), ya fusionado. Al revisar ese arreglo aparecieron 2 huecos más: solo detectaba 6 de los 15 campos sin llenar de la plantilla de bitácora, y rechazaba una respuesta válida escrita en la línea siguiente. Quedaron corregidos antes de abrir el PR. Contra la versión fusionada pasan los 12 casos de [`casos.sh`](qa/validador/proyecto-final/casos.sh) y mueren los mutantes M1 a M7 de [`mutantes.sh`](qa/validador/proyecto-final/mutantes.sh), y el control positivo M8 sigue pasando. Informe: [docs/validador/informe-proyecto-final.md](docs/validador/informe-proyecto-final.md).
- **16 hallazgos adicionales** en [docs/validador/hallazgos-adicionales.md](docs/validador/hallazgos-adicionales.md): 11 que empezaron como análisis estático y después se probaron en Kind (10 confirmados y 1 refutado; [primera corrida](evidencias/validador/ext-kind-20261202-234231/) y [segunda, con Cilium reparado](evidencias/validador/ext-kind-20261203-002805/)), 3 en funciones de `generar-asistentes.js` reproducidos en Node y 2 ejecutados contra el validador y el script reales.
- **Automatización de CI del curso:** una auditoría de los workflows se reportó en privado al mantenedor. No se publica el detalle mientras no esté corregido.
- **El bot dejó de procesar bitácoras y registros** desde el endurecimiento de sus workflows: exige las etiquetas `bitacora-semanal` y `registro-asistente`, que no existen en el repo, y un formulario solo puede poner etiquetas que ya existen. Reportado con evidencia en el [issue #188](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/issues/188) ([KCQA-EXT-017](docs/validador/hallazgos-adicionales.md#kcqa-ext-017--desde-el-commit-8719f4c-el-bot-ignora-las-bitácoras-y-los-registros-nuevos-exige-etiquetas-que-no-existen-en-el-repo)).

### Vigía del bot del curso

El workflow [vigía del bot](.github/workflows/vigia-bot.yml) corre cada lunes los 37 mutantes contra el validador vigente del curso y revisa que existan las etiquetas que exigen sus workflows. Si algo cambia, abre o actualiza un issue en este repo, y lo cierra cuando se resuelve. Antes de confiar en él se probó como cualquier otra prueba: contra el validador de antes del PR #182 marca los 26 defectos ([salida](evidencias/validador/vigia/20261203-validador-antes-del-arreglo.md)), y contra el actual da 37 de 37 y encuentra por su cuenta el problema de las etiquetas ([salida](evidencias/validador/vigia/20261203-validador-actual.md)).

## Figuras 3D

Tres figuras navegables hechas con [explain-in-3d](https://github.com/criguex/explain-in-3d), en vivo en GitHub Pages; también abren desde el disco, sin servidor.

- [KubeCafé por dentro](https://criguex.github.io/kubecafe-qa/docs/3d/proyecto-final/kubecafe-por-dentro.html): el Proyecto Final en siete estaciones, en el orden del video demo. Recorre Harbor, un pedido de punta a punta, la hora pico (HPA de 1 a 4), el caos en la bodega, Zero Trust, GitOps con Argo CD y el tablero de Grafana, con los números de la bitácora y las evidencias de la entrega.

- [De Docker a Kubernetes](https://criguex.github.io/kubecafe-qa/docs/3d/de-docker-a-kubernetes/de-docker-a-kubernetes.html): una máquina por etapa, del `docker build` al `curl` que responde 200, con lo que QA revisa entre etapa y etapa.
- [Diagnóstico de fallos](https://criguex.github.io/kubecafe-qa/docs/3d/diagnostico-kubernetes/diagnostico-kubernetes.html): siete estaciones, una por cada estado de fallo del curso (`ImagePullBackOff`, `CrashLoopBackOff`, `Pending`, `CreateContainerConfigError`, Service sin Endpoints, `OOMKilled`, probe y `securityContext`), con el comando que lo diagnostica.

![Flujo completo de la figura De Docker a Kubernetes con los puntos de control de QA](docs/gifs/flujo-completo-qa.gif)

![Recorrido de la figura de diagnóstico](docs/gifs/diagnostico-recorrido.gif)

Las fuentes de cada dato están en los `datos.js` de cada figura; lo ilustrativo (nombres de Pod, IPs) está marcado dentro de la figura. Más capturas en [docs/gifs](docs/gifs/README.md).

## Límites honestos

- **Una de nuestras pruebas estaba mal.** Al correr completa la semana 02, el mutante del reto 02 salió en FALLA aunque el log mostraba que el mutante sí había muerto (0/3 disponibles, `ErrImagePull`): la lógica de ese caso estaba invertida en el arnés. Se corrigió y se repitió la corrida; las dos quedan en `evidencias/semana-02/` ([nota](docs/semana-02/NOTA.md)).
- **El arnés bash de las semanas 01 a 06 corre en war**, una semana a la vez: en paralelo tumba el CNI de un Kind de un solo host. La suite de pytest-bdd, incluidos los 4 escenarios de Gateway API, corre completa en GitHub Actions.
- **Un hallazgo nuestro resultó falso al probarlo en Kind:** el análisis estático daba la versión `01.0.0` como inválida, pero Helm la acepta (KCQA-EXT-006), así que ahí el bot no se equivocaba. Y la primera verificación dejó 3 casos inconclusos porque Cilium se cayó tras un reinicio de WSL; con Cilium reparado se repitieron, con un despliegue de control antes, y quedaron confirmados.
- **El clúster de war se apaga con WSL.** WSL se detiene cuando nadie tiene una sesión abierta. Al volver, a veces los nodos de Kind no arrancan solos (fallo de cgroup) y hay que hacer `docker start`. Por eso el tablero de Grafana del 9-dic tiene un hueco de 14:30 a 17:50: es el clúster apagado, no la aplicación.
- **La mutación automática cubre solo las semanas 00 y 01** (el Proyecto Final tiene mutantes del chart escritos a mano). Los operadores son pocos y simples, y en la semana 00 sobreviven 4 mutantes que el README del reto no pide (correr sin root en los retos 02, 04 y 05, y `CMD` en el 04): quedan a la vista en la tabla y no se descuentan del puntaje.
- **Una versión anterior de este README** (2 de diciembre) tenía cifras escritas a mano que no coincidían con la evidencia y animaciones que no salían de corridas reales. Se retiraron; desde entonces las cifras las genera el script y el CI las revisa.

## Reproducir

Tres niveles, del más barato al más caro:

```bash
# (a) Sin Docker ni clúster, segundos: recalcula el reporte desde evidencias/ y compara
python3 scripts/reporte.py --check

# (b) Con Docker: la semana 00 con el arnés bash o con pytest-bdd
FORK=~/k8s/Fundamentos-Kubernetes bash qa/semana-00/run.sh
FORK=~/k8s/Fundamentos-Kubernetes bash tests/run.sh semana-00

# (c) Con un clúster Kind (setup-lab.sh del curso): cualquier semana, una a la vez
FORK=~/k8s/Fundamentos-Kubernetes bash tests/run.sh semana-03
FORK=~/k8s/Fundamentos-Kubernetes bash qa/semana-03/run.sh
```

`FORK` apunta a un clon del curso con las soluciones en `aportes-comunidad/soluciones-retos/criguex/`. Cada corrida crea su carpeta en `evidencias/`; después, `python3 scripts/reporte.py` regenera el reporte. Las animaciones se regeneran con `node docs/scenes/export.mjs` (playwright y ffmpeg).

## Extender el framework

Cómo están armadas las pruebas (actor, habilidades, tareas y preguntas, con la lista completa de cada una), la anatomía de un reto y los pasos para agregar uno nuevo: [docs/framework.md](docs/framework.md).

## Para aprender

- [Kubernetes explicado para niños](docs/para-ninos/README.md): cada semana como una cafetería, sin palabras técnicas.
- [Aprende](docs/aprende/README.md): la explicación completa, el guion y el [video de aprendizaje en NotebookLM](https://notebook.google.com/notebook/aa4a313a-609a-4a91-899b-e6901d89a33a).
- [Guion del trabajo de QA](docs/aprende/guion-pruebas-kubecafe-qa.md): cómo se probó todo y qué se validó, del método de las tres pruebas al Proyecto Final, en 12 bloques para video.
- [Guías por semana](docs/guias/) y [glosario](docs/glosario.md).
- [Bitácoras](docs/bitacoras/README.md): lo que aprendí cada semana, en primera persona.

## Estructura

```
qa/semana-XX/run.sh   arnés por semana: negativa, positiva y mutante contra el oráculo
qa/validador/         mutantes y oráculos contra el validador del bot y el del Proyecto Final
tests/                pytest-bdd + Screenplay: las 7 semanas y el Proyecto Final en Gherkin
tests/mutacion/       mutantes automáticos: operadores y oráculos de las positivas (semanas 00 y 01)
evidencias/           una carpeta por corrida: logs, entorno, resultados.json
scripts/reporte.py    genera el reporte, el banner y la tabla de avance; --check para el CI
scripts/vigia_bot.py  vigía semanal del bot del curso (mutantes del validador y etiquetas)
docs/                 reporte, hallazgos y matriz por semana, guías, figuras 3D, escenas y GIF
fork-snapshot/        copia de las soluciones entregadas, para trazabilidad
bin/                  utilidades del arnés (mutación línea a línea)
vault/                notas de Obsidian del proyecto
```

## Autor

Cristian Guerra ([@criguex](https://github.com/criguex)) · QA · Medellín.
