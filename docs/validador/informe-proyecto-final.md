# Pruebas mutantes contra el validador del Proyecto Final

**Objeto:** `proyecto-final/scripts/verificar-proyecto-final.sh` del repo [edwinbermudez91/Fundamentos-Kubernetes](https://github.com/edwinbermudez91/Fundamentos-Kubernetes), el script que decide si una entrega del Proyecto Final (+250 XP) queda lista para abrir PR.
**Fecha:** 9 de diciembre de 2026. **Autor:** Cristian Guerra.

## Pregunta

El script termina con `🏆 ¡Validación completada!` o con un error. ¿Ese veredicto coincide con lo que de verdad exige la Misión 6 (2 capturas obligatorias, las 4 respuestas de arquitectura respondidas, bitácora real, y que `argocd-application.yaml` apunte al Fork correcto)?

## Método

1. Se tomó la carpeta real de la entrega (`aportes-comunidad/soluciones-retos/criguex/proyecto-final`, ya con los 6 archivos exigidos) como base.
2. Se generaron 5 copias mutadas en un directorio temporal, cada una rompiendo un solo requisito a la vez:
   - 4 mutantes de **inyección de defectos**: el archivo requerido existe, pero su contenido no cumple lo que pide la Misión 6.
   - 1 **control negativo**: un campo realmente obligatorio (`participant.ownerGithub`) se elimina, para confirmar que el arnés no está roto y que un caso de verdad inválido sí se rechaza.
3. Se corrió el script **real** (`verificar-proyecto-final.sh`), sin mocks, contra cada copia, y se registró el código de salida y la salida completa.
4. Suite reproducible: [`qa/validador/proyecto-final/mutantes.sh`](../../qa/validador/proyecto-final/mutantes.sh) (recibe la ruta del fork y el usuario de GitHub; no depende de que la entrega real esté sin terminar, porque cada mutante inyecta su propio defecto sobre una copia).

## Resultado

| | Validador actual |
|---|---|
| Casos | 5 |
| Falsos positivos (dice OK con exit 0, pero el requisito de la Misión 6 no se cumple) | **4** |
| Control negativo (rechaza un caso de verdad inválido) | 1/1 correcto |

### Falsos positivos confirmados

| ID | Mutante | Qué exige la Misión 6 del `README.md` oficial | Qué hace el validador |
|---|---|---|---|
| M1 | `bitacora.md` vacío (0 bytes) | «Completa tu bitácora paso a paso (+50 XP)» | Solo revisa `os.path.isfile`; un archivo vacío cuenta igual que uno completo. Exit 0. |
| M2 | `evidencias/` sin ninguna captura | «Toma las 2 capturas obligatorias» (`sello-capitan-k8s.png`, `argocd-synced.png`) | Si no hay imágenes solo imprime `⚠️ Aviso: aún no hay capturas`; no es un error, el script sigue y termina en `🏆 ¡Validación completada!`. Exit 0. |
| M3 | Las 4 respuestas de arquitectura del `README.md` siguen en `*Tu respuesta:* ...` | «Responde las 4 preguntas de arquitectura (reemplazando todos los `...`)» | Mismo patrón: solo `⚠️ Aviso`, nunca falla. Exit 0. |
| M4 | `argocd-application.yaml` con `repoURL: https://github.com/noescriguexreal/Fundamentos-Kubernetes.git` (un repo de otro dueño, no un Fork de `criguex`) | «`argocd-application.yaml` debe apuntar a tu Fork» | El chequeo es `user_gh.lower() in repoURL.lower()`: coincidencia de subcadena, no una comparación exacta del propietario (`github.com/<user>/`). Como `"criguex"` es subcadena de `"noescriguexreal"`, lo acepta. Cualquier username que sea subcadena del dueño real de otro repo (p. ej. `"dev"` dentro de `"anotherdev"`) produciría el mismo falso positivo. Exit 0. |

### Control negativo (confirma que el arnés funciona)

| ID | Mutante | Resultado |
|---|---|---|
| M5 | `mi-sucursal.yaml` sin `participant.ownerGithub` | El validador sí falla, con `AssertionError: Falta participant.ownerGithub`, exit 1 — como debe ser. |

## Alcance y qué no cubre este informe

El validador es un script de verificación **estática** (nunca toca el clúster): no puede, ni pretende, confirmar que Harbor realmente tenga las imágenes, que el `StatefulSet` esté `Bound`, ni que Argo CD esté `Synced & Healthy`. Eso se verificó por separado, en vivo, contra un clúster Kind real (ver `bitacora.md` de la entrega). Este informe se limita a los 4 archivos y al chequeo de `argocd-application.yaml` que el script sí evalúa.

## Impacto práctico

Con el validador actual, una entrega podría llegar a "🏆 ¡Validación completada!" sin bitácora real, sin capturas, sin responder ninguna pregunta de arquitectura, y con el `Application` de Argo CD apuntando al repo equivocado — los 4 huecos exactos que haría falta cerrar para que el script realmente certifique lo que promete.

## Segunda ronda: casos y mutantes contra el arreglo (commits 5c45ae2 y 83dcb12)

El arreglo del validador se hizo en la rama `criguex/fix-validador-proyecto-final` del fork y entró al curso el 10-dic con el [PR #224](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/224) (cierra el [issue #223](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/issues/223)), con `83dcb12` como última versión. Se corrieron las dos suites, [`casos.sh`](../../qa/validador/proyecto-final/casos.sh) (12 casos) y [`mutantes.sh`](../../qa/validador/proyecto-final/mutantes.sh) (M1 a M8), contra tres versiones del script. La corrida del Mac mini está en [`evidencias/validador/proyecto-final-corrida-mini.txt`](../../evidencias/validador/proyecto-final-corrida-mini.txt) (con `helm` sustituido por un no-op, que no interviene en estos casos); el job `validador` de BDD K8s repite lo mismo con `helm` real.

| Validador | casos.sh (12) | Mutantes rotos que acepta (M1 a M7) | Control positivo M8 |
|---|---|---|---|
| upstream/main (`c78e82f`) | 4 OK · 8 MAL | **6 de 7** (acepta M1, M2, M3, M4, M6 y M7; solo rechaza M5, el control negativo) | pasa |
| `5c45ae2` | 9 OK · 3 MAL | 1 (M7) | **falla (falso negativo)**: rechaza una respuesta escrita en la línea siguiente |
| `83dcb12` | **12 OK · 0 MAL** | 0 | pasa |

Detalle de los casos que fallan:

- **upstream/main** (8 MAL): plantilla de bitácora sin llenar aceptada en modo entrega; `--borrador` no existe (exit 1); campo de plantilla sin `:` aceptado; campo con negrita aceptado; una sola respuesta en `...` aceptada; última respuesta vacía aceptada; falta solo la captura del sello y pasa; `repoURL` de `criguex-otro` aceptado.
- **5c45ae2** (3 MAL): el campo sin `:` y el campo con negrita pasan (el arreglo no los detectaba), y la respuesta en la línea siguiente se rechaza.

Mutantes nuevos:

| ID | Mutante | upstream/main | 5c45ae2 | 83dcb12 |
|---|---|---|---|---|
| M6 | la bitácora es la plantilla `proyecto-final/bitacora.md` sin llenar | sobrevive | muerto | muerto |
| M7 | un campo `- *Observación:* ` + `...` entre backticks en una bitácora real | sobrevive | sobrevive | muerto |
| M8 (control positivo) | respuesta real en la línea siguiente a `*Tu respuesta:*` | pasa | rechaza (falso negativo) | pasa |

M6 no distingue 5c45ae2 de 83dcb12: ya lo mataba el primer arreglo; solo sobrevive al validador de upstream. Nada se descartó ni se reclasificó.
