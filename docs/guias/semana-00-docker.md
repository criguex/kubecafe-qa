# Guía de estudio — Semana 00: Fundamentos de Docker

Fuentes: material oficial del curso (`semana-00-fundamentos-docker/`, PDF `0.Fundamentos-Docker.pdf` de 24 diapositivas), sesión 2 en vivo ([youtu.be/z2V8XDht4bI](https://youtu.be/z2V8XDht4bI), unas 3 h 37 min) con marcas de tiempo verificadas en su transcripción. La sesión 1 ([youtu.be/cHJLdvLTKGo](https://youtu.be/cHJLdvLTKGo), unas 2 h) es teoría que coincide con el PDF, también con marcas de tiempo verificadas.

Los subtítulos son automáticos; los términos técnicos se corrigieron por contexto.

## Avisos de logística (lo que más importa)

- **Horario:** martes y jueves de 6 a 8 p.m. (sesión 1, 1:57 aprox.: "nos vemos martes y jueves de 6 a 8 p.m."). Los videos se suben al día siguiente.
- **Asistencia** (sesión 2, 2:00:35–2:04:20): se registra solo al inicio de la sesión, más o menos los primeros 15 minutos. Con ese registro llega el enlace de la sesión siguiente. Registrarse siempre antes de empezar.
- **Licencia premium de la plataforma de laboratorios** "hasta el 4 de diciembre" (sesión 2, 0:03:58). Es para quienes la recibieron al inicio; no está claro que aplique a quien entra tarde.
- No se menciona fecha límite de entregas ni certificado.
- Dudas: grupo de WhatsApp (mencionado al cierre, 3:36:41).
- Cómo hacer el PR (1:26:11–1:30:09): fork, rama, resolver, PR. Hay un video del canal sobre el proceso.

## Analogía KubeCafé de la semana

| Concepto | En KubeCafé |
|---|---|
| Código fuente | Grano verde |
| Dockerfile | Receta del tostador |
| Imagen | Bolsa de café sellada (inmutable) |
| Registry (Harbor, Hub) | Bodega mayorista |
| Contenedor | Taza servida |
| Volumen / bind mount | Caja fuerte anclada al carrito / acceso directo |
| Red bridge propia | Walkie-talkie entre vendedores |
| Trivy | Inspector de salubridad con rayos X |

## Conceptos clave

- **VM o contenedor:** la VM virtualiza hardware; el contenedor comparte el kernel. El aislamiento lo dan los **namespaces** (PID, NET, MNT) y los límites de recursos, los **cgroups**.
- **Kubernetes ya no usa Docker para correr contenedores:** usa containerd vía CRI. Las imágenes OCI que construyes con Docker sirven igual.
- **Dockerfile:**
  - `COPY` es preferible a `ADD`.
  - `EXPOSE` documenta el puerto, no lo publica.
  - `CMD` se sobreescribe fácil; `ENTRYPOINT` no.
  - `USER` define quién corre el proceso.
  - `ENV` nunca para secretos reales: quedan en el historial de la imagen y se ven en `docker inspect`.
- **Secretos bien manejados:** `RUN --mount=type=secret` en el build, archivo montado `:ro` en runtime o `secrets:` en Compose.
- **Multi-stage:** compilar en una imagen grande y copiar solo el binario a una pequeña (de cientos de MB a unos 10 MB).
- **Redes:** red bridge propia (`docker network create`) para tener DNS por nombre; la red `bridge` por defecto no lo tiene.
- **Persistencia:** la capa del contenedor es efímera. Los volúmenes los gestiona Docker (bases de datos); los bind mounts dependen del host (desarrollo con recarga en caliente).
- **Calidad:**
  - imágenes `-alpine` o `-slim`;
  - `.dockerignore` estricto;
  - usuario no root;
  - `trivy image` y `trivy config` para vulnerabilidades y malas prácticas;
  - `hadolint` para lint;
  - `docker history` o `dive` para ver capas.
- **Por qué Kubernetes:** Docker opera en un nodo y nadie reinicia lo que se cae. Kubernetes agrega autorreparación, rolling updates, balanceo y escalado.

### De Docker a Kubernetes (se usa todo el curso)

| Docker | Kubernetes |
|---|---|
| `docker run -d -p 8080:80` | Pod o Deployment en YAML + `kubectl apply` |
| `docker ps` / `logs -f` / `exec -it` | `kubectl get pods` / `logs -f` / `exec -it -- sh` |
| Redes | CNI + Service |
| Volúmenes | PV / PVC |
| `--memory`, `--cpus` | `resources.requests/limits` |
| `--restart unless-stopped` | `restartPolicy` + Deployment |
| `-e VAR=...` | ConfigMap / Secret |
| `USER` | `securityContext.runAsNonRoot` |

## Comandos esenciales

```bash
docker build -t app:v1 .                          # construir la imagen
docker run -d --name app -p 8080:8080 app:v1      # correr en segundo plano con puerto publicado
docker ps -a                                      # ver también los contenedores detenidos (Exited)
docker logs -f app                                # seguir los logs
docker exec -it app sh                            # entrar al contenedor
docker run --rm app:v1 id -u                      # verificar que no corre como root (0)
docker inspect app --format '{{.State.ExitCode}}' # código de salida
docker history app:v1                             # capas de la imagen
docker network create red-cafetera                # red con DNS por nombre
docker volume create datos                        # volumen persistente
trivy image app:v1                                # vulnerabilidades de la imagen
trivy config Dockerfile                           # malas prácticas del Dockerfile
```

## Sesión 1: qué ver y qué saltar

Solo teoría con diapositivas; los laboratorios quedaron para la sesión 2.

| Tramo | Contenido | Para ti |
|---|---|---|
| 0:00:00–0:22:15 | Bienvenida, plataforma de licencias, tutorial de git y PR | Saltar |
| 0:22:50–0:44:58 | Por qué contenedores, VM vs contenedor, namespaces y cgroups, arquitectura, dockershim a containerd, Podman | 1.5x |
| 0:45:52–0:55:39 | Instrucciones del Dockerfile con la analogía del café | 1.5x |
| 0:56:31–1:05:45 | Capas, caché, multi-stage (Python y Go) | 1.5x |
| 1:06:28–1:20:37 | Ciclo de comandos, variables, secretos, push y pull | Saltar si dominas Docker |
| 1:26:00–1:39:00 | Volúmenes, redes, Compose comparado con Pods | 1.5x (la comparación con K8s sirve) |
| 1:41:04–1:44:58 | Seguridad: Trivy, Scout, Dive, hadolint; Swarm vs Kubernetes | Ver |
| 1:45:00–1:58:56 | Licencias, asistencia, rifas | Saltar salvo el aviso de asistencia |

## Sesión 2: qué ver y qué saltar

| Tramo | Contenido | Para ti |
|---|---|---|
| 0:19:28–0:22:03 | Analogía del café completa | Ver |
| 0:23:40–0:52:00 | Lab 1 nginx: build, foreground, `0.0.0.0`, primer Trivy (CVE crítica en brotli-libs), `trivy config` | Ver a 1.5x |
| 0:58:00–1:06:00 | Trivy en CI/CD, Docker Scout, por qué no quemar contraseñas | Ver |
| 1:06:06–1:25:50 | Lab 2 API Python sin root, `.dockerignore`, HEALTHCHECK, Alpine vs Debian en Trivy | Ver a 1.5x |
| 1:26:11–1:30:09 | Cómo hacer el PR | Ver |
| 1:33:01–1:51:17 | Lab 3 redes: backend oculto, DNS interno | 1.5x |
| 1:51:25–2:32:17 | Lab 4 volúmenes; error de permisos real en bind mount con appuser | Ver el error (debug real); saltar 2:07:01–2:18:20 |
| 2:35:03–3:03:02 | Lab 5 Harbor y registry local con Compose | 1.5x |
| 3:03:02–3:36:36 | Lab 6 Ollama: IA local, solo en `127.0.0.1`, nunca montar `docker.sock` | Opcional |
| 0:00:00–0:19:06 | Bienvenida, plataforma de labs, agenda | Saltar |

La sesión 2 no resuelve los retos rotos en vivo: son tarea (0:19:02).

## Retos rotos: qué investigar

Ya resueltos y probados; ver [hallazgos](../semana-00/hallazgos.md) y la [matriz de trazabilidad](../semana-00/matriz-trazabilidad.md).

| Reto | Síntoma | Qué investigar |
|---|---|---|
| 01 | El contenedor termina solo, `Exited (0)` | `docker ps -a`, `docker logs`; qué proceso queda como PID 1 |
| 02 | `Exited (1)` con error de variable | `docker logs`; de dónde sale una variable de entorno en build y en run |
| 03 | `whoami` responde root | `docker run --rm img id -u`; qué hace `USER` y `COPY --chown` |
| 04 | El `.env` aparece dentro de la imagen | `docker run --rm img cat .env`; qué copia `COPY . .` |
| 05 | `Connection refused` desde el host | Interfaz y puerto donde escucha la app frente a `EXPOSE` y `-p` |

## Gamificación (según el código del bot)

- +10 XP por registro.
- +10 XP por reto validado.
- +10 XP por bitácora semanal.
- Timonel: 2 semanas completas.
- Capitán: el código del bot (`scripts/generar-asistentes.js`) pide 6 semanas completas, aunque la documentación dice 7.
