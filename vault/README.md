# Vault de KubeCafé QA — Notas de trazabilidad

Este directorio contiene las notas de trazabilidad del proyecto en formato Obsidian. Está organizado por temas, no por herramientas.

## Estructura

- **Home.md** — Índice central, diagrama del proyecto y links a todas las notas.
- **semanas/** — Retos, causa raíz y verificación de cada una de las 7 semanas.
- **metodo/** — Documentación de las tres técnicas QA usadas: pruebas negativa/positiva/mutante, oráculo funcional, trazabilidad.
- **reportes/** — Auditorías: validador del bot (26 defectos encontrados), seguridad de CI.
- **aprender/** — Guías sin jargón técnico, figuras 3D, presentación, NotebookLM.

## Cómo usar

### En Obsidian (recomendado)

1. Abre Obsidian
2. Ve a "Open vault" → selecciona este directorio
3. Abre `Home.md` — es el índice central

Los enlaces internos (double brackets) te permiten navegar entre notas de forma interconectada.

### En el navegador o editor

Cada nota está en Markdown puro. Los links internos de Obsidian (ej: `[[semana-00]]`) aparecen como referencias, pero puedes abrirlas directamente desde el archivo.

## Notas importantes

- **Notas prototipo:** Algunas notas documentan borradores o trabajo en progreso (ej: "Estado: borrador"). Revisar el texto para confirmar si está completo.
- **Referencias cruzadas:** Las notas enlazan a archivos del repo (ej: `docs/semana-00/hallazgos.md`) y a PRs en GitHub. La fuente real siempre es el archivo o PR, nunca esta nota.
- **Sin ejecución:** Este vault es solo documentación. No corre comandos ni toca ningún clúster.

## Para contribuir

Si añades una semana nueva, mantén esta estructura:

1. Crear `semanas/semana-NN.md` con trazabilidad del reto
2. Crear `bitacoras/bitacora-semana-NN.md` si es necesario (aunque no se envíen al curso)
3. Actualizar `Home.md` con link a la nueva semana
4. Mantener: nombres claros, referencias a fuentes reales, sin herramientas personales

## Autoría

Cristian Guerra ([@criguex](https://github.com/criguex)), 2024.

Workshop KubeCafé, Cloud Native Medellín (CNCF).
