# Lineamientos de trabajo — para reusar en el próximo proyecto

Vuelve a [[Home]]. Estas 10 reglas no son teoría: son exactamente cómo se trabajó en KubeCafé QA, con el ejemplo real de dónde se aplicaron.

## 1. QA = probar al que prueba

Por cada arreglo: prueba **negativa** (el original roto debe fallar la aserción), prueba **positiva** (el arreglo debe pasarla) y prueba **mutante** (reintroducir el defecto en el arreglo y exigir que vuelva a fallar). Si el mutante sigue pasando, la prueba estaba ciega. Se aplicó a los 29 retos de las 7 semanas y, un nivel más arriba, a los 37 mutantes contra el propio validador del curso.

Detalle y ejemplos: [[pruebas-negativa-positiva-mutante]].

## 2. Validar siempre contra la fuente real, no contra el regex

Un bot, un regex o un texto que "se ve bien" no es el oráculo. El oráculo es el comportamiento real: el contenedor corriendo, `id -u`, `curl`, `kubectl describe/get`, `status.parents` de la API, `kubectl auth can-i`. El validador del curso aprobaba 22 de 37 casos rotos porque confiaba en coincidencia de texto — por eso se auditó con el oráculo real antes de reportar nada.

Detalle: [[oraculo-funcional]].

## 3. Valores límite e inyección de defectos como técnicas de prueba, no como ocurrencia

Probar el borde exacto de cada regla (`nodePort` en 29999/30000/32767/32768, memoria en el punto justo de OOMKilled) y diseñar a propósito archivos que sigan rotos pero contengan las palabras que un validador anda buscando. Esa combinación fue la que encontró 26 de los 37 casos mal calificados del bot del curso.

Ejemplos: [[validador-26-bugs]].

## 4. Trazabilidad: todo deja rastro con fecha, comando exacto y matriz REQ → caso → evidencia

Cada corrida guarda `entorno.txt`, un log por caso y un `_resultados.ndjson`; de ahí se genera una matriz legible en Markdown. Ninguna afirmación de "pasa" o "falla" queda sin el comando que la produjo y la ruta exacta del log.

Detalle: [[trazabilidad-y-evidencia]].

## 5. Nada inventado; si no hay dato, se dice

Cuando algo no estaba verificado o no existía, se dejó constancia en vez de rellenar el hueco. Ejemplos reales de este mismo proyecto: la nota de que la corrida de la semana 02 coincidió con un incidente de infraestructura y no se publicó como veredicto ([[semana-02]]); la nota de que la evidencia de la semana 06 solo cubre 2 de los 6 retos aunque el README diga "6/6" ([[semana-06]]); la nota de que la bitácora de la semana 06 no existe todavía ([[bitacora-semana-06]]); la nota de que no hay un archivo de presentación en el repo ([[presentacion]]).

## 6. Entregables limpios: sin emojis, sin firmas

Las bitácoras, los informes y este mismo vault se escriben sin emojis y sin firmas de herramienta. Los commits del proyecto van a nombre de Cristian, no de un asistente.

## 7. Seguridad: reporte privado y responsable, nunca publicar la receta

Cuando se encuentra una vulnerabilidad real (como en la auditoría de los workflows del curso), se reporta en privado al mantenedor, con el detalle completo y una oferta de parche — y el informe completo se guarda fuera del repositorio público, nunca en un vault o repo que cualquiera pueda leer antes de que esté corregido.

Detalle (sin los hallazgos): [[auditoria-seguridad]].

## 8. Commits a nombre de criguex

Todo el trabajo de este proyecto se entrega como PRs y commits de Cristian Guerra (`@criguex`) al repo del curso — nunca a nombre de un agente ni de una herramienta.

## 9. Correos salientes en borrador para que Cristian revise

Lo único que sale "directo" sin pasar por un borrador revisado es lo que el propio lineamiento 7 exige con urgencia (el reporte de seguridad, enviado desde el correo personal correcto). Para todo lo demás, un correo saliente se deja como borrador para que Cristian lo revise antes de enviarlo — igual que se aplica en el resto de sus proyectos (ver reglas globales de correo en `~/.claude/CLAUDE.md`).

## 10. Uso cuidadoso de recursos: un clúster/host a la vez, secuencial

Las corridas contra un Kind compartido deben ser secuenciales, no paralelas: la carga concurrente de varias pruebas a la vez degradó Cilium y dejó namespaces en `Terminating` durante la semana 02. Cuando un proceso ajeno cambió el `current-context` compartido durante la semana 04, se esperó a que el host se desocupara en vez de forzar una corrida contra un entorno inestable, y se corrigió el arnés para no volver a depender de un estado compartido. Ningún arnés de este proyecto toca el clúster real del curso ni recursos de otro proyecto en la misma máquina (prefijos `kcqa-` aislados, limpieza al inicio y al final).

Ejemplos: [[semana-02]], [[semana-04]].
