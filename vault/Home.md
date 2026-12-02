# KubeCafé QA — Centro de conocimiento

Vault de Obsidian del proyecto de calidad sobre el workshop [De Cero a Capitán en Kubernetes](https://github.com/edwinbermudez91/Fundamentos-Kubernetes) (Cloud Native Medellín), hecho por Cristian Guerra ([@criguex](https://github.com/criguex)) en el repo [`kubecafe-qa`](https://github.com/criguex/kubecafe-qa).

Este vault es solo documentación: no corre comandos, no toca ningún clúster ni la máquina `war`. Cada nota enlaza a la fuente real (archivo del repo, evidencia, PR) para que nada quede sin respaldo.

## Qué es esto

El curso entrega, semana a semana, retos rotos de Docker y Kubernetes con la analogía **KubeCafé** (una cafetería que crece hasta ser una cadena). Este proyecto no se quedó en "resolver el reto": a cada arreglo se le aplicó mirada de QA — reproducir el fallo, encontrar la causa raíz con evidencia real, corregir, y probar de tres maneras (negativa, positiva, mutante) — y además se auditó el propio robot calificador del curso y la seguridad de su automatización.

```mermaid
flowchart LR
    S00["Semana 00\nDocker"] --> S01["Semana 01\nPods"] --> S02["Semana 02\nDeployments"] --> S03["Semana 03\nServices y Gateway"] --> S04["Semana 04\nConfig y almacenamiento"] --> S05["Semana 05\nSalud y seguridad"] --> S06["Semana 06\nHelm"]

    VAL["Validador del bot\n26 defectos, issue #181 / PR #182"]
    SEC["Auditoría de seguridad\n11 hallazgos, reporte privado"]
    D3D["2 figuras 3D navegables"]
    PRES["Presentación"]
    NLM["NotebookLM\nvideo / pódcast"]

    S00 -.reto 02 del bot.-> VAL
    S03 -.parentRef del bot.-> VAL
    S00 -.workflows de CI.-> SEC
    S00 -.de Docker a K8s.-> D3D
    S05 -.diagnóstico 00-05.-> D3D
    S06 -.cierre del curso.-> PRES
    S06 -.guion de audio.-> NLM
```

Mapa de este vault:

- **[[semana-00]] → [[semana-06]]** — las 7 semanas del curso.
- **[[pruebas-negativa-positiva-mutante]], [[trazabilidad-y-evidencia]], [[oraculo-funcional]]** — el método QA.
- **[[validador-26-bugs]], [[auditoria-seguridad]]** — lo que se reportó hacia afuera.
- **[[explicacion-y-notebooklm]], [[figuras-3d]], [[presentacion]]** — material para aprender esto sin tecnicismos.
- **[[bitacora-semana-00]] → [[bitacora-semana-06]]** — bitácoras semanales (borradores, documentadas aquí, no enviadas).
- **[[LINEAMIENTOS]]** — cómo trabajamos, para reusar en el próximo proyecto.

## Las 7 semanas

| Semana | Tema | Retos | Estado | PR |
|---|---|---|---|---|
| [[semana-00]] | Docker | 5/5 | resuelto, 16 PASA / 0 FALLA | [PR #178](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/178) |
| [[semana-01]] | Arquitectura y Pods | 4/4 | resuelto, 18 PASA / 0 FALLA | [PR #179](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/179) |
| [[semana-02]] | Deployments | 4/4 | resuelto, verificado en vivo (incidente de clúster documentado) | [PR #180](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/180) |
| [[semana-03]] | Services y Gateway API | 4/4 | resuelto, 14 PASA / 0 FALLA | [PR #183](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/183) |
| [[semana-04]] | Configuración y almacenamiento | 5/5 | resuelto, 17 PASA / 0 FALLA | [PR #184](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/184) |
| [[semana-05]] | Salud, recursos y RBAC | 4/4 | resuelto, 19 PASA / 0 FALLA | [PR #185](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/185) |
| [[semana-06]] | Helm | 6/6 según el README; evidencia completa solo para 2 de los 6 retos (ver la nota) | [PR #186](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/pull/186) |

## Cómo probamos (método QA)

Cada reto se midió con comportamiento real (contenedor corriendo, `id -u`, `curl`, `kubectl describe/get`, Endpoints, RBAC efectivo), nunca con "el texto se ve bien". El método completo:

- [[pruebas-negativa-positiva-mutante]] — negativa, positiva y mutante: probar al que prueba.
- [[oraculo-funcional]] — por qué el veredicto del bot o del regex no basta; hace falta el oráculo real (Docker, el clúster, `kubectl`).
- [[trazabilidad-y-evidencia]] — logs con fecha y comando exacto, matriz REQ → caso → evidencia.

## Lo que reportamos

- [[validador-26-bugs]] — 26 defectos del robot calificador del curso, confirmados con 37 mutantes contra un clúster real.
- [[auditoria-seguridad]] — revisión de la automatización (GitHub Actions) del curso, reportada en privado.

## Material para aprender

- [[explicacion-y-notebooklm]] — la misma historia sin tecnicismos (para 12 años) y el guion de dos voces para NotebookLM.
- [[figuras-3d]] — las dos figuras 3D navegables (de Docker a Kubernetes, y diagnóstico de fallos).
- [[presentacion]] — estado de la presentación del proyecto.

## Lineamientos

- [[LINEAMIENTOS]] — las 10 reglas de cómo trabajamos en este proyecto, para reusar en el siguiente.
