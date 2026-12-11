# Aprende: Kubernetes en lenguaje sencillo

Dos documentos que cuentan, en español de Colombia y sin tecnicismos sin explicar, todo el curso **"De Cero a Capitán en Kubernetes"** (Cloud Native Medellín) y el trabajo de calidad que se le hizo encima en este repositorio: los misterios resueltos semana por semana, cómo se probó cada cosa como un detective de calidad, y qué más se hizo (el robot calificador corregido, la revisión de seguridad, las figuras 3D y los dos laboratorios).

## Los documentos

- **[guion-pruebas-kubecafe-qa.md](guion-pruebas-kubecafe-qa.md)**: el guion del trabajo de QA de punta a punta. Cuenta el método de las tres pruebas con su oráculo, la evidencia y el reporte que verifica el CI, el arnés y pytest-bdd, la mutación, el robot del curso, el Proyecto Final con su suite y sus mutantes, el validador del Proyecto Final (issue #223 y PR #224) y nuestros propios errores. Es la conversación Profe y Aprendiz para el video de **cómo lo probamos y qué validamos**. Cada bloque dice qué mostrar en pantalla.
- **[kubernetes-para-jovenes.md](kubernetes-para-jovenes.md)** — el documento principal. Es un artículo narrativo completo, pensado para leer de un tirón o por partes, con la analogía de una cafetería (KubeCafé) de principio a fin. Sirve como material de referencia del repo: para repasar, para explicarle esto a alguien más, o para releer antes de seguir con la semana 06.
- **[guion-video.md](guion-video.md)** — la misma historia, pero en forma de conversación entre dos voces, **Profe** y **Aprendiz**, dividida en bloques cortos (30 a 60 segundos hablados cada uno). Está pensado para convertirse en audio o video, no para leer como artículo.

## Cómo usarlos en NotebookLM

1. Entra a [notebooklm.google.com](https://notebooklm.google.com) y crea un cuaderno nuevo (o usa uno que ya tengas de este proyecto).
2. Para un **video o pódcast conversado** (dos voces, tipo entrevista): sube `guion-video.md` como fuente. Para el video del trabajo de QA, sube `guion-pruebas-kubecafe-qa.md`. Es el que mejor le va a la generación de audio/video de NotebookLM, porque ya viene dividido en turnos cortos de pregunta y respuesta.
3. Para un **resumen más completo, un informe, o preguntas de repaso**: sube también `kubernetes-para-jovenes.md`. Le da a NotebookLM todo el detalle de cada semana y cada misterio, por si la conversación necesita apoyarse en algo más completo.
4. Puedes subir los dos archivos al mismo cuaderno sin problema: NotebookLM los combina como fuentes de un mismo tema.
5. Dentro del cuaderno, usa la opción de generar **Audio Overview** (o la opción de video, si está disponible) y, si te pide elegir un enfoque, pide algo "ameno, para explicarle esto a un estudiante nuevo, con dos voces que preguntan y responden".

Ninguno de los dos documentos toca ningún clúster ni ninguna máquina: son solo texto, escrito a partir de lo que ya está documentado en este repositorio (guías, hallazgos, informe del validador y plan de estudio).

## Figuras 3D para ver

Tres mundos navegables (un solo archivo HTML cada uno, abren sin internet) que explican lo mismo de forma visual, entrando a cada paso:

- **KubeCafé por dentro**: el Proyecto Final estación por estación (Harbor, un pedido, hora pico, caos en la bodega, Zero Trust, GitOps y Grafana): [HTML](../3d/proyecto-final/kubecafe-por-dentro.html).

- **De Docker a Kubernetes** — el recorrido completo, estación por estación: [HTML](../3d/de-docker-a-kubernetes/de-docker-a-kubernetes.html). Vista previa: ![recorrido](../gifs/recorrido-general.gif)
- **Diagnóstico de fallos** — una sala por cada error típico (ImagePullBackOff, CrashLoopBackOff, OOMKilled...) y cómo se diagnostica: [HTML](../3d/diagnostico-kubernetes/diagnostico-kubernetes.html). Vista previa: ![diagnóstico](../gifs/diagnostico-recorrido.gif)

## Aprende en video (NotebookLM)

Cuando se genere el video/pódcast en NotebookLM a partir de estos documentos, el enlace para verlo irá aquí:

- **[Aprende en video / pódcast (NotebookLM)](https://notebook.google.com/notebook/aa4a313a-609a-4a91-899b-e6901d89a33a)** — cuaderno con las dos fuentes y un video explicativo generado a partir de ellas (puede tardar unos minutos en aparecer la primera vez). Acceso: cualquiera con el enlace.
