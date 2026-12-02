# 🚨 RETO 2 DOCKER: El contenedor que se apaga por falta de variable de entorno (ENV) 🚨
#
# Síntoma:
# 1. Haces 'docker build -t reto-docker-02 semana-00-fundamentos-docker/2.reto-roto/02-variable-entorno-faltante'
# 2. Corres el contenedor con 'docker run -d -p 8080:8080 --name mi-api-02 reto-docker-02'
# 3. Al hacer 'docker ps', ¡el contenedor NO está corriendo!
# 4. Al hacer 'docker ps -a' ves 'Exited (1)'.
# 5. Al hacer 'docker logs mi-api-02' verás el error:
#    "ERROR FATAL: La variable de entorno obligatoria 'APP_SECRET_TOKEN' no fue proporcionada."
#
# Pista:
# En Docker puedes solucionar esto de dos formas:
# Opción A: Declarar un valor por defecto en este Dockerfile usando la instrucción 'ENV APP_SECRET_TOKEN=...'.
# Opción B: Pasarle la variable en tiempo de ejecución con 'docker run -e APP_SECRET_TOKEN="mi-valor" ...'.
#
# --- Diagnóstico QA (criguex) ---
# Reproducido con el original: 'docker run -d -p 18002:8080 --name kcqa-02-orig kcqa-02-orig'
# quedó en 'Exited (1)' según 'docker ps -a'. 'docker logs kcqa-02-orig' confirmó la causa
# raíz: app.py hace sys.exit(1) cuando os.environ.get("APP_SECRET_TOKEN") es None, porque el
# Dockerfile nunca declara esa variable y no se pasó con '-e'. 'curl http://localhost:18002'
# devolvió 'Connection refused' (el proceso ya estaba muerto).
# Ajuste aplicado: se usa la Opción A (valor por defecto con ENV) para que el contenedor
# arranque sin flags adicionales. En un entorno real este valor DEBE sobreescribirse con
# 'docker run -e APP_SECRET_TOKEN=...' o un gestor de secretos; nunca debe quedarse el de dev.

FROM python:3.12-alpine

WORKDIR /app

RUN addgroup -g 10001 -S appgroup && \
    adduser -u 10001 -S appuser -G appgroup

COPY --chown=appuser:appgroup app.py .

# ✅ FIX: valor por defecto para desarrollo local; en producción se debe sobreescribir con
# 'docker run -e APP_SECRET_TOKEN=...' o un gestor de secretos (nunca dejar este valor fijo).
ENV APP_SECRET_TOKEN="token-local-dev-12345"

USER appuser

EXPOSE 8080

CMD ["python", "app.py"]
