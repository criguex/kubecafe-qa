# Diagnóstico de fallos en Kubernetes (figura 3D navegable)

Explica el eje de troubleshooting del curso **"De Cero a Capitán en Kubernetes"** (KubeCafé, Cloud
Native Medellín): siete estaciones, una por cada **estado de fallo real** de los retos rotos
(semana 00 a 05) — `ImagePullBackOff`, `CrashLoopBackOff` (proceso), `Pending` (recursos
imposibles / PVC sin `StorageClass`), `CreateContainerConfigError`, un Service sin `Endpoints`,
`OOMKilled` y `CrashLoopBackOff` por un probe roto (junto con el `CreateContainerConfigError` real
de un `securityContext` mal puesto). La máquina de cada sala ES el diagnóstico: un radar que busca
la imagen en el registro, un agente que pulsa con cada reinicio, una balanza que pesa recursos, un
candado para el estado bloqueado, un clasificador y un tablero de etiquetas, un semáforo de probes.

Pensada para un SDET resolviendo esos mismos retos: cada punto de control entre etapas es la
**pregunta de diagnóstico** que hay que responder con el comando exacto (`kubectl describe pod`,
`kubectl logs`, `kubectl get endpoints`...) antes de seguir.

Esta figura no toca ningún clúster: se construyó leyendo archivos del curso
(`~/Projects/Fundamentos-Kubernetes`) y de QA (`~/Projects/kubecafe-qa/docs/semana-*/hallazgos.md`).

Archivos:

- `datos.js` — los datos de la figura (las 7 etapas, sus máquinas, puntos de control, hechos, qué
  puede fallar, qué se revisa y la fuente exacta de cada dato). Editar este archivo para cambiar el
  contenido; no inventar números ni mensajes sin fuente (ver el comentario al inicio del archivo).
- `diagnostico-kubernetes.html` — el HTML generado, un solo archivo que abre directo desde el disco
  (doble clic o `open diagnostico-kubernetes.html`), sin servidor.

## Cómo reconstruirla

El motor (three.js + la skill `explicar-en-3d`) vive en `~/Projects/explain-in-3d` y **no se
modifica** desde este repo. Para reconstruir el HTML después de editar `datos.js`:

```bash
cd ~/Projects/explain-in-3d
node build.mjs \
  ~/Projects/kubecafe-qa/docs/3d/diagnostico-kubernetes/datos.js \
  ~/Projects/kubecafe-qa/docs/3d/diagnostico-kubernetes/diagnostico-kubernetes.html
```

Si falta `node_modules` en `~/Projects/explain-in-3d` (está en su `.gitignore`), instalar ahí mismo
las dependencias del motor (`three` y `esbuild`, declaradas en su `package.json`):

```bash
cd ~/Projects/explain-in-3d && npm install
```

## Navegación en el HTML

Arrastrar con el mouse orbita la cámara, la rueda acerca/aleja, clic derecho desplaza. Botones y
teclas: **T** vista superior, **I** isométrica, **G** cámara guiada, **F** flujo completo (recorre
las 7 etapas con sus 7 puntos de control), **+ / −** velocidad del flujo (hasta ×8), flechas
izquierda/derecha para pasos dentro de una sala, **Esc** vuelve al resumen. Pasar el puntero sobre
una pieza muestra su ficha (qué es, en qué paso va y sus sub-acciones, con la fuente del dato); clic
sobre una estación del resumen entra a esa sala.

## Qué es real y qué queda marcado como aviso

Los nombres de Pods, Deployments, Services, ConfigMaps y Secrets (`reto-01-imagen`,
`reto-02-crash`, `kubecafe-barra` / `barra-svc`, `menu-precios-cfg`, `credenciales-kubecafe`...) son
**literales** del repositorio del curso, no son ilustrativos. Los comandos, mensajes de Events/logs
y causas raíz vienen del curso, de los hallazgos de QA (`kubecafe-qa/docs/semana-00` a `semana-05`)
o de kubernetes.io, con su fuente exacta en la ficha de cada etapa. La biblioteca de metáforas
reutilizada para mantener el lenguaje consistente con el curso vive en
`~/Projects/explain-in-3d/docs/metaforas-y-semantica.md`.

Un aviso (`caveat`) queda marcado explícitamente en el HTML:

- **La etapa 7 no es un solo estado.** El curso agrupa el liveness probe roto y el
  `securityContext` bloqueado bajo la misma semana de "salud y seguridad", pero sus síntomas no
  son el mismo: el probe roto sí reinicia el contenedor (`Unhealthy` → `CrashLoopBackOff`,
  confirmado en vivo en `semana-05/hallazgos.md`); un `runAsNonRoot: true` sin un usuario no-root
  válido en la imagen da `CreateContainerConfigError` — el contenedor nunca llega a arrancar, no
  hay reinicios que contar. La figura muestra ambos con esa diferencia marcada en vez de igualarlos.

Las siete etapas citan ahora una corrida real de QA (`kubecafe-qa/docs/semana-{00,01,03,04,05}/hallazgos.md`
contra los clústeres Kind `kubecafe` y `kubecafe2`): `semana-04/hallazgos.md` y
`semana-05/hallazgos.md` no existían cuando se construyó la primera versión de esta figura (quedaba
marcado con `caveat` en las etapas `pending`, `configerror`, `oomkilled` y `probecrash`); al
aparecer esos hallazgos se actualizaron esas cuatro etapas con el mensaje exacto de `kubectl` y, en
`pending` y `oomkilled`, con un valor de arreglo verificado en vivo en vez de uno solo sugerido
(`32Mi`, no `64Mi`, para el límite de memoria del Reto 02 de la semana 05).

## GIFs

Los GIFs de `../../gifs/` (`diagnostico-recorrido.gif`, `diagnostico-flujo-completo.gif`,
`diagnostico-salas-por-dentro.gif`) se generaron en la máquina `war` (Windows con WSL), reutilizando
el entorno de Playwright + Chromium headless + ffmpeg que ya existía en `~/k8s/render` de una figura
anterior de este mismo repo, porque esta MacBook no tiene margen de recursos para un Chromium con
WebGL. Proceso: copiar el HTML por `scp`, renderizar con
`chromium.launch({ args: ["--use-gl=angle", "--use-angle=swiftshader", ...] })` a 1000×625 (capturas
PNG) y 1000×625 (frames de GIF), capturar una secuencia de PNG con `node` y ensamblarla con `ffmpeg`
(paleta optimizada de dos pasadas con `split`/`palettegen`/`paletteuse`, `setpts` para que no se vea
acelerado, ancho final 800 px). Los scripts quedaron en `~/k8s/render/diagnostico-kubernetes/` en
`war`, separados de los de la figura anterior para no pisarlos: `capture-screens-diag.js` (las
capturas PNG de verificación), `gif-frames-diag.js` (las tres secuencias de frames) y los
lanzadores `run-capture.sh` / `run-gifs.sh` / `run-ffmpeg.sh` / `finalize-gifs.sh`, todos corridos
con `nice -n 15 ionice -c2 -n7` para no competir por CPU con el clúster Kind que otro agente tenía
corriendo en la misma máquina, y confirmando antes de cada corrida que no hubiera ya un Chromium
activo (`pgrep -fa chrome`).

Verificación hecha antes de entregar (capturas PNG descargadas con `scp` y revisadas con el lector
de imágenes, no solo generadas): la línea completa, las 7 salas por dentro, una ficha de puntero
real (etapa `pending`), la vista superior y el flujo completo a ×8 hasta el final del hilo (37
entradas) — consola del navegador con **0 console errors, 0 page errors** en la corrida final. Los
tres GIFs se revisaron extrayendo 3 frames de cada uno (inicio, mitad, final) con `ffmpeg`, no solo
el primero, para confirmar que ninguno sale vacío; duran 12.6 s, 13.0 s y 9.6 s respectivamente, por
debajo del límite de 5 MB (1.99 MB, 3.04 MB y 0.37 MB).

Regenerados el 2026-12-02 (mismo entorno y scripts) después de actualizar las etapas `pending`,
`configerror`, `oomkilled` y `probecrash` con los hallazgos reales de `semana-04` y `semana-05`;
repetida la misma verificación en esa corrida (0 console errors, 0 page errors, 37 entradas en el
hilo del flujo completo).
