# Defectos — Semana 04 (ConfigMaps, Secrets, Volumes y PV/PVC) — criguex

Formato basado en el estilo de `restful-booker-quality-suite` (severidad/prioridad, esperado,
obtenido, impacto, reproducción). Solo se listan aquí defectos reales del curso o del
validador automático; los fallos sembrados a propósito dentro de `2.reto-roto/` NO cuentan
como defecto.

Sin defectos nuevos detectados en el contenido de la semana-04 (README de la semana, YAML de
`1.ejemplos/` y `2.reto-roto/`, `.yamllint.yml`) ni en `verificar-reto.sh` / los validadores de
`CHALLENGE_VALIDATORS['semana-04']` de `scripts/generar-asistentes.js`: los 5 retos se
comportan en el clúster exactamente como describen sus comentarios y el README de
`2.reto-roto/`, y el smoke test oficial (`node scripts/test-validadores.js`) confirma que los
5 archivos ORIGINALES rotos no pasan sus propios validadores. Los 5 validadores de contenido
(`CHALLENGE_VALIDATORS['semana-04']`) se revisaron línea por línea contra las soluciones reales
de criguex: ninguno aprueba una variante "casi igual pero rota" del fallo real (a diferencia
del defecto KCQA-001 encontrado en la semana-03 con el `parentRef` del Gateway, que usaba una
regex de subcadena sin anclar). En particular:
- Reto 01: exige ausencia literal de `PRECIO_ESPRESSO` y presencia de `key:
  (PRECIO_TINTO|MONEDA)` — exacto, sin ambigüedad.
- Reto 02: exige ausencia de `secreto-inexistente` y `TOKEN_SECRETO`, y presencia de
  `name: credenciales-kubecafe` y `key: API_TOKEN` — exacto.
- Reto 03: exige ausencia de `ssd-ultra-inexistente` y `50Gi`, y presencia de
  `storageClassName: manual` — exacto (y como `manual` es también el nombre de la
  StorageClass real del PV, no hay forma de "ganar" el validador sin que el PVC efectivamente
  pueda enlazar).
- Reto 04: compara los nombres de `volumeMounts` contra `volumes` con una expresión regular
  que primero separa el bloque de `volumeMounts` del de `volumes` (usando el propio texto
  `volumes:` como separador) y luego exige una intersección de nombres — no se encontró una
  forma de pasar esta validación con un nombre que no coincida realmente.
- Reto 05: exige que la clave real del ConfigMap (`pagina.html` o `menu.html`, cualquiera que
  sea la que el estudiante use en `data`) coincida con la clave del `item` del volumen — no
  acepta una combinación cruzada.

**Nota QA (no es un defecto, es un hallazgo de entorno):** durante la primera corrida del
arnés (`20261202-144417`) se detectó que `kubectl` sin `--context` explícito es vulnerable a
que OTRO proceso del mismo host cambie el `current-context` compartido de `~/.kube/config`
(en este caso, `kind create cluster kubecafe2` ejecutado por un proceso ajeno mientras corría
este arnés). Esto no es un defecto del curso ni del validador — es una fragilidad del PROPIO
arnés de criguex, ya corregida (ver `docs/semana-04/hallazgos.md`, sección "Nota de entorno").
Se documenta aquí únicamente para que quede trazado por qué la primera corrida completa de
`run.sh` abortó a mitad de camino.
