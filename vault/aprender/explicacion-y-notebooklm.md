# Explicación sin tecnicismos y NotebookLM

Vuelve a [[Home]]. Relacionado: [[figuras-3d]], [[presentacion]].

Dos documentos del repo cuentan todo el curso y el trabajo de calidad hecho encima, en español de Colombia y sin tecnicismos sin explicar, con la analogía de una cafetería (KubeCafé) de principio a fin.

## Los dos documentos fuente

- **`docs/aprende/kubernetes-para-jovenes.md`** — artículo narrativo completo, pensado para leer de un tirón o por partes. Recorre Docker (semana 00), Pods (01), Deployments (02), Services y Gateway (03), ConfigMaps/Secrets/almacenamiento (04), probes/recursos/RBAC (05) y Helm (06), explica el método de las tres pruebas (negativa/positiva/mutante, ver [[pruebas-negativa-positiva-mutante]]) con la metáfora de la alarma contra incendios, y cuenta qué más se hizo: los 26 defectos del validador ([[validador-26-bugs]]), la auditoría de seguridad ([[auditoria-seguridad]]), las dos figuras 3D ([[figuras-3d]]) y los dos laboratorios en paralelo.
- **`docs/aprende/guion-video.md`** — la misma historia en forma de conversación entre dos voces, **Profe** y **Aprendiz**, dividida en 15 bloques cortos (30 a 60 segundos hablados cada uno). Pensado para convertirse en audio o video, no para leer como artículo.

Ninguno de los dos documentos toca ningún clúster ni ninguna máquina: son solo texto, escrito a partir de lo que ya está documentado en el repositorio (guías, hallazgos, informe del validador y plan de estudio) — ver `docs/aprende/README.md`.

## Cómo se usan en NotebookLM

1. Crear un cuaderno en [notebooklm.google.com](https://notebooklm.google.com).
2. Para un **video o pódcast conversado** (dos voces): subir `guion-video.md` — ya viene dividido en turnos cortos de pregunta y respuesta, ideal para la generación de audio/video de NotebookLM.
3. Para un **resumen más completo o preguntas de repaso**: subir también `kubernetes-para-jovenes.md`, con todo el detalle de cada semana y cada misterio.
4. Los dos archivos se pueden subir al mismo cuaderno; NotebookLM los combina como fuentes de un mismo tema.
5. Generar el **Audio Overview** (o video, si está disponible) pidiendo un enfoque "ameno, para explicarle esto a un estudiante nuevo, con dos voces que preguntan y responden".

## Estado del video/pódcast

Pendiente de generar en NotebookLM — el enlace, cuando exista, se agrega en `docs/aprende/README.md` y se reflejará en esta nota.
