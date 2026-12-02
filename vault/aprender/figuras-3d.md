# Figuras 3D navegables

Vuelve a [[Home]]. Relacionado: [[explicacion-y-notebooklm]], [[semana-00]], [[semana-05]].

Dos figuras 3D que se recorren con el mouse, construidas con la skill `explicar-en-3d` (motor three.js en `~/Projects/explain-in-3d`, que no se modifica desde este repo). Ninguna de las dos figuras toca ningún clúster: se construyeron leyendo los archivos del curso y de este proyecto QA.

## De Docker a Kubernetes

`docs/3d/de-docker-a-kubernetes/de-docker-a-kubernetes.html`

8 estaciones, una por etapa, del `docker build` al `curl` que responde 200 OK, con un punto de control entre etapas que dice qué revisa QA ahí, con qué comando y qué puede fallar (`ImagePullBackOff`, `CrashLoopBackOff`, `Pending`, selector roto, `targetPort` mal...). Modo de flujo completo (tecla **F**).

Datos y fuentes de cada dato: `docs/3d/de-docker-a-kubernetes/datos.js`. El nombre del microservicio de ejemplo, hashes de imagen, IPs y nombres de Pod puntuales son ilustrativos (cuentan una sola historia de punta a punta); los comandos, mensajes de error y nombres de campos vienen del material del workshop o de la documentación oficial de Kubernetes/Docker, con la fuente exacta en cada ficha.

Relacionada con [[semana-00]] a [[semana-02]] (el camino de Docker a Kubernetes corriendo).

## Diagnóstico de fallos en Kubernetes

`docs/3d/diagnostico-kubernetes/diagnostico-kubernetes.html`

7 estaciones, una por cada **estado de fallo real** de los retos de las semanas 00-05: `ImagePullBackOff`, `CrashLoopBackOff` (proceso), `Pending` (recursos imposibles / PVC sin StorageClass), `CreateContainerConfigError`, un Service sin Endpoints, `OOMKilled`, y `CrashLoopBackOff` por un probe roto (junto con el `CreateContainerConfigError` real de un `securityContext` mal puesto). Pensada para alguien resolviendo esos mismos retos: cada punto de control es la pregunta de diagnóstico que hay que responder con el comando exacto antes de seguir.

Los nombres de Pods, Deployments, Services, ConfigMaps y Secrets (`reto-01-imagen`, `kubecafe-barra`/`barra-svc`, `menu-precios-cfg`, `credenciales-kubecafe`...) son **literales** del repositorio del curso, no ilustrativos. Fuente exacta de cada dato: comentario al inicio de `docs/3d/diagnostico-kubernetes/datos.js`, que cita `docs/semana-{00,01,03,04,05}/hallazgos.md` contra los clústeres Kind reales.

Un aviso queda marcado explícitamente en el HTML: la etapa 7 agrupa dos síntomas distintos (el probe roto sí reinicia el contenedor; el `securityContext` bloqueado nunca llega a arrancar) y la figura los muestra con esa diferencia marcada, sin igualarlos.

Relacionada con [[semana-00]], [[semana-01]], [[semana-03]], [[semana-04]] y [[semana-05]] (cada estado de fallo documentado ahí).

## Navegación común a las dos figuras

Arrastrar orbita la cámara, la rueda acerca/aleja, clic derecho desplaza. Teclas: **T** vista superior, **I** isométrica, **G** cámara guiada, **F** flujo completo, **+/-** velocidad del flujo, flechas para pasos dentro de una sala, **Esc** vuelve al resumen. Pasar el puntero sobre una pieza muestra su ficha con la fuente del dato.

## Cómo reconstruirlas

Ambas se reconstruyen editando su `datos.js` y corriendo, desde `~/Projects/explain-in-3d`:

```bash
node build.mjs <ruta-datos.js> <ruta-salida.html>
```

Detalle completo en `docs/3d/README.md` y `docs/3d/diagnostico-kubernetes/README.md`, incluyendo cómo se generaron los GIFs de evidencia (`docs/gifs/`) en la máquina `war`.
