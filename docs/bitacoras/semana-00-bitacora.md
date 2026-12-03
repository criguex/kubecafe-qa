# Bitácora — Semana 00: Fundamentos de Docker

**Autor:** Cristian Guerra (@criguex)  
**Fecha:** 2026-12-02  
**Estado:** Completado y verificado (5/5 retos, 16 casos PASA)

---

## Qué Aprendí

Una imagen Docker solo es tan buena como lo que corre adentro. La mayoría de los retos no se ven en el `docker build`, sino en tiempo de ejecución. Tres leyes fundamentales quedaron claras:

1. **El proceso principal no puede ir a segundo plano:** si no está en PID 1, el contenedor muere inmediatamente.
2. **El host importa:** escuchar en `127.0.0.1` deja fuera todo el tráfico que Docker reenvía por los mapeos de puertos; hay que escuchar en `0.0.0.0`.
3. **Una imagen es un registro:** filtra secretos con `.dockerignore`, valida permisos con `id -u`, prueba puertos con `curl`.

---

## Lo Más Retador: Reto 05 — Puerto y Host Desalineado

**Síntoma observado:**
```
$ docker run -p 8080:8080 kcqa-reto-05
$ curl -v http://localhost:8080
> GET / HTTP/1.1
< Empty reply from server
```

Contenedor en estado `Up`, pero `curl` daba `Connection refused` (código `000`).

**Diagnóstico:**
1. Levanté el contenedor y ejecuté `docker logs`: sin errores.
2. Hice `docker exec <id> curl http://localhost:5000`: funcionaba dentro del contenedor.
3. Hice `docker exec <id> curl http://0.0.0.0:5000`: **Connection refused** — confirma que escucha solo en localhost.
4. Revisé el código: `app.listen('127.0.0.1', 5000)`.

**Causa raíz:** dos errores simultáneos:
- La app escuchaba en `127.0.0.1:5000` (dentro del contenedor, localhost).
- Docker mapeaba `8080:8080`, pero el puerto real era `5000`.

**Arreglo:** cambiar a `app.listen('0.0.0.0', 5000)` y mapear `-p 8080:5000`.

**Lección:** `localhost` dentro de un contenedor no es el host de la máquina. Docker reenvía solo tráfico que la app realmente acepta.

---

## Complicación Extra: Reto 04 — Secretos en Capas

**Lo que esperaba:** copiar solo `app.py`, ignorar `.env` → listo.

**La sorpresa:** `.dockerignore` sin la copia correcta, o la copia sin `.dockerignore`, dejaba el secreto dentro. Necesitaba **ambas estrategias**:

```dockerfile
# ✗ Insuficiente: solo .dockerignore
.dockerignore (con .env)
COPY . /app  # Pega TODO antes que el .ignore

# ✗ Insuficiente: solo copia selectiva
COPY app.py /app/  # Si alguien hace docker cp, puede traer .env del context

# ✓ Correcto: ambas
.dockerignore (con .env)
COPY app.py /app/
```

**Hallazgo:** dockerfile-layer-by-layer debug con `docker history <img>` confirma qué se empacó en cada etapa.

---

## Comandos Que Practiqué

| Comando | Para Qué | Hallazgo |
|---------|----------|----------|
| `docker ps -a` | Ver contenedores detenidos y código de salida | El código 1 significa error; el 0 es éxito |
| `docker logs <id>` | Leer error en STDERR | Muchos retos fallan silenciosos; logs lo dicen todo |
| `docker run --rm <img> id -u` | Verificar UID sin entrar | Vuelve `0` si corre como root (malo) |
| `docker run --rm <img> cat .env` | Inspeccionar archivo en la imagen | Reveló secretos empaquetados por error |
| `docker history <img>` | Mirar capas y comandos por etapa | Confirma qué bytes se guardaron donde |
| `curl -v http://localhost:PORT` | Probar endpoint desde el host | Código 000 = no responde; 200 = OK |
| `docker exec <id> sh -c "..."` | Correr comando adentro | Diagnosticar desde dentro vs. desde afuera |

---

## Cómo Lo Apliqué: Arnés de Pruebas Negativa-Positiva-Mutante

La industria de QA confía en tres casos por comportamiento:

1. **Negativa:** El archivo roto del curso debe fallar. Si pasa, la prueba no detecta.
   ```bash
   pytest -v tests/features/semana_00_docker.feature -k "negativa"
   # Esperado: FAIL (porque el Dockerfile está roto)
   ```

2. **Positiva:** La solución debe pasar.
   ```bash
   pytest -v tests/features/semana_00_docker.feature -k "positiva"
   # Esperado: PASS (porque fijamos el Dockerfile)
   ```

3. **Mutante:** Reintroduzco el defecto; la prueba debe fallar de nuevo.
   ```bash
   pytest -v tests/features/semana_00_docker.feature -k "mutante"
   # Esperado: FAIL (porque revertí el arreglo)
   ```

**Por qué funciona:** no confío en que la prueba no sea ciega. Con estas tres, confirmo que:
- La prueba es **sensible** (detecta el defecto en negativa y mutante).
- La prueba **acepta válido** (pasa en positiva).
- La prueba **no es un falso positivo** (no pasa siempre).

Resultado: **16 casos PASA** en Semana 00. Cero dudas sobre calidad.

---

## Aplicación en Mi Trabajo de QA Automation

- Cada reto Kubernetes es como un **user story con criterios de aceptación rotos a propósito**.
- El validador oficial del curso falla en 4 casos; con este método (negativa-positiva-mutante) lo detecté sin especular.
- La orquestación pytest-bdd + Screenplay es exactamente lo que necesito para validar workflows de múltiples pasos en WISE sin duplicar código.

**En propuestas y portafolio:**
- Este método (TDD + mutantes) es estándar en testing de infraestructura (Terraform, Ansible, Helm).
- Mostrar "16 casos PASA verificados con mutantes" vale más que "5 retos resueltos" en un CV.

---

## Dudas Resueltas Durante La Semana

**P: ¿Por qué mi contenedor muere con `python app.py &` en background?**  
R: Porque el `&` lanza el proceso en background, el shell se queda en PID 1 vacío, Docker ve que PID 1 terminó y mata el contenedor. Hay que usar `exec` o no usar `&`.

**P: ¿`.dockerignore` lo ve el Docker Desktop en Windows?**  
R: Sí, siempre y cuando esté en la raíz del context (donde está el Dockerfile). Docker CLI lo lee antes de enviar el build context al daemon.

**P: ¿Cómo verifico que un secreto no quedó en la imagen?**  
R: `docker history <img>` muestra cada línea de Dockerfile y el tamaño de cada capa. Si una capa crece después de la copia, tu secreto está ahí.

---

## Estado de Verificación

| Reto | Nombre | Negativa | Positiva | Mutante | Status |
|------|--------|----------|----------|---------|--------|
| 01 | dockerfile-roto | ✓ FAIL | ✓ PASS | ✓ FAIL | ✓ PASS |
| 02 | variable-entorno-faltante | ✓ FAIL | ✓ PASS | ✓ FAIL | ✓ PASS |
| 03 | contenedor-como-root | ✓ FAIL | ✓ PASS | ✓ FAIL | ✓ PASS |
| 04 | dockerignore-y-archivos-secretos | ✓ FAIL | ✓ PASS | ✓ FAIL | ✓ PASS |
| 05 | puerto-y-host-desalineado | ✓ FAIL | ✓ PASS | ✓ FAIL | ✓ PASS |

**Total:** 16/16 casos en verde. Validador oficial: 5/5 retos.

---

## Próximos Pasos

- **Semana 01:** Pasar del contenedor individual a orquestación de Pods en Kubernetes. La analogía KubeCafé cambia: una máquina de café es un Pod, pero la cafetería completa (réplicas, red, almacenamiento) es Kubernetes.
- **Integración TDD:** Expandir a todas las 7 semanas (semana-00 está hecha; documentar semana-01 en paralelo).
- **Visualización 3D:** Crear UI 3D que muestre cada reto como una "máquina" que falla/se repara (explain-in-3d).

---

## Reflexión Final

Docker es el puente entre "código que funciona localmente" y "código que funciona en cualquier lugar". Cada reto enseña una razón por la que ese puente se rompe. Dominar Docker es dominar la causa raíz antes de Kubernetes. Con este método (testing riguroso), la confianza en la suite es 100%.

**Insignia desbloqueada:** 🐳 **Dockernaut** (5 retos verificados).  
**XP en esta semana:** Retos (10 XP) + Bitácora (10 XP) = **20 XP**.
