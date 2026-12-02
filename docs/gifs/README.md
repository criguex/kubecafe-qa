# GIFs de la figura «De Docker a Kubernetes»

Grabados sobre `docs/3d/de-docker-a-kubernetes/de-docker-a-kubernetes.html` con Playwright +
Chromium headless (`--use-gl=angle --use-angle=swiftshader`) en la máquina `war` (Windows/WSL),
porque esta MacBook no tenía margen de recursos para un Chromium con WebGL. Cada uno es una
secuencia de PNG ensamblada con `ffmpeg` (paleta optimizada, 800 px de ancho).

- **`recorrido-general.gif`** — resumen con las 8 estaciones, cámara orbitando la línea completa
  (arrastre simulado, igual que arrastrar con el mouse).
- **`flujo-completo-qa.gif`** — botón «Flujo completo (F)» a velocidad ×4: recorre las 8 etapas y
  sus 8 puntos de control de punta a punta, con el hilo (`#thread`) mostrando cada «revisado por»
  hasta «El pedido llegó al final de la línea: el cliente recibe su café» (la etapa `service`, con
  el `curl` final de smoke test).
- **`salas-por-dentro.gif`** — dos salas vistas por dentro, reproducción automática de sus pasos:
  `kube-scheduler` (etapa 5, filtrando nodos por CPU/RAM y taints) y `kubelet + containerd`
  (etapa 6, pull de la imagen y las tres probes).

Verificación hecha antes de entregar: las 8 salas y la vista superior en PNG, una ficha de puntero
real (etapa `kubelet`), el flujo completo a ×8 llegando al final (36 entradas en el hilo), y
consola del navegador sin errores (0 console errors, 0 page errors).
