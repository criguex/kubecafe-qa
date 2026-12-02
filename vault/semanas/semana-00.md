**Estado:** resuelto — 5/5 retos, 16 PASA / 0 FALLA — [PR #178](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/178)

# Semana 00 — Fundamentos de Docker

Vuelve a [[Home]]. Siguiente: [[semana-01]]. Método usado: [[pruebas-negativa-positiva-mutante]] y [[trazabilidad-y-evidencia]]. Bitácora: [[bitacora-semana-00]].

## Concepto

Una imagen Docker es una "bolsa sellada": receta (`Dockerfile`) + código + dependencias, inmutable. Un contenedor es esa bolsa puesta a correr. El aislamiento lo dan los namespaces (PID, NET, MNT) y los cgroups; Kubernetes ya no usa Docker para correr contenedores (usa containerd vía CRI), pero las imágenes OCI que arma Docker sirven igual. Por qué hace falta Kubernetes después de Docker: Docker opera en un nodo y nadie repone lo que se cae; Kubernetes agrega autorreparación, rolling updates, balanceo y escalado.

Guía completa: `docs/guias/semana-00-docker.md`.

## Analogía KubeCafé

| Concepto | En KubeCafé |
|---|---|
| Código fuente | Grano verde |
| Dockerfile | Receta del tostador |
| Imagen | Bolsa de café sellada (inmutable) |
| Contenedor | Taza servida |
| Volumen / bind mount | Caja fuerte anclada al carrito / acceso directo |
| Red bridge propia | Walkie-talkie entre vendedores |
| Trivy | Inspector de salubridad con rayos X |

## Retos

### Reto 01 — dockerfile-roto (la taza que se apaga sola)

- **Síntoma:** el contenedor desaparece de `docker ps` casi al instante (`Exited (0)`).
- **Diagnóstico:** `docker ps -a` muestra `Exited (0)`; `docker logs` no muestra error (nginx arrancó bien, solo no se quedó).
- **Causa raíz:** `CMD ["nginx"]` deja que nginx haga fork a segundo plano; el PID 1 termina de inmediato y Docker apaga el contenedor.
- **Arreglo:** `CMD ["nginx", "-g", "daemon off;"]` para que el proceso maestro quede en primer plano como PID 1.
- **Lección:** el contenedor vive mientras viva su PID 1; cualquier proceso que se demonice sin dejar algo en primer plano mata el contenedor, aunque "todo haya ido bien".

### Reto 02 — variable-entorno-faltante (ENV obligatoria)

- **Síntoma:** sin pasar `-e`, el contenedor queda `Exited (1)`.
- **Diagnóstico:** `docker logs` muestra `ERROR FATAL: La variable de entorno obligatoria 'APP_SECRET_TOKEN' no fue proporcionada.`
- **Causa raíz:** `app.py` hace `sys.exit(1)` si falta `APP_SECRET_TOKEN`; el Dockerfile original tenía el `ENV` comentado.
- **Arreglo:** `ENV APP_SECRET_TOKEN="token-local-dev-12345"` como valor de desarrollo (en real se sobreescribe con `-e` o un gestor de secretos).
- **Lección:** una imagen no hereda variables de entorno de quien la construye; hay que decidir si se pone un default de desarrollo o si se prefiere fallar fuerte hasta que alguien la configure.
- **Hallazgo QA sobre el bot del curso:** ver [[validador-26-bugs]] — el validador oficial puede dar por resuelto este reto solo por el texto del README, sin que el Dockerfile funcione de verdad.

### Reto 03 — contenedor-como-root

- **Síntoma:** `docker run --rm img whoami` responde `root`.
- **Diagnóstico:** `id -u` devuelve `0`; `docker inspect --format '{{.Config.User}}'` vacío (sin `USER`, hereda root de la imagen base).
- **Causa raíz:** el Dockerfile original nunca crea un usuario sin privilegios ni declara `USER`.
- **Arreglo:** se crea `appgroup`/`appuser` (UID/GID 10001), `COPY --chown=appuser:appgroup` y `USER appuser` antes del `CMD`.
- **Lección:** sin `USER` explícito, el proceso corre como el usuario por defecto de la imagen base (casi siempre root); principio de menor privilegio igual que en cualquier sistema.

### Reto 04 — dockerignore-y-archivos-secretos

- **Síntoma:** `cat .env` dentro del contenedor imprime credenciales de ejemplo (DATABASE_URL, JWT_SECRET_KEY, claves AWS).
- **Diagnóstico:** `ls -la` muestra `.env` dentro de `/app`.
- **Causa raíz:** `COPY . .` sin `.dockerignore` copia todo el contexto de build, incluido `.env`.
- **Arreglo (defensa en profundidad, dos capas):** `.dockerignore` excluyendo `.env`, `*.log`, `*.tmp`, `.git/`, `README.md`; y `COPY --chown=appuser:appgroup app.py .` (copia explícita) en vez de `COPY . .`.
- **Lección:** ninguna de las dos capas basta sola si la otra también falla; el mutante de este reto prueba exactamente eso.

### Reto 05 — puerto-y-host-desalineado

- **Síntoma:** `docker ps` muestra `Up`, pero `curl http://localhost:8080` da `Connection refused` / `Empty reply`.
- **Diagnóstico:** la app escuchaba en `PORT=5000` (no 8080) y en `HOST="127.0.0.1"`.
- **Causa raíz (dos fallos independientes):** el puerto de la app no coincidía con el `EXPOSE`/`-p`; y `127.0.0.1` dentro del contenedor es loopback interno, no la interfaz por la que Docker reenvía tráfico del host.
- **Arreglo:** `PORT = int(os.environ.get("PORT", 8080))` y `HOST = "0.0.0.0"`.
- **Lección:** dentro de un contenedor casi siempre se quiere escuchar en `0.0.0.0`; el puerto de la app, el `EXPOSE` y el `-p` son tres números independientes que hay que alinear a mano.

## Evidencia y trazabilidad

- Hallazgos completos: `docs/semana-00/hallazgos.md`
- Matriz de trazabilidad: `docs/semana-00/matriz-trazabilidad.md`
- Corridas: `evidencias/semana-00/<timestamp>/` (5 corridas registradas el 2026-12-02)
- Soluciones: `fork-snapshot/semana-00/`

Explicación sin tecnicismos de esta semana: [[explicacion-y-notebooklm]] (sección Semana 00). Hallazgo sobre el validador del bot documentado en [[validador-26-bugs]].
