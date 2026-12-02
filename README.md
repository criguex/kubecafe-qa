# kubecafe-qa

Laboratorio de calidad sobre el workshop [De Cero a Capitán en Kubernetes](https://github.com/edwinbermudez91/Fundamentos-Kubernetes) de Cloud Native Medellín (CNCF). Cada reto roto del curso se resuelve con mirada de QA: se reproduce el fallo, se encuentra la causa raíz con evidencia, se corrige y se prueba de tres maneras. Todo deja rastro: logs con fecha y digest, resultados en JSON y una matriz de trazabilidad.

![Recorrido de la línea de Docker a Kubernetes](docs/gifs/recorrido-general.gif)

## Avance

| Semana | Tema | Retos | Pruebas | Entrega |
|---|---|---|---|---|
| 00 | Docker | 5/5 | 16 PASA, 0 FALLA | [PR #178](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/178) |
| 01 | Arquitectura y Pods | 4/4 | 18 PASA, 0 FALLA | [PR #179](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/179) |
| 02 | Deployments | 4/4 | verificado en vivo | [PR #180](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/180) |
| 03 | Services y Gateway API | 4/4 | 14 PASA, 0 FALLA | [PR #183](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/183) |
| 04 | Configuración y almacenamiento | 5/5 | 17 PASA, 0 FALLA | [PR #184](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/184) |
| 05 | Salud, recursos y RBAC | 4/4 | 19 PASA, 0 FALLA | [PR #185](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/185) |
| 06 | Helm | 6/6 | verificado | [PR #186](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/186) |

Calendario y brechas en [docs/plan-ponerse-al-dia.md](docs/plan-ponerse-al-dia.md). Explicación sin palabras técnicas en [Kubernetes explicado para niños](docs/para-ninos/README.md). Explicación completa y guion en [docs/aprende](docs/aprende/README.md), con [video de aprendizaje en NotebookLM](https://notebook.google.com/notebook/aa4a313a-609a-4a91-899b-e6901d89a33a).

## Cómo se prueba cada reto

Cada reto pasa por tres casos con la misma aserción:

1. **Negativa:** el archivo original del curso debe fallar. Demuestra que la prueba detecta el defecto.
2. **Positiva:** la solución debe pasar.
3. **Mutante:** se reintroduce el defecto en una copia de la solución y la prueba tiene que detectarlo.

Las aserciones miden comportamiento real, no el texto del archivo: el contenedor sigue corriendo, `id -u` no es 0, el `.env` no está dentro de la imagen, `curl` devuelve 200. El arnés también corre el validador oficial del curso y guarda su salida.

```bash
# en la máquina del laboratorio (Docker 29, Kind)
bash qa/semana-00/run.sh      # exit 0 solo si todo pasa
```

Cada corrida queda en `evidencias/semana-XX/<fecha-hora>/`: build.log, run-original.log, run-corregido.log, mutante.log y asserts.txt por reto, más resultados.json, entorno.txt y la salida del validador oficial.

## De Docker a Kubernetes en 3D

Figura navegable: una máquina por etapa, del `docker build` al `curl` que responde 200. Entre etapa y etapa hay un punto de control con lo que QA revisa ahí, con qué comando y qué puede fallar (ImagePullBackOff, CrashLoopBackOff, Pending, selector roto, targetPort mal...). Abre [docs/3d/de-docker-a-kubernetes/de-docker-a-kubernetes.html](docs/3d/de-docker-a-kubernetes/de-docker-a-kubernetes.html) en el navegador, sin servidor.

![Flujo completo con los puntos de control de QA](docs/gifs/flujo-completo-qa.gif)

![Por dentro: el scheduler elige nodo y el kubelet corre las probes](docs/gifs/salas-por-dentro.gif)

## Diagnóstico de fallos en 3D

Segunda figura navegable, centrada en el troubleshooting: siete estaciones, una por cada estado de fallo real del curso (ImagePullBackOff, CrashLoopBackOff, Pending, CreateContainerConfigError, Service sin Endpoints, OOMKilled, y el probe/securityContext). Cada máquina muestra cómo se diagnostica y se repara, con el comando exacto. Abre [docs/3d/diagnostico-kubernetes/diagnostico-kubernetes.html](docs/3d/diagnostico-kubernetes/diagnostico-kubernetes.html).

![Recorrido del diagnóstico](docs/gifs/diagnostico-recorrido.gif)

![Flujo completo con los puntos de control de diagnóstico](docs/gifs/diagnostico-flujo-completo.gif)

Las fuentes de cada dato están en `docs/3d/de-docker-a-kubernetes/datos.js` y en [docs/3d/README.md](docs/3d/README.md). Lo que es ilustrativo (nombres de Pod, hashes, IPs) está marcado en la figura.

## Hallazgos

- **Validador del bot: 26 defectos (22 falsos positivos, 4 falsos negativos)**, confirmados en un clúster real con una [suite de 37 mutantes](qa/validador/mutantes.cjs). Informe: [docs/validador/informe.md](docs/validador/informe.md). Reportado al curso en el [issue #181](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/issues/181) con el arreglo en el [PR #182](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/182).

- **Semana 00, reto 02:** el validador oficial da por resuelto el reto aunque el Dockerfile siga roto, porque busca la variable también en el README del reto, que ya trae esas palabras. El arnés lo detecta porque levanta el contenedor. Detalle en [docs/semana-00/hallazgos.md](docs/semana-00/hallazgos.md).

## Estructura

```
qa/             arnés de pruebas por semana
evidencias/     corridas con logs, digest y resultados
docs/           matrices de trazabilidad, hallazgos, plan, figura 3D y GIFs
fork-snapshot/  copia de las soluciones entregadas, para trazabilidad
bin/            utilidades del arnés (mutación línea a línea)
```

Autor: Cristian Guerra ([@criguex](https://github.com/criguex)).
