# Figuras 3D navegables

## De Docker a Kubernetes (`de-docker-a-kubernetes/`)

Explica, con la mirada de QA, cómo se pasa de `docker build` a un `curl` real contestando 200 OK en
Kubernetes, usando la analogía KubeCafé del workshop **"De Cero a Capitán en Kubernetes"** (Cloud
Native Medellín). Ocho estaciones (una por etapa) con una máquina distinta cada una, un punto de
control entre etapas que dice qué revisa QA, y un modo de flujo completo.

Archivos:

- `de-docker-a-kubernetes/datos.js` — los datos de la figura (etapas, máquinas, puntos de control,
  hechos, qué puede fallar, qué se revisa y las fuentes de cada dato). Editar este archivo para
  cambiar el contenido; no inventar números sin fuente (ver los comentarios al inicio del archivo).
- `de-docker-a-kubernetes/de-docker-a-kubernetes.html` — el HTML generado, un solo archivo que abre
  directo desde el disco (doble clic o `open de-docker-a-kubernetes.html`), sin servidor.

### Cómo reconstruirla

El motor (three.js + la skill `explicar-en-3d`) vive en `~/Projects/explain-in-3d` y no se modifica
desde este repo. Para reconstruir el HTML después de editar `datos.js`:

```bash
cd ~/Projects/explain-in-3d
node build.mjs \
  ~/Projects/kubecafe-qa/docs/3d/de-docker-a-kubernetes/datos.js \
  ~/Projects/kubecafe-qa/docs/3d/de-docker-a-kubernetes/de-docker-a-kubernetes.html
```

Si falta `node_modules` en `~/Projects/explain-in-3d`, instalar las dependencias del motor ahí mismo
(`three` y `esbuild`, declaradas en su `package.json`; la carpeta está en su `.gitignore`):

```bash
cd ~/Projects/explain-in-3d && npm install
```

### Navegación en el HTML

Arrastrar con el mouse orbita la cámara, la rueda acerca/aleja, clic derecho desplaza. Botones y
teclas: **T** vista superior, **I** isométrica, **G** cámara guiada, **F** flujo completo (recorre
las 8 etapas con sus puntos de control), **+ / -** velocidad del flujo (hasta ×8), flechas
izquierda/derecha para pasos dentro de una sala, **Esc** vuelve al resumen. Pasar el puntero sobre
una pieza muestra su ficha (qué es, en qué paso va y sus sub-acciones); clic sobre una estación del
resumen entra a esa sala.

### Qué es ilustrativo

El nombre del microservicio de ejemplo (`kubecafe-api`), los hashes de imagen, IPs, nombres de Pod y
réplicas puntuales son ilustrativos: cuentan una sola historia de punta a punta. Los comandos,
mensajes de error, nombres de campos y citas textuales vienen del material del workshop
(`~/Projects/Fundamentos-Kubernetes`, semana 00 a 05) o de la documentación oficial de
Kubernetes/Docker; cada ficha de etapa lista sus fuentes exactas. Dos avisos (`caveat`) quedan
marcados en el HTML donde la figura supone algo que el laboratorio local (Kind) no muestra tal cual:
etcd de una sola instancia en Kind frente al clúster Raft de 3-5 miembros que recomienda Kubernetes
en producción (etapa `etcd`), y el límite real de `kubectl apply --dry-run=server` según la bitácora
de un asistente del curso (etapa `apiserver`). `hadolint` y `kubeconform` se agregan como ejemplo de
herramientas de industria que no están en el material del curso; se marcan como tales en sus fichas.

### GIFs para este README

Los GIFs de `../gifs/` se generaron en la máquina `war` (Windows con WSL), porque esta MacBook está
corta de recursos para correr un Chromium headless con WebGL. El proceso: copiar el HTML por `scp`,
renderizar con Playwright + Chromium headless (`--use-gl=angle --use-angle=swiftshader`) a 1000×625,
capturar una secuencia de PNG y convertirla con `ffmpeg` (paleta optimizada, ancho ~800 px, 10-15
fps). Ver `../gifs/README.md` para el detalle de cada uno.

## KubeCafé por dentro: el Proyecto Final (`proyecto-final/`)

Explica, sin leer una terminal, lo que pasa en el video demo del Proyecto Final KubeCafé Express sobre
el clúster Kind real (1 control-plane + 2 workers, Cilium). Siete estaciones, en el orden del video:
Harbor, un pedido de punta a punta, hora pico (HPA de 1 a 4), caos en la bodega (se borra
`kubecafe-bodega-db-0` y no se pierde ningún pedido), Zero Trust (NetworkPolicy, 403 y Pod Security
restricted), GitOps con Argo CD (Self-Heal y Auto-Sync) y el tablero de Prometheus y Grafana.

Cada número sale de la bitácora o de las evidencias de la entrega en el fork
(`aportes-comunidad/soluciones-retos/criguex/proyecto-final/`). Lo que no se midió, la ficha lo dice;
por ejemplo, el hueco del tablero de Grafana del 9-dic, que fue WSL apagando el clúster.

Archivos: `proyecto-final/datos.js` (los datos y sus fuentes) y `proyecto-final/kubecafe-por-dentro.html`
(un solo HTML que abre sin servidor). Se reconstruye igual que la figura anterior:

```bash
cd ~/Projects/explain-in-3d
node build.mjs \
  ~/Projects/kubecafe-qa/docs/3d/proyecto-final/datos.js \
  ~/Projects/kubecafe-qa/docs/3d/proyecto-final/kubecafe-por-dentro.html
```
