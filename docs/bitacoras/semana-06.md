# Borrador de bitácora - Semana 06 (Helm)

Borrador para revisar y enviar por el formulario del curso. Primera persona, sin emojis.

**Aprendizaje (1-2 frases):** Helm es el empaquetador de Kubernetes: toma todos los manifiestos y los convierte en un "kit" (un chart) con perillas (`values.yaml`) para personalizar cada despliegue. Separar la plantilla de los valores es lo que permite abrir muchas "sucursales" iguales sin reescribir nada.

**Lo más retador / qué error diagnostiqué:** el reto de la plantilla con `nindent`. El YAML se veía bien en el archivo, pero al renderizar con `helm template` la indentación del bloque de recursos quedaba corrida y el manifiesto se rompía. Entender que `toYaml ... | nindent N` controla la sangría de un bloque incrustado fue la clave. También me gustó el reto del flujo CLI: desplegar una versión mala a propósito, verla en `helm history` y volver a la buena con `helm rollback`.

**Comandos que practiqué:** `helm lint`, `helm template` (para ver el YAML final sin desplegar), `helm install`, `helm upgrade`, `helm history`, `helm rollback` y `helm test`.

**Cómo lo aplicaría en mi trabajo de QA:** el flujo de `upgrade`/`rollback` es justo lo que hay que probar: no basta con que la versión buena instale; hay que forzar una mala, confirmar que se puede diagnosticar con `helm history` y revertir. Y `helm test` es un control de calidad que vive dentro del propio chart.

**Dudas o temas para revisar en clase:** ninguna pendiente.
