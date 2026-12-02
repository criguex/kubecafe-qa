# Hallazgos - Semana 00 (Docker) - criguex

Para cada reto: sintoma observado, como se diagnostico (comando + salida clave), causa raiz,
arreglo aplicado y la leccion para recordar. Escrito para repasar rapido.

## Reto 01 - dockerfile-roto (el contenedor se apaga solo)

- **Sintoma:** `docker run -d -p 8080:80 ... reto-docker-01` y el contenedor desaparece de
  `docker ps` casi al instante.
- **Diagnostico:** `docker ps -a` mostro `Exited (0)`; `docker logs <id>` no mostro ningun
  error (nginx arranco bien, solo que no se quedo).
- **Causa raiz:** el `CMD ["nginx"]` original deja que nginx haga *fork* a segundo plano
  (su comportamiento por defecto). El proceso que Docker usa como PID 1 termina de
  inmediato, y para Docker eso significa "el trabajo ya acabo" -> apaga el contenedor.
- **Arreglo:** `CMD ["nginx", "-g", "daemon off;"]` para que el proceso maestro de nginx se
  quede en primer plano como PID 1.
- **Leccion:** en Docker, el contenedor vive mientras viva su PID 1. Cualquier proceso que
  se demonice (fork a background) sin dejar algo corriendo en primer plano mata el
  contenedor, aunque "todo haya ido bien".

## Reto 02 - variable-entorno-faltante (ENV obligatoria)

- **Sintoma:** `docker run -d -p 8080:8080 ... reto-docker-02` sin pasar `-e`, y el
  contenedor queda `Exited (1)`.
- **Diagnostico:** `docker logs <id>` mostro el mensaje explicito:
  `ERROR FATAL: La variable de entorno obligatoria 'APP_SECRET_TOKEN' no fue proporcionada.`
- **Causa raiz:** `app.py` hace `sys.exit(1)` si `os.environ.get("APP_SECRET_TOKEN")` es
  `None`, y el Dockerfile original tenia la linea `ENV APP_SECRET_TOKEN=...` comentada.
- **Arreglo:** se agrego `ENV APP_SECRET_TOKEN="token-local-dev-12345"` como valor por
  defecto de desarrollo. En un entorno real ese valor se debe sobreescribir con
  `docker run -e APP_SECRET_TOKEN=...` o un gestor de secretos.
- **Leccion:** una imagen no hereda las variables de entorno de la maquina que la
  construye ni de quien corre el build; si tu app exige una variable, decide si le pones
  un default seguro para desarrollo o si prefieres que falle fuerte (fail-fast) hasta que
  alguien la configure explicitamente.
- **Hallazgo QA sobre el bot del curso:** el validador oficial (`CHALLENGE_VALIDATORS['semana-00']`
  en `scripts/generar-asistentes.js`, reto `02`) no solo revisa el Dockerfile: si no
  encuentra `ENV APP_SECRET_TOKEN` en ningun archivo, cae a un segundo camino que LEE el
  `README.md` del estudiante y busca las palabras `APP_SECRET_TOKEN` junto con `-e`/`--env`.
  Se probo (en una carpeta descartable, fuera de la solucion real de criguex) revertir el
  Dockerfile del reto 02 al original 100% roto dejando el README.md intacto, y
  `evaluateUserProgress` igual marco el reto 02 como resuelto. Es decir: el bot puede dar
  credito a un reto que en la practica sigue roto, solo porque el texto de la consigna
  (que ya trae esas palabras) sigue ahi. Nuestro arnes QA de Docker (run.sh) SI detecta
  esto, porque corre el contenedor de verdad en vez de leer texto.

## Reto 03 - contenedor-como-root

- **Sintoma:** `docker run --rm reto-root whoami` responde `root`.
- **Diagnostico:** `docker run --rm <img> id -u` devolvio `0`; `docker inspect --format
  '{{.Config.User}}'` devolvio vacio (sin `USER` declarado, hereda root de la imagen base).
- **Causa raiz:** el Dockerfile original nunca crea un usuario sin privilegios ni declara
  `USER`.
- **Arreglo:** se crea `appgroup`/`appuser` (UID/GID 10001), se copia el archivo con
  `--chown=appuser:appgroup` y se declara `USER appuser` antes del `CMD`.
- **Leccion:** sin una instruccion `USER` explicita, el proceso corre como el usuario por
  defecto de la imagen base (casi siempre root). El principio de menor privilegio en
  contenedores se aplica igual que en cualquier sistema: crear un usuario de aplicacion y
  usarlo.

## Reto 04 - dockerignore-y-archivos-secretos

- **Sintoma:** `docker run --rm reto-leak:v1.0 cat .env` imprime credenciales de ejemplo
  (DATABASE_URL, JWT_SECRET_KEY, AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY).
- **Diagnostico:** `docker run --rm <img> ls -la` mostro `.env` dentro de `/app`.
- **Causa raiz:** el Dockerfile usa `COPY . .` y no existia un `.dockerignore`, asi que TODO
  el contexto de build (incluido `.env`) se copio dentro de la imagen.
- **Arreglo (dos capas independientes, defensa en profundidad):**
  1. se agrego `.dockerignore` excluyendo `.env`, `*.log`, `*.tmp`, `.git/` y `README.md`.
  2. se cambio `COPY . .` por `COPY --chown=appuser:appgroup app.py .` (copia explicita).
- **Leccion:** `.dockerignore` protege el contexto de build completo (util contra
  "se me olvido" en cualquier COPY futuro); un `COPY` explicito protege aunque alguien
  borre el `.dockerignore` por error. Ninguna de las dos capas por si sola basta si la otra
  tambien falla: el mutante de esta carpeta prueba exactamente eso (hay que romper ambas
  para que la fuga reaparezca).

## Reto 05 - puerto-y-host-desalineado

- **Sintoma:** `docker ps` muestra el contenedor `Up`, pero `curl http://localhost:8080`
  da `Connection refused` o `Empty reply from server`.
- **Diagnostico:** revisando `app.py`, el servidor escuchaba en `PORT=5000` (no 8080) y en
  `HOST="127.0.0.1"`.
- **Causa raiz (dos errores independientes):**
  1. el puerto de la app (5000) no coincidia con el `EXPOSE`/`-p 8080:8080`.
  2. `127.0.0.1` dentro de un contenedor es el loopback *interno* de ESE contenedor; el
     trafico que Docker reenvia desde el host llega por la interfaz de red del contenedor,
     no por loopback, asi que una app atada solo a `127.0.0.1` rechaza ese trafico aunque
     el puerto sea el correcto.
- **Arreglo:** `PORT = int(os.environ.get("PORT", 8080))` y `HOST = "0.0.0.0"`.
- **Leccion:** dentro de un contenedor casi siempre se quiere escuchar en `0.0.0.0` (todas
  las interfaces), y el puerto de la app, el `EXPOSE` del Dockerfile y el `-p` de
  `docker run` son tres numeros independientes que hay que alinear a mano.

## Nota general

En los 5 retos, la prueba "negativa" confirmo que el ORIGINAL incumple el requisito (eso es
lo esperado: asi sabemos que la prueba realmente detecta el bug y no esta maquillada), la
prueba "positiva" confirmo que la copia corregida de criguex cumple, y el mutante de cada
reto murio (fue detectado) al reintroducir exactamente el defecto original en una copia
temporal. El detalle completo, con comandos, digests de imagen y rutas de evidencia, esta en
`docs/semana-00/matriz-trazabilidad.md` y en `evidencias/semana-00/<timestamp>/`.
