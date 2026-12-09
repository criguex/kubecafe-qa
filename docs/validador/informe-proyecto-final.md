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
