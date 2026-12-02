# Auditoría de seguridad de la automatización del curso

Vuelve a [[Home]]. Lineamiento aplicado: [[LINEAMIENTOS]] (punto 7 — reporte privado y responsable, no publicar la receta).

## Qué se revisó

Además del robot que califica los retos ([[validador-26-bugs]]), el curso tiene otras partes automáticas que corren solas (GitHub Actions / workflows del repo del curso, por ejemplo los que dan la bienvenida a cada entrega nueva). Se revisó con cuidado qué tan seguras eran esas partes automáticas.

## Qué se encontró y qué se hizo

Se encontraron **11 hallazgos** de seguridad en esos workflows. Siguiendo el mismo principio de responsabilidad que con el validador —no quedarse callado, pero tampoco exponer la vulnerabilidad en abierto antes de que el mantenedor pueda reaccionar— el reporte **no se publicó en este repositorio ni en ningún canal público**.

Se envió **en privado, directamente al mantenedor del curso**, con el reporte completo de los 11 hallazgos y una oferta de PR/parche para corregirlos. El reporte se mandó el 2 de diciembre de 2026 , porque el repositorio del curso no tiene habilitado el reporte privado de vulnerabilidades de GitHub. A la fecha de esta nota, el reporte fue enviado y queda pendiente la respuesta del mantenedor sobre si prefiere abrir el PR directamente o recibir el parche.

## Dónde vive el detalle (fuera del repo público)

El informe completo —con los 11 hallazgos, el análisis y el parche propuesto— **vive fuera de este repositorio**, en `~/Documents/kubecafe-seguridad/`, precisamente para no exponer en un repo público (ni en este vault) ninguna información que pudiera usarse para explotar los workflows antes de que estén corregidos.

No se incluyen aquí payloads, nombres de workflows afectados, ni ningún detalle técnico de los hallazgos: esta nota documenta que la auditoría se hizo y que se siguió el canal responsable, nada más.

## Relación con el resto del proyecto

Esta auditoría es el mismo método de QA del proyecto ([[pruebas-negativa-positiva-mutante]], [[oraculo-funcional]]) aplicado a un activo distinto: no un reto del curso ni el validador de retos, sino la automatización de CI/CD que corre sobre cada PR. El criterio de qué reportar y cómo —en privado, con responsabilidad, sin publicar la receta de explotación— es uno de los [[LINEAMIENTOS]] de este proyecto para reusar en el siguiente.
