# GIFs de las figuras 3D de este repo

Todos se grabaron con Playwright + Chromium headless (`--use-gl=angle --use-angle=swiftshader`) en
la máquina `war` (Windows/WSL), porque esta MacBook no tiene margen de recursos para un Chromium
con WebGL. Cada uno es una secuencia de PNG ensamblada con `ffmpeg` (paleta optimizada de dos
pasadas, 800 px de ancho, `setpts` para que no se vea acelerado).

## «De Docker a Kubernetes» (`recorrido-general.gif`, `flujo-completo-qa.gif`, `salas-por-dentro.gif`)

Grabados sobre `docs/3d/de-docker-a-kubernetes/de-docker-a-kubernetes.html`. Regenerados el
2026-12-02 después de agregar, en seis de las ocho etapas, un dato «Analogía KubeCafé (tabla
oficial)» sourced desde `Fundamentos-Kubernetes/README.md`, para que el lenguaje de la figura use
siempre la misma palabra que la tabla maestra del curso (ver
`~/Projects/explain-in-3d/docs/metaforas-y-semantica.md`).

- **`recorrido-general.gif`** (800×500, 12.6 s, 1.9 MB) — resumen con las 8 estaciones, cámara
  orbitando la línea completa (arrastre simulado, igual que arrastrar con el mouse).
- **`flujo-completo-qa.gif`** (800×500, 9.3 s, 3.4 MB) — botón «Flujo completo (F)» a velocidad
  ×4: recorre las 8 etapas y sus 8 puntos de control de punta a punta, con el hilo (`#thread`)
  mostrando cada «revisado por» hasta «El pedido llegó al final de la línea: el cliente recibe su
  café» (la etapa `service`, con el `curl` final de smoke test).
- **`salas-por-dentro.gif`** (800×500, 8.9 s, 0.7 MB) — dos salas vistas por dentro, reproducción
  automática de sus pasos: `kube-scheduler` (etapa 5, filtrando nodos por CPU/RAM y taints) y
  `kubelet + containerd` (etapa 6, pull de la imagen y las tres probes); ambas muestran ahora la
  nueva fila «Analogía KubeCafé (tabla oficial)» en la ficha de la etapa.

Verificación hecha antes de entregar (en `war`, capturas descargadas por `scp` y revisadas con el
lector de imágenes): las 8 salas y la vista superior en PNG, una ficha de puntero real (etapa
`kubelet`), el flujo completo a ×8 llegando al final (36 entradas en el hilo), consola del
navegador sin errores (0 console errors, 0 page errors). Los tres GIFs regenerados se revisaron
extrayendo 3 frames de cada uno (inicio, mitad, final) con `ffmpeg`, no solo el primero.

## «Diagnóstico de fallos en Kubernetes» (`diagnostico-recorrido.gif`, `diagnostico-flujo-completo.gif`, `diagnostico-salas-por-dentro.gif`)

Grabados sobre `docs/3d/diagnostico-kubernetes/diagnostico-kubernetes.html`. Regenerados el
2026-12-02 después de actualizar las etapas `pending`, `configerror`, `oomkilled` y `probecrash`
con los hallazgos reales de `semana-04` y `semana-05` (que no existían cuando se grabó la primera
versión de estos GIFs): mensajes exactos de `kubectl`, el matiz verificado de `storageClassName:
manual`, y el valor de arreglo verificado en vivo (`32Mi`, no `64Mi`) para el límite de memoria.

- **`diagnostico-recorrido.gif`** (800×500, 12.6 s, 2.0 MB) — resumen con las 7 estaciones (una por
  estado de fallo), cámara orbitando la línea completa.
- **`diagnostico-flujo-completo.gif`** (800×500, 13.0 s, 3.0 MB) — botón «Flujo completo (F)» a
  velocidad ×4: recorre los 7 estados y sus 7 puntos de control de diagnóstico de punta a punta,
  con el hilo (`#thread`) mostrando cada pregunta de diagnóstico respondida hasta «El Pod llegó al
  final del recorrido de diagnóstico», ahora con el texto actualizado de `pending`, `configerror`,
  `oomkilled` y `probecrash`.
- **`diagnostico-salas-por-dentro.gif`** (800×500, 9.6 s, 0.4 MB) — dos salas por dentro:
  `pending` (etapa 3, la balanza de recursos y el candado del PVC sin StorageClass, con el matiz de
  `storageClassName: manual` verificado en vivo) y `probecrash` (etapa 7, el semáforo que registra
  cada intento fallido del liveness probe, con el hilo mostrando el arreglo real verificado con
  `nginxinc/nginx-unprivileged:alpine`).

Verificación hecha antes de entregar (en `war`, capturas descargadas por `scp` y revisadas con el
lector de imágenes): la línea completa, las 7 salas por dentro, una ficha de puntero real (etapa
`pending`), la vista superior y el flujo completo a ×8 llegando al final del hilo (37 entradas),
todo en PNG; consola del navegador sin errores (0 console errors, 0 page errors). Los tres GIFs
regenerados se revisaron extrayendo 3 frames de cada uno (inicio, mitad, final) con `ffmpeg`, no
solo el primero, para confirmar que ninguno sale vacío.
