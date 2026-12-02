# 🚨 RETO 3 DOCKER: El contenedor que corre como root (Falla en Kubernetes Seguro) 🚨
#
# Síntoma:
# 1. Al correr 'docker run --rm reto-root whoami', verás que responde 'root' (UID 0).
# 2. Al aplicar este Pod en Kubernetes con políticas de seguridad estrictas (pod-seguro.yaml),
#    el Pod falla con error:
#    'CreateContainerConfigError: container has runAsNonRoot and image will run as root'
#
# Pista:
# Para cumplir con las mejores prácticas de seguridad de contenedores (Least Privilege),
# debes:
# 1. Crear un grupo y un usuario no privilegiado (ej. 'appuser' con UID 10001).
# 2. Asignar los archivos al usuario usando '--chown' en la instrucción COPY.
# 3. Declarar la instrucción 'USER' antes de ejecutar el comando CMD.
#
# --- Diagnóstico QA (criguex) ---
# Reproducido con el original: 'docker run --rm kcqa-03-orig whoami' devolvió 'root' y
# 'docker run --rm kcqa-03-orig id -u' devolvió '0'. 'docker inspect --format
# "{{.Config.User}}" kcqa-03-orig' devolvió vacío (sin USER declarado -> hereda root de la
# imagen base). curl al endpoint HTTP confirmó '"alerta": "... corriendo como
# superusuario (root)!"'.
# Causa raíz: el Dockerfile original nunca crea un usuario sin privilegios ni declara USER,
# así que el proceso queda con UID 0 por defecto (el de la imagen base).
# Ajuste aplicado: se crea 'appuser:appgroup' (UID/GID 10001), se copia el archivo con
# '--chown=appuser:appgroup' y se declara 'USER appuser' antes del CMD.

FROM python:3.12-alpine

WORKDIR /app

# ✅ FIX: usuario y grupo sin privilegios (UID/GID 10001) -> principio de menor privilegio.
RUN addgroup -g 10001 -S appgroup && \
    adduser -u 10001 -S appuser -G appgroup

# ✅ FIX: se asigna la propiedad del archivo al usuario no privilegiado.
COPY --chown=appuser:appgroup app.py .

# ✅ FIX: el proceso principal (PID 1) corre como appuser (UID 10001), no como root.
# Verificado con: docker run --rm <imagen> id -u  ->  10001
USER appuser

EXPOSE 8080

CMD ["python", "app.py"]
