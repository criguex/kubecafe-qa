# Guion para video o pódcast — De una taza a una cadena de cafeterías (Kubernetes)

Guion hablado en dos voces, **Profe** y **Aprendiz**, listo para pegarlo en NotebookLM y generar un video o un pódcast de aprendizaje. Está dividido en bloques cortos (unos 30 a 60 segundos hablados cada uno) para que la conversación fluya natural, con preguntas reales y respuestas sencillas. Español de Colombia, cálido, sin tecnicismos sin explicar, sin emojis.

Todo el contenido viene de lo que de verdad se hizo en el curso **"De Cero a Capitán en Kubernetes"** (Cloud Native Medellín) y en el trabajo de calidad que se le aplicó encima. Nada está inventado.

---

## Bloque 1 — Para abrir

**Profe:** Hoy vamos a contar una historia completa: cómo Cristian aprendió Kubernetes tomando un curso que se llama "De Cero a Capitán", y cómo, además de aprender, se dedicó a comprobar que todo lo del curso funcionara de verdad, como hace un detective de calidad.

**Aprendiz:** Espera, ¿Kubernetes? Eso suena complicadísimo.

**Profe:** Se oye complicado, pero en el fondo es una idea sencilla. Vamos a contarla con una historia de cafeterías. Al final vas a entender todo sin que haya hecho falta ni un solo tecnicismo sin explicar.

**Aprendiz:** Listo, cuéntame desde el principio. ¿Dónde empieza esto?

**Profe:** Empieza con una sola taza de café en tu casa.

---

## Bloque 2 — La bolsa sellada (Docker)

**Profe:** Imagina que haces el mejor café del mundo en tu casa. Tu amigo lo intenta hacer en la suya y le queda horrible: su agua es distinta, su olla es distinta, se le olvidó un paso.

**Aprendiz:** Ay, sí, eso pasa siempre. ¿Y entonces qué se te ocurre?

**Profe:** Se te ocurre meter en una bolsa sellada el café ya molido, la receta exacta, la cucharita precisa, hasta la cantidad de agua. Donde sea que abran esa bolsa, el café sale igual.

**Aprendiz:** O sea que la bolsa es como una especie de kit cerrado que nadie puede dañar.

**Profe:** Exacto. Esa bolsa sellada se llama, en la jerga del curso, **imagen**. La receta escrita de cómo armarla es el `Dockerfile`. Y cuando esa bolsa se abre y se sirve de verdad, eso ya es un **contenedor**: la taza servida y caliente. A toda esa herramienta de armar bolsas se le llama **Docker**, y es justo lo primero que enseña el curso, en su semana cero.

---

## Bloque 3 — De una taza a una cadena de cafeterías

**Aprendiz:** Bueno, ya entendí la bolsa sellada. ¿Y para qué necesito algo más, si ya puedo servir café así?

**Profe:** Buena pregunta. Una bolsa sirve para hacer una taza, en un solo lugar. Pero, ¿qué pasa si de pronto llegan mil clientes pidiendo café al mismo tiempo? ¿O si se te cae una taza al piso? ¿O si en una mesa se va la luz?

**Aprendiz:** Ahí sí se complica. Con una sola persona sirviendo, nadie alcanza a reponer nada.

**Profe:** Exacto, y ahí aparece **Kubernetes**. Esa es la diferencia real entre los dos: Docker te da la bolsa sellada, para servir una taza en un lugar. Kubernetes es la gerencia de toda una cadena de cafeterías. En vez de decirle "sirve esta taza en esa mesa", le dices lo que quieres que exista siempre: "quiero que haya siempre tres tazas de este café, listas, en cualquier mesa con espacio". Y la gerencia se encarga de que eso sea cierto todo el tiempo, sola, sin que tú estés vigilando.

**Aprendiz:** ¿Y esa gerencia tiene gente trabajando ahí adentro, o cómo funciona?

**Profe:** Tiene varios encargados. La caja recibe y revisa cada pedido. Un libro de cuentas anota todo lo pedido, para no olvidarlo. Alguien reparte las mesas según quién tiene espacio libre. En cada mesa hay un barista que prepara de verdad y vigila la temperatura. Un supervisor cuenta las tazas todo el tiempo, y si falta una, manda a servir otra de inmediato. Y un mesero siempre sabe a cuáles tazas llevar al cliente, aunque las tazas vayan cambiando por detrás.

---

## Bloque 4 — Semana 00: las bolsas mal armadas

**Aprendiz:** Entonces, ¿cómo empieza el curso? ¿Directo con la cadena completa?

**Profe:** No, empieza por la bolsa sellada, con Docker. Y en esa primera semana el curso entrega, a propósito, cinco bolsas mal armadas, para que cada estudiante las investigue como un misterio.

**Aprendiz:** Cuéntame uno.

**Profe:** El primer misterio es la taza que se apaga sola: arrancas el contenedor y se apaga casi de inmediato, sin ningún error. Resulta que el que debía quedarse sirviendo se fue a trabajar en segundo plano, y Docker piensa que el trabajo ya terminó, aunque nadie se quedó atendiendo.

**Aprendiz:** Qué raro. ¿Y los otros?

**Profe:** Hay una receta a la que le faltaba un ingrediente obligatorio, así que avisa el error apenas arranca. Hay un barista que resulta tener la llave de todo el edificio en vez de solo su mesa, lo cual es peligroso. Hay una bolsa que, sin querer, trae adentro una libreta con contraseñas que nunca debieron empacarse. Y hay una ventanilla equivocada: el café está listo, pero el cliente toca una puerta y nadie contesta, porque el barista está escuchando por otra puerta distinta.

**Aprendiz:** ¿Y cómo se descubre cuál es cada problema?

**Profe:** Mirando con calma lo que de verdad pasa: si el contenedor se apaga, revisar quién quedó al frente; si hay un error, leer el mensaje exacto que deja escrito; si alguien tiene demasiado permiso, preguntar quién es en realidad; si hay algo que no debía estar ahí, abrir la bolsa y mirar por dentro.

---

## Bloque 5 — Un hallazgo curioso en la semana 00

**Profe:** Y aquí pasó algo interesante: mientras se investigaba el misterio del ingrediente faltante, se descubrió que el propio robot que califica los retos del curso tiene un error.

**Aprendiz:** ¿El robot se puede equivocar?

**Profe:** Sí. Puede dar por bueno un reto que en la práctica sigue roto, solo porque el texto de las instrucciones ya trae las palabras que el robot anda buscando, sin fijarse en si el contenedor de verdad funciona. Más adelante contamos esto con calma, porque fue uno de los hallazgos más importantes de todo el trabajo.

---

## Bloque 6 — Semana 01: la bandeja y la oficina de gerencia

**Aprendiz:** Ya entendí la bolsa sellada. ¿Qué sigue?

**Profe:** La semana uno habla de la **bandeja**. En Kubernetes nunca se sirve una taza suelta: siempre va sobre una bandeja, a veces con un vasito de agua acompañando. Esa bandeja es lo mínimo que de verdad se lleva a una mesa, y se llama **Pod**.

**Aprendiz:** ¿Y la oficina de gerencia de la que hablabas antes, dónde entra?

**Profe:** Justo ahí: la oficina organiza todo sin preparar café ella misma. Tiene la caja que revisa pedidos, el libro de cuentas, un despachador que decide en qué mesa cabe cada bandeja nueva, y en cada mesa un barista propio que recibe la orden y la vigila.

**Aprendiz:** ¿Y qué misterios trajo esta semana?

**Profe:** Cuatro. Una bandeja con la etiqueta de una bolsa que no existe en la bodega. Una bandeja que se cae una y otra vez apenas el barista la suelta. Una bandeja que pide tantísimos recursos, como sesenta y cuatro cafeteras, que ninguna mesa del local alcanza, y se queda esperando para siempre. Y una orden con tantos errores de escritura que la caja ni siquiera la acepta.

**Aprendiz:** ¿Y por qué una bandeja se cae en bucle?

**Profe:** Porque el proceso de adentro se cae, el barista la vuelve a servir, se vuelve a caer, y así sin parar. La pista está en leer lo que el propio proceso dice justo antes de caerse: ahí queda el motivo exacto escrito.

---

## Bloque 7 — Semana 02: el supervisor de barra

**Aprendiz:** ¿Y si un barista falla? ¿Quién lo nota?

**Profe:** Para eso existe un supervisor de barra. Camina entre las mesas contando baristas: si la orden dice que siempre debe haber tres trabajando y hay dos, repone el tercero enseguida, sin que el cliente note nada. A eso se le llama autorreparación.

**Aprendiz:** ¿Y si quiero cambiar la receta del café?

**Profe:** El mismo supervisor sabe hacerlo sin cerrar la tienda: va reemplazando baristas uno por uno con la receta nueva, mientras los demás siguen atendiendo con la receta vieja. Y si la receta nueva sale mala, en segundos se puede volver a la anterior. A eso se le llama revertir, o hacer rollback.

**Aprendiz:** ¿Qué misterios hubo aquí?

**Profe:** Un supervisor que no reconocía a sus propios baristas, porque la lista de nombres no coincidía con la etiqueta real que llevaban puesta. Una receta que pedía un ingrediente que nunca llegó a la bodega. Una instrucción de cambio escrita con una palabra que no era ninguna de las dos formas válidas. Y una orden con los renglones corridos, como si parte del pedido quedara metida dentro de otra parte por error.

---

## Bloque 8 — Semana 03: el mesero de barra fija y la puerta de entrada

**Aprendiz:** Dijiste antes que los baristas cambian de mesa todo el tiempo. ¿Eso no es un problema para encontrarlos?

**Profe:** Sí, por eso existe el mesero de barra fija: siempre está en el mismo lugar conocido y lleva el pedido a cualquier barista disponible y sano, aunque los baristas de atrás vayan cambiando. En la jerga, eso es un **Service**.

**Aprendiz:** ¿Y los clientes que vienen de la calle, de fuera de la cafetería?

**Profe:** Para ellos hace falta una puerta principal que los recibe, y una recepcionista que decide a cuál mesero mandar a cada cliente según lo que pida. Esta semana trajo cuatro misterios sobre eso: un mesero que busca una barra con el nombre equivocado y no encuentra a nadie; un mesero que llega a la mesa correcta pero toca la ventanilla equivocada; una puerta externa con un número fuera del rango permitido; y una recepcionista que manda a los clientes hacia una puerta que nunca se construyó.

**Aprendiz:** ¿Y cómo se nota cada uno de esos problemas?

**Profe:** Comparando, con calma, lo que el mesero o la recepcionista tienen anotado contra lo que de verdad existe: el nombre real de los baristas, el número real de la ventanilla, el rango permitido, la puerta que sí se construyó.

---

## Bloque 9 — Semana 04: la bodega, las especias y los papeles secretos

**Aprendiz:** ¿Y si quiero cambiar el menú o los precios sin tener que volver a sellar una bolsa nueva?

**Profe:** Para eso existen dos cajitas separadas de la bolsa. El frasco de azúcar, canela y especias ajusta el sabor sin tocar la receta sellada; eso es un ConfigMap, para datos que no son secretos. Y la caja fuerte con llaves guarda contraseñas y tokens; eso es un Secret.

**Aprendiz:** ¿Los Secrets son súper seguros entonces?

**Profe:** Son el lugar correcto para empezar, pero importante: los valores quedan codificados, no cifrados de verdad. Es más parecido a escribirlos al revés que a ponerles una clave real. Hay que seguir tratándolos con cuidado.

**Aprendiz:** ¿Y qué pasa con las cosas que necesitan guardarse por más tiempo?

**Profe:** Ahí entra la bodega externa, que es un almacenamiento de verdad, y el contrato o ticket que un Pod usa para pedir espacio en esa bodega. Si el ticket pide algo que nadie tiene disponible, se queda esperando para siempre, igual que la bandeja que pedía demasiadas cafeteras.

**Aprendiz:** ¿Qué misterios trajo esta semana?

**Profe:** Cinco: un nombre de frasco que no coincide, una caja fuerte con la combinación mal escrita, un contrato de bodega que nunca se firma, un estante con el nombre que no calza exactamente, y un frasco al que le falta justo la clave que alguien necesita leer en el momento de servir.

---

## Bloque 10 — Semana 05: el termómetro, el presupuesto y el carnet

**Aprendiz:** ¿Y cómo saben si todo está sano de verdad?

**Profe:** Con termómetros. Uno espera con paciencia mientras la máquina calienta, para no juzgarla antes de tiempo. Otro decide si la bandeja está lista para recibir clientes. Y otro, el más importante, decide si hace falta reiniciar algo porque de verdad dejó de funcionar.

**Aprendiz:** ¿Y el presupuesto de agua y electricidad del que hablabas al principio?

**Profe:** Cada mesa tiene un mínimo garantizado y un tope máximo. Si una taza se desborda de electricidad más allá de su tope, la mesa se apaga de inmediato para proteger al resto del local. Eso se llama quedar "sin memoria", y siempre deja el mismo número de salida como huella: el ciento treinta y siete.

**Aprendiz:** ¿Y el carnet de empleado?

**Profe:** Define exactamente qué puede consultar o modificar cada persona. Preguntarle al sistema "¿este carnet puede hacer esto?" es como pedirle al guardia que revise el carnet antes de intentar algo, sin tener que intentarlo de verdad primero.

**Aprendiz:** ¿Qué misterios hubo?

**Profe:** Un termómetro que mide en la ventanilla equivocada y reinicia la máquina sin necesidad. Una taza que se desborda y apaga la mesa. Un barista al que le quitan la llave maestra, pero que solo sabe trabajar con ella puesta, así que nunca llega a arrancar. Y un carnet de auditoría que no abre la puerta correcta, porque tenía permiso para otra cosa distinta a la que en realidad necesitaba.

---

## Bloque 11 — Semana 06: el kit de franquicia

**Aprendiz:** ¿Y la última semana, de qué trata?

**Profe:** De un kit de franquicia, llamado Helm. Hasta ahora, cada vez que se quería abrir una sucursal nueva había que escribir a mano todos los papeles. Con este kit, hay un plano maestro con una hoja de personalización por ciudad: en una ciudad grande puede decir cinco réplicas, en una pequeña, dos, sin tocar el plano general.

**Aprendiz:** ¿Y ya se resolvió esta semana?

**Profe:** Esta cierra la historia completa. Con un solo comando se inaugura la sucursal entera. Cada remodelación queda anotada en una bitácora, y si una remodelación sale mal, se puede volver exactamente a la anterior en segundos. Y antes de abrir al público, hay una inspección de calidad: un cliente de prueba que confirma que todo responde bien.

**Aprendiz:** ¿Qué misterios esperan ahí?

**Profe:** Seis: un plano con los datos básicos mal llenados, una hoja de personalización con un nombre que no calza, un bloque de configuración mal alineado, una sucursal inaugurada donde nadie encuentra al mesero, una inspección de calidad que siempre reprueba, y una remodelación real que sale mal y obliga a usar la bitácora para volver atrás de verdad.

---

## Bloque 12 — Cómo se prueban las cosas, como buenos detectives de calidad

**Aprendiz:** Oye, y volviendo a lo que dijiste al principio: ¿cómo se comprueba que un misterio quedó de verdad resuelto, y no solo "parece" resuelto?

**Profe:** Con tres pruebas, no con una sola. Imagina que estás probando una alarma contra incendios. No basta con que la alarma exista.

**Aprendiz:** ¿Y entonces qué hay que comprobar?

**Profe:** Primero, una prueba negativa: si hay humo de verdad, ¿la alarma sin arreglar de verdad no suena, o suena mal? Si ya suena bien por accidente, tu prueba no sirve para nada, porque no está detectando el problema real.

**Aprendiz:** Tiene sentido. ¿Y después?

**Profe:** Después, una prueba positiva: ya arreglada la alarma, con humo de verdad, ¿ahora sí suena como debe? Y por último, la más curiosa: una prueba mutante. A propósito, le vuelves a cortar un cable a la alarma ya arreglada. Si tu prueba no se da cuenta de que algo se volvió a romper, significa que la prueba en realidad no estaba vigilando lo que creías que vigilaba.

**Aprendiz:** O sea que es como probar a la propia prueba.

**Profe:** Exactamente, eso es lo que significa "probar al que prueba". Y en este proyecto, cada uno de los misterios del curso se probó así, tres veces, fijándose siempre en el comportamiento real, no en si el papel se veía bien a simple vista: si el contenedor seguía corriendo, si el barista de verdad no era el gerente general, si una página respondía con éxito. Cada corrida dejó su rastro guardado, con fecha y con una tabla que anota qué se esperaba y qué pasó de verdad.

---

## Bloque 13 — Lo que más se hizo, además de resolver los misterios

**Aprendiz:** Dijiste que esto no se quedó solo en resolver los retos. ¿Qué más se hizo?

**Profe:** Cuatro cosas más, todas con la misma idea: aprender haciendo, y dejar las cosas mejor que como las encontramos.

**Aprendiz:** Empecemos por el robot que mencionaste antes, el que reparte los puntos.

**Profe:** Se armó una colección de treinta y siete casos de prueba distintos para ese robot, y cada uno se confirmó de verdad, corriéndolo en un clúster real, para ver si lo que decía el robot coincidía con la realidad. El resultado: el robot se equivocaba en veintiséis de esos treinta y siete casos.

**Aprendiz:** ¿Veintiséis? ¡Son bastantes!

**Profe:** Sí. En veintidós casos le daba puntos completos a algo que en la práctica seguía roto. Y en cuatro casos, al revés: rechazaba una solución que en realidad sí funcionaba, solo porque estaba escrita de una forma un poco distinta a la esperada. En vez de guardarse el hallazgo, se armó un reporte completo y se mandó al curso, con la causa de cada error y una propuesta de arreglo lista para revisar.

**Aprendiz:** ¿Y eso qué logra?

**Profe:** Deja el robot calificador funcionando mejor para todos los estudiantes que vengan después, no solo para quien lo encontró.

---

## Bloque 14 — Seguridad, figuras en 3D y dos laboratorios

**Aprendiz:** ¿Y las otras tres cosas que hicieron?

**Profe:** La segunda fue revisar qué tan segura era la parte automática del curso, la que corre sola cuando alguien entrega un reto. Se encontraron y se reportaron en privado unos detalles de seguridad, con respeto, directamente a quienes organizan el curso, para que ellos decidieran qué hacer con esa información.

**Aprendiz:** ¿Y la tercera?

**Profe:** Se construyeron dos figuras en tres dimensiones, que se pueden recorrer con el mouse como maquetas de museo. Una muestra todo el camino, de la bolsa sellada hasta el café servido con éxito, en ocho estaciones. La otra muestra, en siete estaciones, cada tipo de problema real que apareció en los misterios: la bolsa que no se encuentra, la bandeja que cae en bucle, la que espera para siempre, y así.

**Aprendiz:** ¿Y la cuarta?

**Profe:** Se armaron dos laboratorios de Kubernetes separados, funcionando al mismo tiempo en la misma máquina de trabajo, para poder avanzar en dos semanas distintas del curso en paralelo, sin que una interfiriera con la otra.

---

## Bloque 15 — Cierre: de cero a capitán

**Aprendiz:** Para cerrar, ¿qué significa eso de "de cero a capitán"?

**Profe:** El curso tiene rangos que van subiendo a medida que se completan semanas, desde apenas registrarse hasta terminar casi todo el camino. Y el nombre lo resume perfecto: nadie empieza sabiendo manejar una cadena entera de cafeterías. Se empieza por entender una sola bolsa sellada de café, y semana tras semana se va aprendiendo a manejar más responsabilidad, hasta poder sostener una cadena completa funcionando sola.

**Aprendiz:** ¿Y qué fue lo que de verdad aprendió Cristian en todo esto?

**Profe:** No fue solo "cómo se usa Kubernetes". Fue, sobre todo, una forma de trabajar: nunca dar por bueno algo solo porque parece que funciona; comprobarlo de tres maneras distintas; dejar un rastro claro para que cualquiera pueda revisarlo después; y cuando se encuentra un error en una herramienta que usan muchas más personas, como el robot que reparte los puntos, no quedarse callado, sino reportarlo con respeto y con una solución a la mano.

**Aprendiz:** O sea que, al final, ser un buen detective de calidad no es desconfiar de todo.

**Profe:** Exacto. Es comprobar las cosas con cuidado, porque ahí es donde de verdad se aprende cómo funcionan. Y así fue como, cafetería por cafetería, bandeja por bandeja, se recorrió el camino de cero a capitán.

**Aprendiz:** Gracias por contarlo así, tan sencillo.

**Profe:** Con gusto. Nos vemos en la próxima sucursal de KubeCafé.
