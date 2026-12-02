**Estado: borrador, documentada aquí, NO enviada** al formulario del curso.

# Bitácora — Semana 00 (Fundamentos de Docker)

Vuelve a [[Home]]. Reto de la semana: [[semana-00]]. Fuente completa: `docs/bitacoras/semana-00.md`.

**Aprendizaje:** una imagen solo es tan buena como lo que corre adentro. Varios retos no se veían en el build, sino en tiempo de ejecución: el proceso principal (PID 1) no puede irse a segundo plano o el contenedor muere, y escuchar en `127.0.0.1` deja fuera todo el tráfico que Docker reenvía por el mapeo de puertos.

**Lo más retador:** el reto 5 (puerto y host desalineado) — causa doble: la app escuchaba en `127.0.0.1:5000` mientras Docker mapeaba `8080:8080`.

**Cómo lo aplicaría en QA:** arnés con tres pruebas por reto — negativa, positiva y mutante (ver [[pruebas-negativa-positiva-mutante]]).

Texto completo (listo para revisar y enviar por el [formulario del curso](https://github.com/edwinbermudez91/Fundamentos-Kubernetes/issues/new?template=bitacora-semanal.yml)) en `docs/bitacoras/semana-00.md`.
