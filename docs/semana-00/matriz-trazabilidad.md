# Matriz de trazabilidad - Semana 00 (Docker) - criguex

Generado automaticamente por `qa/semana-00/run.sh` en la corrida `20261202-105738`.
Evidencia completa de esta corrida: `evidencias/semana-00/20261202-105738/`

| REQ-ID | Reto | Caso | Tipo | Comando | Esperado | Obtenido | Evidencia | Estado |
|---|---|---|---|---|---|---|---|---|
| Validador del bot (generar-asistentes.js) debe reportar 5/5 en semana-00 | validador-oficial | oficial | validador oficial | `bash scripts/verificar-reto.sh criguex semana-00 && node evaluateUserProgress + test-validadores.js` | exit 0 en los 3 (5/5) | verif=0 eval=0 smoke=0 | `evidencias/semana-00/20261202-105738/{validador-oficial.log,evaluateUserProgress.log,test-validadores.log}` | PASA |
| REQ-01 | 01-dockerfile-roto | negativa | negativa | `docker run -d -p 18001:80 kcqa-01-orig; sleep 3; docker inspect -f {{.State.Running}}` | NO CUMPLE (se espera que el original se apague solo) | NO CUMPLE | `evidencias/semana-00/20261202-105738/01-dockerfile-roto/run-original.log` | PASA |
| REQ-01 | 01-dockerfile-roto | positiva | positiva | `docker run -d -p 18001:80 kcqa-01-fix; sleep 3; docker inspect -f {{.State.Running}}` | CUMPLE | CUMPLE | `evidencias/semana-00/20261202-105738/01-dockerfile-roto/run-corregido.log` | PASA |
| REQ-01 | 01-dockerfile-roto | mutante | mutante | `revertir CMD a ["nginx"] en copia temporal; docker build+run -d -p 18001:80; sleep 3; docker inspect -f {{.State.Running}}` | NO CUMPLE (mutante debe quedar MUERTO/detectado) | NO CUMPLE | `evidencias/semana-00/20261202-105738/01-dockerfile-roto/mutante.log` | PASA |
| REQ-02 | 02-variable-entorno-faltante | negativa | negativa | `docker run -d -p 18002:8080 kcqa-02-orig (sin -e); sleep 2; curl -w %{http_code} http://localhost:18002` | NO CUMPLE (debe fallar por falta de APP_SECRET_TOKEN) | NO CUMPLE (http=000000) | `evidencias/semana-00/20261202-105738/02-variable-entorno-faltante/run-original.log` | PASA |
| REQ-02 | 02-variable-entorno-faltante | positiva | positiva | `docker run -d -p 18002:8080 kcqa-02-fix (sin -e); sleep 2; curl -w %{http_code} http://localhost:18002` | CUMPLE | CUMPLE (http=200) | `evidencias/semana-00/20261202-105738/02-variable-entorno-faltante/run-corregido.log` | PASA |
| REQ-02 | 02-variable-entorno-faltante | mutante | mutante | `comentar ENV APP_SECRET_TOKEN en copia temporal; docker build+run -d -p 18002:8080; sleep 2; curl` | NO CUMPLE (mutante debe quedar MUERTO/detectado) | NO CUMPLE (http=000000) | `evidencias/semana-00/20261202-105738/02-variable-entorno-faltante/mutante.log` | PASA |
| N/A (hallazgo QA sobre el bot, no sobre la app) | 02-variable-entorno-faltante | hallazgo-validador-oficial | hallazgo QA | `copiar el Dockerfile ORIGINAL de 02 sobre una copia descartable de la solucion de criguex, conservando el README.md, y correr evaluateUserProgress` | se esperaria NO CUMPLE (Dockerfile roto) | CONFIRMADO: el validador oficial marca 02 como resuelto aun con el Dockerfile 100% roto, solo por el texto del README.md | `evidencias/semana-00/20261202-105738/02-variable-entorno-faltante/quirk-validador-oficial.log` | INFO |
| REQ-03 | 03-contenedor-como-root | negativa | negativa | `docker run --rm kcqa-03-orig id -u` | NO CUMPLE (se espera uid=0, root) | NO CUMPLE (uid=0) | `evidencias/semana-00/20261202-105738/03-contenedor-como-root/run-original.log` | PASA |
| REQ-03 | 03-contenedor-como-root | positiva | positiva | `docker run --rm kcqa-03-fix id -u` | CUMPLE (uid != 0, se espera 10001) | CUMPLE (uid=10001) | `evidencias/semana-00/20261202-105738/03-contenedor-como-root/run-corregido.log` | PASA |
| REQ-03 | 03-contenedor-como-root | mutante | mutante | `quitar 'USER appuser' en copia temporal; docker build; docker run --rm <img> id -u` | NO CUMPLE (mutante debe quedar MUERTO/detectado, vuelve uid=0) | NO CUMPLE (uid=0) | `evidencias/semana-00/20261202-105738/03-contenedor-como-root/mutante.log` | PASA |
| REQ-04 | 04-dockerignore-y-archivos-secretos | negativa | negativa | `docker run --rm kcqa-04-orig cat .env` | NO CUMPLE (.env debe estar presente/filtrado en el original) | NO CUMPLE (exit=0) | `evidencias/semana-00/20261202-105738/04-dockerignore-y-archivos-secretos/run-original.log` | PASA |
| REQ-04 | 04-dockerignore-y-archivos-secretos | positiva | positiva | `docker run --rm kcqa-04-fix cat .env` | CUMPLE (.env ausente) | CUMPLE (exit=1) | `evidencias/semana-00/20261202-105738/04-dockerignore-y-archivos-secretos/run-corregido.log` | PASA |
| REQ-04 | 04-dockerignore-y-archivos-secretos | mutante | mutante | `quitar .dockerignore + revertir COPY a '. .' en copia temporal; docker build; docker run --rm <img> cat .env` | NO CUMPLE (mutante debe quedar MUERTO/detectado, .env vuelve a filtrarse) | NO CUMPLE (exit=0) | `evidencias/semana-00/20261202-105738/04-dockerignore-y-archivos-secretos/mutante.log` | PASA |
| REQ-05 | 05-puerto-y-host-desalineado | negativa | negativa | `docker run -d -p 18005:8080 kcqa-05-orig; sleep 2; curl -w %{http_code} http://localhost:18005` | NO CUMPLE (127.0.0.1 + puerto 5000 rechazan el trafico externo) | NO CUMPLE (http=000000) | `evidencias/semana-00/20261202-105738/05-puerto-y-host-desalineado/run-original.log` | PASA |
| REQ-05 | 05-puerto-y-host-desalineado | positiva | positiva | `docker run -d -p 18005:8080 kcqa-05-fix; sleep 2; curl -w %{http_code} http://localhost:18005` | CUMPLE | CUMPLE (http=200) | `evidencias/semana-00/20261202-105738/05-puerto-y-host-desalineado/run-corregido.log` | PASA |
| REQ-05 | 05-puerto-y-host-desalineado | mutante | mutante | `revertir HOST a 127.0.0.1 en copia temporal; docker build+run -d -p 18005:8080; sleep 2; curl` | NO CUMPLE (mutante debe quedar MUERTO/detectado) | NO CUMPLE (http=000000) | `evidencias/semana-00/20261202-105738/05-puerto-y-host-desalineado/mutante.log` | PASA |

## Resumen

- Pasadas: **16**
- Falladas: **0**
- Informativas (hallazgos QA, no cuentan como pasa/falla): **1**
- Total de casos: 17

Una fila `negativa` en PASA significa que la prueba detecto correctamente el bug del 
reto original (el original NO cumple el requisito, como se esperaba). Una fila `mutante` 
en PASA significa que el mutante quedo MUERTO (la prueba detecto la regresion reintroducida). 
Una fila en FALLA es una alarma real: o el original no estaba realmente roto, o el fix no 
corrige el problema, o un mutante SOBREVIVIO (la prueba no habria detectado esa regresion).

