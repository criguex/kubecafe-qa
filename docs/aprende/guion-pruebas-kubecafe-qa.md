# Guion para video — Cómo probamos KubeCafé: el método, lo que validamos y lo que encontramos

Conversación entre un **Profe** y un **Aprendiz**, pensada para NotebookLM (video o pódcast) o para grabarla con voz propia. Cuenta el repositorio de QA `kubecafe-qa` de principio a fin: cómo se probaron los 32 retos del curso y el Proyecto Final, qué se validó, qué fallos se encontraron en el propio curso y en qué nos equivocamos nosotros.

Cada cifra sale del repositorio y se puede comprobar: la tabla de avance y el reporte los genera `scripts/reporte.py` desde `evidencias/`, y el CI falla si dejan de coincidir. Debajo de cada bloque va, en cursiva, qué mostrar en pantalla si se graba el video.

---

## Bloque 1 — Para abrir: resolver no es lo mismo que probar

**Aprendiz:** El curso de Kubernetes entregaba cada semana retos rotos para arreglar, y un robot revisaba las tareas y daba puntos. Si el robot te aprobaba, ¿no era suficiente?

**Profe:** Esa fue justo la pregunta que no nos dejó tranquilos. El robot leía los archivos buscando palabras. Un archivo puede tener la palabra correcta y seguir roto. Así que este proyecto hizo dos cosas a la vez: resolver los retos y probar todo como lo haría un equipo de calidad. Probar las soluciones, probar el robot que califica y, al final, probarnos a nosotros mismos.

**Aprendiz:** ¿Y de qué tamaño quedó eso?

**Profe:** 32 retos en siete semanas, más el Proyecto Final. En la última corrida de cada semana, 134 casos pasan y ninguno falla. Y 133 escenarios escritos como especificación ejecutable.

*En pantalla: el banner y la tabla «Medido en este repo» del README.*

---

## Bloque 2 — El método: tres pruebas por reto y un oráculo que mide

**Aprendiz:** ¿Cómo se prueba un reto?

**Profe:** Con tres casos, nunca con uno solo. El **negativo** corre el archivo original del curso, el que viene roto: la prueba tiene que fallar. Si no falla, la prueba no está viendo el problema. El **positivo** corre mi arreglo: tiene que pasar. Y el **mutante** toma mi arreglo y le vuelve a meter el defecto a propósito: la prueba tiene que notarlo otra vez.

**Aprendiz:** ¿Para qué el tercero, si el arreglo ya pasó?

**Profe:** Porque una prueba que solo pasa no demuestra nada. El mutante demuestra que la prueba sigue despierta. Si el mutante pasa, la prueba está ciega y no se publica.

**Aprendiz:** ¿Y quién decide si algo pasó o falló?

**Profe:** El oráculo, que mide en vez de leer. En el reto del contenedor que corría como administrador, el oráculo pregunta con qué usuario corre: el original responde 0, que es root; mi arreglo responde 10001; y el mutante, otra vez 0. En el reto del puerto mal configurado, el oráculo le pide la página con `curl`: el original no contesta nada, mi arreglo contesta 200 y el mutante vuelve a no contestar.

*En pantalla: la tabla de los retos 03 y 05 del README y la animación «Cómo funciona».*

---

## Bloque 3 — Si no hay evidencia, no pasó

**Aprendiz:** ¿Dónde queda todo eso?

**Profe:** Cada corrida deja su carpeta en `evidencias/`, con fecha. Ahí está el comando exacto, lo que se esperaba, lo que salió y el log. "Pasa" sin comando ni log es una opinión.

**Aprendiz:** ¿Y los números del README los escribiste tú?

**Profe:** Ya no, y eso tiene historia. Una primera versión del README, del 2 de diciembre, tenía cifras escritas a mano que no coincidían con la evidencia. Las retiramos. Desde entonces un script, `reporte.py`, lee las evidencias y genera la tabla, el banner y el reporte web, y el CI corre ese script en modo verificación: si alguien cambia un número a mano, el CI se pone en rojo.

*En pantalla: una carpeta de `evidencias/` con `asserts.txt` y el reporte publicado en GitHub Pages.*

---

## Bloque 4 — Dos maneras de correr las pruebas

**Aprendiz:** ¿Las pruebas corren en tu computador?

**Profe:** Hay dos versiones de lo mismo. La primera es un arnés en bash, una por semana. Corre en war, una máquina Windows con WSL, porque ahí vive el clúster Kind. Y una semana a la vez: si corres varias en paralelo, el clúster de un solo host se cae.

**Aprendiz:** ¿Y la segunda?

**Profe:** La segunda es pytest-bdd con el patrón Screenplay. Los escenarios están en Gherkin, en español: «Dado el reto 03 con mi solución, cuando le reintroduzco el defecto, entonces el usuario es root». Por debajo, un actor con habilidades (usar Docker, usar kubectl, usar Helm) ejecuta tareas y hace preguntas que miden. Esa versión corre en GitHub Actions en cada push y cada lunes, con un Kind propio por semana. Y los escenarios de Gateway API levantan el clúster con el mismo script del curso, `setup-lab.sh`, para probar sobre el mismo laboratorio que usa todo el mundo.

**Aprendiz:** ¿Dieron lo mismo las dos?

**Profe:** Sí, y al migrar aparecieron dos errores, pero en las pruebas nuevas, no en las soluciones: un `helm history` sin namespace que siempre leía cero revisiones, y un mutante de la semana 06 que solo se revisaba con yamllint y por eso parecía válido. Se agregó la validación contra el servidor, como ya hacía el arnés.

*En pantalla: un escenario `@mutante` en Gherkin y una corrida verde de BDD K8s en Actions.*

---

## Bloque 5 — Probar al que prueba: mutación automática

**Aprendiz:** Los mutantes que dijiste, ¿los escribiste a mano?

**Profe:** Hay 44 escenarios mutantes escritos a mano en Gherkin, repartidos entre los 32 retos y el Proyecto Final. Y además una capa automática para las semanas 00 y 01: un programa cambia una línea de mi solución (borra una instrucción, quita el usuario sin privilegios, cambia un puerto, multiplica un recurso por cien) y le pregunta al mismo oráculo si el requisito se sigue cumpliendo. Fueron 48 mutantes y murieron 27.

**Aprendiz:** ¿Y los que sobrevivieron?

**Profe:** Cada uno está clasificado a mano, con su motivo: equivalentes, que no cambian lo que el reto pide; fuera del alcance; o de entorno. Y aquí viene lo interesante: la primera corrida real, del 3 de diciembre, mató apenas 7 de 29 en la semana 00; su evidencia está en `evidencias/mutacion/00/20261203-150105/`. Los sobrevivientes mostraron que tres de mis pruebas positivas pedían menos que la misión del reto. Endurecimos esas pruebas, sin tocar los mutantes, y pasamos a 11 de 29.

*En pantalla: la tabla de mutación del README.*

---

## Bloque 6 — El robot que reparte los puntos

**Aprendiz:** Volvamos al robot. ¿Qué encontraron?

**Profe:** Le armamos 37 trampas: copias de retos rotos y de arreglos válidos. Se equivocó en 26. En 22 aprobaba algo que seguía roto y en 4 rechazaba un arreglo válido. Cada caso se confirmó corriéndolo de verdad en Docker o en Kind antes de reportarlo.

**Aprendiz:** ¿Y qué hicieron con eso?

**Profe:** Se reportó en el issue #181 y se mandó el arreglo en el PR #182, con 23 casos de regresión. El curso lo aceptó. Además dejamos un vigía: un workflow que cada lunes corre las 37 trampas contra el robot vigente. Ese vigía encontró solo otro problema: el bot dejó de procesar bitácoras porque exigía etiquetas que no existían en el repositorio. Se reportó en el issue #188 y el mantenedor lo corrigió.

**Aprendiz:** ¿Y siempre tuvieron razón?

**Profe:** No. De 16 hallazgos adicionales, uno resultó falso al probarlo en Kind. El análisis estático daba la versión `01.0.0` como inválida, así que creímos que el robot hacía mal en aprobarla; pero Helm sí la acepta, y ahí el robot tenía razón. Quedó como refutado, y lo dejamos escrito.

*En pantalla: el informe del validador y los PR #182 y #181.*

---

## Bloque 7 — El Proyecto Final: una cafetería completa

**Aprendiz:** ¿Y el Proyecto Final qué era?

**Profe:** Montar la sucursal KubeCafé Express completa. Tres aplicaciones (el Mostrador, la Caja y el Barista), una base de datos PostgreSQL en un StatefulSet con su volumen, las imágenes guardadas en Harbor, políticas de red Zero Trust, Pod Security en modo restringido y todo desplegado con GitOps desde mi fork con Argo CD. El PR #222 se fusionó y el bot lo calificó.

**Aprendiz:** ¿Cómo lo probaron?

**Profe:** Primero con las pruebas de fuego del propio curso, en vivo en war. En hora pico, el autoescalador llevó al barista de 1 a 4 réplicas con la CPU en 604 % frente a un objetivo de 50 %, sin repetir pedidos. Borramos el pod de la base a propósito y volvió en unos 8 segundos con los mismos 37 pedidos. Un pod intruso que intenta conectarse a la base se queda sin respuesta. La ruta interna responde 403 desde afuera. Un pod privilegiado se rechaza antes de crearse. Y si alguien borra a mano el Mostrador, Argo CD lo vuelve a crear solo.

**Aprendiz:** ¿Eso quedó solo en el video?

**Profe:** No, y esa es la diferencia. Lo convertimos en una suite automática que corre en GitHub Actions: 16 escenarios del Proyecto Final y 6 del bonus Producción, el autoescalador, Prometheus y el Gateway, todos en verde.

*En pantalla: el video demo v2 y la figura 3D «KubeCafé por dentro».*

---

## Bloque 8 — Mutantes del chart y un sobreviviente honesto

**Aprendiz:** ¿También le metieron mutantes al Proyecto Final?

**Profe:** Al chart. Le quitamos una política de red, la regla que niega todo por defecto, pusimos la Caja como administrador o cambiamos el volumen de la base por uno temporal. Los cuatro mueren. Y en el bonus, apagar el autoescalador, apagar el monitoreo o romper la ruta del Gateway: los tres mueren.

**Aprendiz:** ¿Ninguno sobrevivió?

**Profe:** Uno sobrevivió a una prueba, y eso enseña mucho. Al quitar la regla que niega todo, la prueba del intruso siguió pasando, porque la base seguía protegida por su propia política. Es defensa en profundidad. Otra prueba, la de entrar desde otro namespace, sí lo mata. Ese escenario quedó en la suite con su resultado real, sin esconderlo.

*En pantalla: `docs/proyecto-final/TRIAGE.md`.*

---

## Bloque 9 — El validador del Proyecto Final, y revisar al revisor

**Aprendiz:** ¿El Proyecto Final también tenía su robot?

**Profe:** Un script, `verificar-proyecto-final.sh`. Le corrimos mutantes y aprobaba entregas con la bitácora vacía, sin las capturas obligatorias, sin responder las preguntas de arquitectura, y con el repositorio de otra persona, porque comparaba por pedazos del nombre. Cuatro falsos positivos. Se reportó en el issue #223 y el arreglo entró en el PR #224.

**Aprendiz:** ¿Y el arreglo salió bien a la primera?

**Profe:** Aquí está la lección más fina. Antes de abrir el PR revisamos el propio arreglo y encontramos dos huecos: solo detectaba 6 de los 15 campos sin llenar de la plantilla de bitácora, y rechazaba una respuesta válida escrita en la línea siguiente. Se corrigieron antes de publicar. Hoy hay 12 casos y 8 mutantes para ese script, y todos dan lo esperado.

*En pantalla: el informe del validador del Proyecto Final y el PR #224 fusionado.*

---

## Bloque 10 — En qué nos equivocamos nosotros

**Aprendiz:** Hablas mucho de los errores del curso. ¿Y los tuyos?

**Profe:** Están en el README, en una sección que se llama «Límites honestos». Un mutante de la semana 02 tenía la lógica invertida en el arnés: el log mostraba que había muerto y la prueba decía que fallaba. Se corrigió y quedaron las dos corridas. Las pruebas positivas que pedían menos de lo que el reto exigía. Y el clúster de war se apaga cuando WSL no tiene sesiones, por eso el tablero de Grafana tiene un hueco de más de tres horas: era el clúster apagado, no la aplicación.

**Aprendiz:** ¿Por qué contar eso?

**Profe:** Porque si un repositorio de calidad solo muestra lo que salió bien, nadie le puede creer lo demás.

*En pantalla: la sección «Límites honestos» del README.*

---

## Bloque 11 — Para verlo sin leer código

**Aprendiz:** ¿Y si alguien no lee terminales?

**Profe:** Hay tres figuras en 3D que se recorren en el navegador: de Docker a Kubernetes, el diagnóstico de fallos, y KubeCafé por dentro, que cuenta el Proyecto Final estación por estación. Y un video demo con el navegador real y subtítulos.

*En pantalla: las tres figuras en GitHub Pages.*

---

## Bloque 12 — Cierre: medir, no leer

**Aprendiz:** Si tuvieras que dejar una sola idea de todo esto, ¿cuál sería?

**Profe:** Que un validador, sea un robot de un curso, un gate de un pipeline o una suite de pruebas, es tan bueno como sus pruebas negativas. Un chequeo de «existe el archivo» o «contiene esta palabra» da una falsa sensación de seguridad. Hay que correr las cosas, medirlas, romperlas a propósito y dejar la evidencia para que cualquiera la repita.

**Aprendiz:** ¿Y en puntos del curso?

**Profe:** Las siete semanas completas, el Proyecto Final y el bonus Producción, más dos arreglos que el curso aceptó para su propio robot. Ochocientos puntos, rango Capitán K8s. Pero lo que más vale es lo que queda en el repositorio: cualquiera puede clonarlo, correr `reporte.py --check` y comprobar que cada número es cierto.

*En pantalla: el README completo y el enlace al repositorio.*
