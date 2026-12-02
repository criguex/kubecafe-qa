# De una taza de café a una cadena de cafeterías: Kubernetes explicado para cualquier persona

Esto cuenta, de forma sencilla, todo lo que pasó en un curso que se llama **"De Cero a Capitán en Kubernetes"**, organizado por una comunidad que se llama **Cloud Native Medellín**. Cristian tomó ese curso y, además de resolver los retos, hizo algo extra: le aplicó mirada de control de calidad a todo. Es decir, no se quedó solo con "parece que funciona", sino que comprobó, con pruebas de verdad, que cada cosa funcionaba de verdad, y encontró y arregló varias cosas por el camino.

Vamos a contarlo todo con una sola historia: la de una cafetería. Primero una cafetería pequeña, de una sola taza. Después una cadena enorme, con muchas sucursales. Esa cadena se llama, en el curso, **KubeCafé**.

No hace falta saber nada de computadores para entender esto. Vamos paso por paso.

---

## 1. Docker: la bolsa de café sellada

Imagina que haces el mejor café del mundo en tu casa. Tu amigo lo prueba en la suya y le queda horrible: su agua es distinta, su olla es distinta, se le olvidó un paso de la receta, o usó la cantidad equivocada de café.

Entonces se te ocurre algo: meter en una **bolsa sellada** el café ya molido, la receta exacta, la cucharita precisa, y hasta instrucciones de cuánta agua y qué temperatura usar. Donde sea que abran esa bolsa, el café sale igual.

- La **receta escrita** de cómo armar la bolsa se llama `Dockerfile` (un archivo de texto con los pasos, uno por uno).
- La **bolsa sellada**, ya armada, es la **imagen**. Nadie la puede cambiar por dentro; si quieres otra receta, armas otra bolsa.
- La **taza servida**, ya caliente y lista para tomar, es el **contenedor**: la imagen puesta a correr de verdad.

A esta herramienta de armar bolsas selladas se le llama **Docker**, y es el tema de la primera semana del curso (la semana 00).

### Por qué una bolsa sellada no basta: la taza contra la cadena de cafeterías

Una bolsa de café sirve para hacer **una** taza, en **un** lugar. Pero ¿qué pasa si de repente llegan mil clientes pidiendo café al mismo tiempo? ¿Y si se te cae una taza al piso? ¿Y si en una mesa se va la luz? Con una sola bolsa y una sola persona sirviendo, no hay quién reponga la taza caída, ni quién atienda a los mil clientes.

Ahí es donde entra **Kubernetes**. La diferencia es exactamente esa: Docker te da la bolsa sellada y te deja servir una taza en un lugar. Kubernetes es **la gerencia de toda una cadena de cafeterías**: tú no le dices "sirve esta taza en esa mesa", le dices **lo que quieres que exista siempre**, por ejemplo "quiero que haya siempre 3 tazas de este café listas, en cualquier mesa que tenga espacio". Y la gerencia se encarga de que eso sea verdad todo el tiempo, sin que tengas que estar vigilando: si una taza se cae, manda a servir otra enseguida; si una mesa se llena, usa otra; si cambian de receta, la va cambiando poco a poco sin cerrar el local.

Por eso una bolsa sellada (Docker) **lleva** a necesitar una gerencia de cadena (Kubernetes): entre más gente quiere tu café, más necesitas que alguien (o algo) se encargue de reponer, repartir y vigilar automáticamente, en vez de hacerlo tú a mano cada vez.

La gerencia de la cadena tiene varios encargados, cada uno con su trabajo:

- **La caja** (se llama `kube-apiserver`) recibe todos los pedidos y revisa que estén bien escritos antes de aceptar nada.
- **El libro de cuentas** (`etcd`) anota todo lo que se pidió, para no olvidarlo nunca.
- **El que reparte las mesas** (`kube-scheduler`) mira qué mesa tiene espacio, agua y cafetera libres, y ahí manda la bandeja.
- **El barista de cada mesa** (`kubelet`) prepara la bandeja de verdad y le toma la temperatura todo el tiempo.
- **El supervisor** (el *controller*) cuenta las tazas constantemente: si falta una, manda a servir otra de inmediato.
- **El mesero** (`Service`) siempre sabe a cuáles tazas llevar a los clientes, aunque las tazas (y los baristas que las sirven) vayan cambiando.

Con esa idea en la cabeza, ya podemos recorrer semana por semana lo que enseña el curso, y los pequeños misterios (los "retos rotos") que había que resolver en cada una.

---

## 2. Semana 00: la bolsa mal armada (Docker)

El curso entrega, a propósito, 5 bolsas mal armadas (archivos `Dockerfile` con errores) para que cada estudiante las investigue y las arregle. Cada una es un pequeño misterio con un síntoma raro.

**Misterio 1 — la taza que se apaga sola.** Uno arranca el contenedor y, en vez de quedarse "vivo" sirviendo café, se apaga solo casi de inmediato (en la jerga del curso: `Exited (0)`, que significa "terminó, y sin errores"). ¿Cómo se investiga? Mirando qué proceso queda "al frente de la taza": si el que debía quedarse sirviendo decide irse a hacer otra cosa en segundo plano, Docker entiende que el trabajo ya se acabó y apaga todo, aunque en realidad nadie se quedó atendiendo.

**Misterio 2 — la receta con el ingrediente que nadie puso.** El contenedor arranca y se cae con un error (`Exited (1)`, "terminó con un error"). Mirando los mensajes del contenedor, aparece un aviso bien claro: falta un ingrediente obligatorio que la receta necesita para funcionar, uno que debía venir metido dentro de la bolsa (una variable de entorno) y que nunca se puso.

**Misterio 3 — el barista con la llave de todo el edificio.** El café se sirve bien, pero si le preguntas a la taza "¿quién te sirvió?", la respuesta es "el gerente general del edificio" (el usuario `root`, el que puede tocar absolutamente todo). Eso es peligroso: si algo sale mal, ese barista puede dañar cosas que no debería poder tocar. El misterio se resuelve dándole al barista solo la llave de su propia mesa, no la del edificio entero.

**Misterio 4 — la bolsa con la libreta de contraseñas adentro.** Si abres la bolsa sellada por dentro, encuentras una libreta con contraseñas y claves secretas que nunca debieron empacarse ahí. Pasó porque, al armar la bolsa, se metió "todo lo que había en la mesa de trabajo" sin revisar, en vez de elegir a mano justo lo que hacía falta. La solución es hacer una lista de "esto nunca se empaca" y, además, elegir uno por uno los ingredientes que sí entran.

**Misterio 5 — la ventanilla equivocada.** El contenedor está encendido (`docker ps` dice que está `Up`, vivo), pero si tocas la ventanilla de atención al cliente, nadie contesta (`Connection refused`, "la conexión fue rechazada"). Investigando por dentro, resulta que el barista está escuchando pedidos por una ventanilla interna de la cocina, no por la ventanilla de la calle que los clientes sí pueden tocar, y además el puerto (el número de ventanilla) no es el que se le prometió al cliente.

Un dato curioso de esta semana: mientras se investigaba el misterio 2, se descubrió que **el mismo robot que califica los retos del curso tiene un error**: puede dar por bueno un reto que en la práctica sigue roto, solo porque el texto de las instrucciones ya contiene las palabras que el robot anda buscando. Más adelante se cuenta esto con calma, porque fue uno de los hallazgos más importantes de todo el trabajo.

---

## 3. Semana 01: la bandeja y la oficina de gerencia (Pods y arquitectura)

Ya existe la bolsa sellada. Pero en una cafetería de verdad nunca se sirve una taza suelta, flotando en el aire: siempre va sobre una **bandeja**, a veces con un vasito de agua acompañando la taza principal. Esa bandeja —lo mínimo que de verdad se lleva a una mesa— es lo que Kubernetes llama **Pod**.

Para servir bandejas en grande hacen falta **mesas de trabajo** con agua y cafeteras (los **nodos**, las máquinas reales donde todo corre) y una **oficina de gerencia** que organiza todo sin preparar café ella misma: ahí están la caja (recibe y revisa los pedidos), el libro de cuentas (anota todo), el despachador (decide en qué mesa cabe cada bandeja nueva) y, en cada mesa, un barista propio que recibe la orden de la gerencia, prepara la bandeja y la vigila para que no se enfríe.

Esta semana trajo 4 bandejas con problemas:

**Misterio 1 — la bandeja con la etiqueta de una bolsa que no existe.** El barista va a la bodega a buscar una bolsa de café con una etiqueta exacta, y esa bolsa simplemente no existe ahí (en la jerga: `ImagePullBackOff`, "no se pudo descargar la imagen, y Kubernetes sigue reintentando"). Lo interesante es que, antes de llegar a ese síntoma, había **otro** problema escondido: el pedido ni siquiera se había aceptado todavía, porque pedía un número de ventanilla imposible. Fue necesario arreglar un problema a la vez para que apareciera el segundo: cuando un pedido tiene varios errores, el primero que la gerencia detecta puede tapar a los demás.

**Misterio 2 — la bandeja que se cae una y otra vez.** El barista sirve la bandeja, algo hace que se le resbale de las manos, la vuelve a servir, se le resbala otra vez, y así sin parar (`CrashLoopBackOff`: el contenedor arranca y se cae, en bucle). Para saber por qué se resbala siempre, hay que leer lo que el propio proceso dice justo antes de caerse: ahí queda escrito el motivo exacto.

**Misterio 3 — la bandeja que pide 64 cafeteras.** El pedido exige una cantidad de recursos tan enorme (muchísima más agua y muchísimas más cafeteras de las que existen en cualquier mesa del local) que el despachador revisa todas las mesas, ninguna alcanza, y deja la bandeja esperando para siempre (`Pending`, "en espera, sin que nadie pueda atenderla todavía"). Para investigarlo se compara lo que pide el pedido contra lo que de verdad tiene cada mesa disponible.

**Misterio 4 — la orden llena de errores de escritura.** La caja ni siquiera acepta el papel: tiene palabras que no existen en el formulario oficial, o un campo mal nombrado. La gerencia revisa cada pedido con mucho cuidado antes de aceptarlo (lo que se llama *validación estricta*) y dice, con el mensaje exacto, cuál palabra está mal. La manera de investigarlo es corregir un error a la vez y volver a preguntarle a la gerencia qué falta.

---

## 4. Semana 02: el supervisor de barra (Deployments)

Una bandeja sola es frágil: si el barista se resbala, o se va a almorzar, o simplemente un día no llega, nadie atiende esa mesa. Por eso se contrata a un **supervisor de barra**, que camina entre las mesas contando baristas. Si la orden dice que siempre debe haber 3 trabajando y de repente hay 2, el supervisor repone el tercero de inmediato, sin que el cliente note nada. A esto se le llama **autorreparación** (en inglés, *self-healing*).

Ese mismo supervisor sabe cómo cambiar la receta del café sin cerrar la tienda: va reemplazando baristas uno por uno con la receta nueva, mientras los demás siguen atendiendo con la receta vieja hasta que les toque el turno (una **actualización progresiva**, o *rolling update*). Y si la receta nueva sale mala, en segundos se puede volver a la receta anterior (un **rollback**).

Los 4 misterios de esta semana eran órdenes mal dadas al supervisor:

**Misterio 1 — el supervisor que no reconoce a sus propios baristas.** La lista de nombres que el supervisor debía vigilar no coincidía con el nombre real que llevaban puestos los baristas (sus **etiquetas**). Entonces el supervisor cuenta cero baristas propios y no sabe a quién cuidar, aunque las bandejas sí estén ahí. Se investiga comparando, letra por letra, la lista que el supervisor busca contra la etiqueta real que lleva cada barista.

**Misterio 2 — la receta que pide un ingrediente que nunca llegó.** El supervisor manda a los baristas nuevos a buscar una bolsa de café que nunca llegó a la bodega (otra vez `ImagePullBackOff`), y ninguna mesa nueva queda lista. Este misterio además sirve para practicar algo importante: si el cambio de receta sale mal, ¿cómo se vuelve exactamente a la receta anterior sin perder a los baristas que ya estaban trabajando bien?

**Misterio 3 — la instrucción de cambio mal escrita.** El papel que explica "cómo reemplazar baristas uno por uno" trae una palabra que no es ninguna de las dos formas válidas que existen para cambiar de receta, así que la caja lo rechaza antes de empezar nada.

**Misterio 4 — la orden con los renglones corridos.** El formulario parece correcto a primera vista, pero tiene partes del pedido metidas dentro de otra parte por error, como si alguien hubiera corrido los renglones. La caja no logra leerlo y lo rechaza de inmediato.

---

## 5. Semana 03: el mesero de barra fija y la puerta de entrada (Services y Gateway)

Los baristas cambian de mesa todo el tiempo: cada vez que uno se reemplaza (por un cambio de receta, por autorreparación, o porque una mesa se dañó), termina en un lugar distinto. Si mandaras a los clientes a buscar directamente al barista, los perderías en el camino. Por eso existe un **mesero de barra fija**: siempre está en el mismo lugar conocido, y lleva el pedido a cualquier barista disponible y sano, aunque los baristas de atrás vayan cambiando. Eso es un **Service**: una dirección estable que siempre apunta a los Pods correctos.

Para los clientes que vienen de la calle (de fuera de la cafetería), hace falta además una puerta principal que los recibe (el **Gateway**) y una recepcionista que decide a cuál mesero mandar a cada cliente según lo que pida (el **HTTPRoute**).

Los 4 misterios de esta semana eran problemas para llegar hasta el barista correcto:

**Misterio 1 — el mesero que busca una barra con el nombre equivocado.** Tiene anotado un nombre de mesa que ningún barista real lleva puesto, así que no encuentra a nadie a quien atender (la lista de baristas conectados, los **Endpoints**, queda vacía). Se investiga comparando el nombre que busca el mesero contra las etiquetas reales que llevan los baristas candidatos.

**Misterio 2 — el mesero que toca la ventanilla equivocada.** Llega a la mesa correcta, el barista correcto sí está ahí, pero el mesero golpea una puertita (un número de puerto) que no es por donde ese barista entrega el café de verdad. Aunque el mesero sí "encuentra" al barista, nadie contesta.

**Misterio 3 — la puerta externa con un número fuera del mapa.** Alguien pidió abrir una ventanilla de atención directa desde la calle en un número que el mapa de la ciudad ni siquiera reconoce como válido para ese uso (hay un rango de números permitido para este tipo de ventanilla externa, y este número se salía de ese rango). La caja rechaza el pedido de inmediato.

**Misterio 4 — la recepcionista que manda a los clientes a una puerta que no existe.** La recepcionista da instrucciones hacia una entrada que nunca se construyó, así que, sin importar qué pida el cliente, nadie llega a ningún lado.

---

## 6. Semana 04: la bodega, las especias y los papeles secretos (ConfigMaps, Secrets y almacenamiento)

Hasta ahora la receta siempre venía fija dentro de la bolsa sellada. Pero muchas veces quieres poder cambiar detalles —el menú, los precios, la moneda, una contraseña— sin tener que volver a tostar y sellar una bolsa nueva cada vez. Para eso existen dos cajitas separadas de la imagen:

- El **ConfigMap** es como el frasco de azúcar, canela y especias del mesón: ajusta el sabor sin tocar la receta sellada. Sirve para datos que no son secretos.
- El **Secret** es la caja fuerte con llaves: guarda contraseñas, tokens y certificados. Importante: los valores quedan **codificados**, no **cifrados** de verdad —es como escribirlos al revés, no como ponerles una clave real— así que un Secret no es un lugar mágicamente inviolable, es solo el lugar correcto para empezar a tratarlos con cuidado.

También aparece el tema de dónde se guardan las cosas que necesitan sobrevivir más tiempo que una sola bandeja: un **emptyDir** es una bandeja desechable que nace y muere junto con el Pod; un **hostPath** es un estante fijo amarrado a una mesa específica (si la bandeja se reprograma en otra mesa, pierde el estante); un **PersistentVolume** (PV) es una bodega externa de verdad, y un **PersistentVolumeClaim** (PVC) es el contrato o ticket que un Pod usa para pedir espacio en esa bodega. El PVC solo queda "enlazado" (`Bound`) si encuentra una bodega que calce en tamaño y tipo; si no, se queda esperando para siempre (`Pending`, igual que la bandeja que pedía 64 cafeteras).

Los 5 misterios de esta semana:

**Misterio 1 — el nombre del frasco que no coincide.** El Pod nunca llega a estar listo (`CreateContainerConfigError`, "hubo un error armando la configuración antes de poder arrancar el contenedor"). El frasco de especias existe, pero el nombre exacto que el Pod busca dentro de ese frasco no es el mismo que el frasco realmente tiene escrito.

**Misterio 2 — la caja fuerte con la combinación mal escrita.** Mismo síntoma (`CreateContainerConfigError`), pero esta vez el problema está en la caja fuerte: o el nombre no coincide, o la clave adentro no es la esperada.

**Misterio 3 — el contrato de bodega que nunca se firma.** El ticket pide un tipo y un tamaño de bodega que nadie tiene disponible en ese momento, así que el contrato nunca se cierra y la bandeja espera para siempre (`Pending`), exactamente igual que cuando se pedían demasiadas cafeteras en la semana 01, pero esta vez por espacio de almacenamiento, no por cafeteras.

**Misterio 4 — el estante con el nombre que no calza.** El papel del pedido es rechazado de inmediato, antes de crear nada, porque el nombre del estante donde se quiere guardar algo no coincide exactamente con el nombre del estante que de verdad existe en la lista de estantes declarados.

**Misterio 5 — el frasco que falta justo en el momento de servir.** El Pod se queda atascado "preparándose" sin nunca terminar (`ContainerCreating`, y se queda ahí sin avanzar). La clave que un archivo necesita leer desde el frasco de especias no existe con ese nombre exacto dentro del frasco, así que el barista nunca termina de montar lo que necesita para servir.

---

## 7. Semana 05: el termómetro, el presupuesto y el carnet de empleado (Salud, recursos y seguridad)

Esta semana es sobre cuidar que las cosas estén de verdad sanas, que no se desborden, y que cada quien tenga acceso solo a lo que le toca.

- El **startupProbe** es el tiempo de precalentamiento de la máquina de café: espera con paciencia antes de empezar a vigilar si algo anda mal, para no juzgar una máquina que todavía está calentando.
- El **readinessProbe** es el termómetro de entrega: el mesero no lleva la bandeja a la mesa hasta que el café terminó de prepararse al 100%. Si este termómetro marca "no está listo", el Pod sigue vivo, solo que deja de recibir clientes por un rato.
- El **livenessProbe** es el termómetro de "¿sigue de verdad funcionando?": si el café se enfrió o la máquina se trabó, este termómetro hace que el barista retire la taza y sirva una fresca, es decir, que Kubernetes reinicie el contenedor.
- Los **requests** y **limits** son el dosificador de agua y electricidad de cada mesa: `requests` garantiza el mínimo que esa mesa necesita, y `limits` es el tope máximo que nunca puede pasar. Si una taza se desborda de electricidad más allá de su tope, la mesa se apaga de inmediato para proteger al resto del local (eso es quedar **OOMKilled**: "matado por quedarse sin memoria", con un código de salida que siempre es el número 137).
- El **ResourceQuota** es el presupuesto total de toda la sucursal (agua, electricidad, cantidad de bandejas), sin importar cuántas mesas haya. El **LimitRange** es la dosis estándar por defecto que se asigna cuando una mesa no pide una dosis específica.
- El **securityContext** con `runAsNonRoot` es exigirle al barista que trabaje sin la llave maestra del edificio, aunque la receta venga diseñada originalmente para un barista con todos los permisos.
- El **RBAC** (de *Role-Based Access Control*, control de acceso basado en roles) es el carnet de empleado: define exactamente qué puede consultar o modificar cada carnet. Preguntarle a Kubernetes "¿este carnet puede hacer esto?" (`kubectl auth can-i`) es como pedirle al guardia que revise el carnet antes de intentar algo, sin tener que intentarlo de verdad primero.

Los 4 misterios de esta semana:

**Misterio 1 — el termómetro que mide en el lugar equivocado.** El contenedor entra en reinicios seguidos (sube el contador de `RESTARTS`) aunque el proceso de adentro nunca falla por sí mismo. El termómetro de "¿sigue caliente?" está midiendo en una ventanilla que no responde bien, así que cree que la máquina murió y la reinicia, una y otra vez, sin necesidad.

**Misterio 2 — la taza que se desborda.** El contenedor muere con el código 137 (`OOMKilled`). El proceso de adentro necesita más agua y electricidad de la que el dosificador le permitió usar, así que, apenas la pide, la mesa se apaga de golpe para proteger al resto del local.

**Misterio 3 — el barista al que le quitan la llave maestra, pero no sabe trabajar sin ella.** El Pod nunca llega a arrancar (`CreateContainerConfigError`, de nuevo, pero por otra causa): se le exige trabajar sin privilegios de gerente, pero la receta con la que viene esa bolsa de café solo sabe arrancar como el gerente general, así que se bloquea antes de empezar, en vez de arrancar y fallar después.

**Misterio 4 — el carnet que no abre la puerta correcta.** Un carnet de auditoría no logra ver la lista de bandejas, aunque debería poder. El carnet está bien asignado a la persona correcta; lo que está mal es qué puertas abre ese carnet en particular: tenía permiso para otra cosa distinta a la que realmente necesitaba.

---

## 8. Semana 06: el kit de franquicia (Helm)

Esta es la última semana del curso y cierra la historia completa.

Hasta ahora, cada vez que se quería abrir una sucursal nueva de KubeCafé, había que escribir a mano todos los papeles: el Pod, el Deployment, el Service... **Helm** es un **kit de franquicia**: un plano maestro parametrizado que permite inaugurar una sucursal completa de KubeCafé con un solo comando, cambiando solo los detalles que varían de una ciudad a otra (cuántas réplicas, qué puerto, qué imagen).

- El `Chart.yaml` junto con la carpeta `templates/` son los **planos arquitectónicos** fijos del local: qué Deployment, qué Service, qué variables acepta.
- El `values.yaml` es la **hoja de personalización por ciudad**: en una ciudad grande puede decir "5 réplicas", en una pequeña "2 réplicas", sin tocar los planos.
- `helm install` es **inaugurar la sucursal**: con un solo comando se levantan mesas, meseros, bodega y seguridad, todo como ya estaba definido en el plano.
- Cada vez que se usa `helm upgrade` para remodelar algo, queda anotado como una nueva página en la **bitácora de remodelaciones** (`helm history`), y `helm rollback` permite **volver exactamente al plano de una remodelación anterior** en segundos si la nueva salió mal.
- `helm test` es una **inspección de control de calidad antes de abrir al público**: un cliente de prueba (un Pod que solo existe para eso) verifica que el mesero responde bien antes de dejar entrar clientes de verdad.

Los 6 misterios que esperan en esta semana (4 planos para reparar, y 2 retos donde hay que operar un kit de franquicia de verdad, no solo arreglar el papel):

**Misterio 1 — el plano con los datos mal llenados.** `helm lint` (una revisión del plano antes de usarlo) rechaza el Chart antes de siquiera intentar construir nada, por algo mal escrito en sus datos básicos.

**Misterio 2 — la hoja de personalización con un nombre que no calza.** Al renderizar el plano final, un campo que debería traer un dato importante sale vacío, sin ningún error que avise. El nombre que usa el plano para buscar ese dato en la hoja de personalización no es exactamente el mismo nombre que la hoja usa para guardarlo.

**Misterio 3 — el bloque que queda mal alineado.** Un bloque completo de configuración se inyecta desde la hoja de personalización hacia el plano final, pero sin reacomodar correctamente su sangría (su alineación) al nivel donde debía quedar, así que el papel final sale ilegible o inválido.

**Misterio 4 — la sucursal que se inaugura pero nadie encuentra al mesero.** Después de instalar la franquicia completa, el mesero no tiene a quién atender, o la conexión falla, por la misma familia de problema que ya apareció en la semana 03: algo entre el plano del mesero y el plano del barista no coincide.

**Misterio 5 — la inspección de calidad que siempre reprueba (interactivo).** El cliente de prueba que debía confirmar que todo está bien antes de abrir, se conecta al lugar equivocado y la inspección sale reprobada.

**Misterio 6 — la remodelación que sale mal de verdad (interactivo).** Después de una actualización real de la franquicia, los baristas nuevos no logran encontrar su bolsa de café (otra vez, la imagen no existe), y hay que usar la bitácora de remodelaciones para decidir y ejecutar, de verdad, la vuelta a la versión anterior que sí funcionaba.

---

## 9. Cómo probamos las cosas como buenos detectives de calidad

Resolver un misterio no es solo "encontrar algo que parece arreglarlo". Un buen detective de calidad (en inglés, *QA*, de *Quality Assurance*) necesita estar seguro de tres cosas distintas, no solo una.

Imagina que estás probando una alarma contra incendios. No basta con que la alarma "exista". Hay que comprobar tres cosas:

1. **Prueba negativa:** si hay humo de verdad, ¿la alarma sin arreglar realmente no suena, o suena mal? Si la alarma rota ya suena bien por accidente, entonces tu prueba no sirve para nada: no está detectando el problema real.
2. **Prueba positiva:** una vez arreglas la alarma, con humo de verdad, ¿ahora sí suena como debe?
3. **Prueba mutante:** a propósito, le vuelves a cortar un cable a la alarma ya arreglada. ¿Tu prueba se da cuenta de que algo volvió a romperse? Si no se da cuenta, significa que la prueba en realidad no estaba vigilando lo que creías que vigilaba.

A esa tercera prueba se le llama **mutante** porque se introduce un pequeño cambio (una "mutación") a propósito, para ver si la prueba lo detecta. Es, literalmente, **probar al que prueba**: no confiar en que una prueba sirve solo porque existe, sino comprobar que de verdad distingue entre lo que funciona y lo que no.

En este proyecto, cada uno de los retos rotos del curso se probó exactamente así, tres veces: primero se confirmó que el archivo original de verdad fallaba (si no fallaba, la prueba estaría mal hecha); después se confirmó que la solución corregida sí pasaba; y por último se volvió a dañar a propósito una copia de la solución ya arreglada, para confirmar que la prueba se daba cuenta. Las pruebas no se fijaron solo en si el texto del archivo "se veía bien": se fijaron en el comportamiento real —si el contenedor seguía corriendo, si el barista de verdad no era el gerente general, si una página respondía con éxito al pedírsela, si la bandeja de verdad quedaba lista—. Cada corrida dejó su rastro guardado: registros con fecha, y una tabla que anota reto por reto qué se esperaba y qué pasó de verdad.

Esta manera tan cuidadosa de probar fue justo lo que permitió descubrir algo importante en el propio robot calificador del curso, que se cuenta a continuación.

---

## 10. Qué más hicimos (contado con orgullo, pero con honestidad)

Además de resolver los misterios semana por semana, se hicieron otras cuatro cosas, con la misma idea de siempre: **aprender haciendo, y dejar las cosas mejor que como las encontramos**.

### a) Encontramos fallos en el robot que reparte los puntos del curso, y le mandamos el arreglo

El curso tiene un robot (un programa) que revisa automáticamente los retos que entrega cada estudiante y decide si le da puntos (XP) o no. Se armó una colección de 37 casos de prueba distintos —algunos eran soluciones correctas escritas de otra forma, otros eran archivos que seguían rotos por dentro pero usaban justo las palabras que el robot anda buscando— y cada uno se confirmó de verdad, corriéndolo en Docker o en un clúster real de Kubernetes, para ver si lo que decía el robot coincidía con lo que pasaba en la realidad.

El resultado: **el robot se equivocaba en 26 de esos 37 casos**. En 22 casos le daba puntos completos a algo que en la práctica seguía roto (por ejemplo, aceptaba una carpeta copiada tal cual, sin ningún arreglo, porque el texto de las instrucciones ya contenía las palabras correctas). En 4 casos, al revés: rechazaba una solución que en realidad sí funcionaba, solo porque estaba escrita de una forma un poco distinta a la que el robot esperaba.

En vez de guardarse el hallazgo, se armó un reporte completo (con la causa de cada error y la corrección propuesta) y se mandó al curso de forma pública y ordenada: un reporte explicando el problema, y una propuesta de arreglo lista para revisar. La idea no era señalar a nadie, sino dejar el robot calificador funcionando mejor para todos los que vinieran después.

### b) Revisamos la seguridad de la automatización del curso

Además del robot que da puntos, el curso tiene otras partes automáticas que corren solas (por ejemplo, para darle la bienvenida a cada entrega nueva). Se revisó con cuidado qué tan seguras eran esas partes automáticas, y encontramos y reportamos en privado unos detalles de seguridad, con respeto, directamente a quienes organizan el curso, para que ellos decidieran qué hacer con esa información antes de que se hiciera pública.

### c) Hicimos figuras en 3D que se pueden recorrer, para entender todo mejor

Para explicar todo este recorrido de forma visual, se construyeron dos figuras en 3D que se pueden explorar con el mouse, como si fueran maquetas de museo:

- Una llamada **"De Docker a Kubernetes"**, con 8 estaciones, una por cada etapa del camino completo: desde que se construye la bolsa sellada hasta que un cliente de verdad recibe su café exitosamente.
- Otra llamada **"Diagnóstico de fallos en Kubernetes"**, con 7 estaciones, una por cada tipo de problema real que apareció en los misterios de las semanas 00 a 05 (la bolsa que no se encuentra, la bandeja que se cae en bucle, la que espera para siempre, la que no termina de armarse, el mesero sin a quién atender, la taza que se desborda, y el termómetro o el carnet mal puestos).

Cada estación de esas figuras muestra, al pasar el puntero, una ficha con la explicación y de dónde viene cada dato, para no inventar nada.

### d) Montamos dos laboratorios para avanzar en paralelo

Para poder trabajar en más de una semana del curso al mismo tiempo, sin que una interfiriera con la otra, se armaron **dos clústeres** de Kubernetes de prueba, funcionando por separado en la misma máquina de trabajo. Así se pudo, por ejemplo, seguir probando una semana en un laboratorio mientras se avanzaba en otra semana distinta en el segundo laboratorio, sin pisarse los pasos ni mezclar resultados.

---

## 11. De cero a capitán: el cierre

El curso tiene un sistema de rangos que va subiendo a medida que se completan semanas, desde apenas registrarse hasta terminar casi todo el camino. El nombre del curso —"de cero a capitán"— cuenta exactamente eso: nadie empieza sabiendo manejar una cadena entera de cafeterías; se empieza por entender una sola bolsa sellada de café, y semana tras semana se va aprendiendo a manejar más responsabilidad, hasta poder sostener una cadena completa funcionando sola, sin que nadie tenga que estar empujándola a mano todo el tiempo.

Lo que aprendió Cristian en este camino no fue solo "cómo se usa Kubernetes". Fue, sobre todo, una forma de trabajar: nunca dar por bueno algo solo porque "parece" que funciona; comprobarlo de tres maneras distintas; dejar un rastro claro de cada prueba para que cualquiera pueda revisarla después; y, cuando se encuentra un error en una herramienta que usan muchas personas más —como el robot que reparte los puntos del curso—, no quedarse callado: reportarlo con respeto y con una solución a la mano, para dejar las cosas un poco mejor de como se encontraron.

Esa es, al final, la misma idea de un buen detective de calidad en cualquier trabajo: no se trata de desconfiar de todo por desconfiar, se trata de comprobar las cosas con cuidado, porque ahí es donde de verdad se aprende cómo funcionan.
