# 🚨 RETO 4 DOCKER: La fuga de secretos y contexto pesado por falta de .dockerignore 🚨
#
# Síntoma:
# 1. Al construir esta imagen:
#    docker build -t reto-leak:v1.0 semana-00-fundamentos-docker/2.reto-roto/04-dockerignore-y-archivos-secretos
# 2. Si alguien ejecuta:
#    docker run --rm reto-leak:v1.0 ls -la
#    docker run --rm reto-leak:v1.0 cat .env
#    ¡Podrá leer las claves privadas y secretos que estaban en tu máquina de desarrollo!
#
# Misión:
# 1. Crea un archivo '.dockerignore' en esta carpeta para evitar que '.env', archivos temporales
#    y carpetas de desarrollo se copien dentro de la imagen.
# 2. Corrige el 'COPY . .' en este Dockerfile para copiar únicamente los archivos necesarios.
#
# --- Diagnóstico QA (criguex) ---
# Reproducido con el original: 'docker run --rm kcqa-04-orig cat .env' imprimió las
# credenciales de ejemplo (DATABASE_URL, JWT_SECRET_KEY, AWS_ACCESS_KEY_ID,
# AWS_SECRET_ACCESS_KEY). 'docker run --rm kcqa-04-orig ls -la' mostró '.env' dentro de
# /app porque 'COPY . .' copia TODO el contexto de build y no existía '.dockerignore'.
# Ajuste aplicado (defensa en profundidad, dos capas independientes):
#   1) se agrega '.dockerignore' (excluye .env, *.log, *.tmp, .git/, README.md) para que
#      '.env' nunca entre al contexto de build que ve el daemon de Docker.
#   2) se cambia 'COPY . .' por 'COPY --chown=appuser:appgroup app.py .' para copiar
#      explícitamente solo lo necesario, aunque alguien borre el .dockerignore por error.

FROM python:3.12-alpine

WORKDIR /app

RUN addgroup -g 10001 -S appgroup && \
    adduser -u 10001 -S appuser -G appgroup

# ✅ FIX: se copia explícitamente solo app.py (en vez de 'COPY . .'), con chown al usuario
# sin privilegios. Verificado con: docker run --rm <imagen> cat .env -> "No such file or directory".
COPY --chown=appuser:appgroup app.py .

USER appuser

EXPOSE 8080

CMD ["python", "app.py"]
