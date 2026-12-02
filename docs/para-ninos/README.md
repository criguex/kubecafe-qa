# Kubernetes explicado para niños

Cada semana del curso, contada como si le explicáramos a un niño de 10 años cómo funciona una cafetería muy grande. Es la misma analogía del curso (KubeCafé), pero sin palabras técnicas. Al final de cada parte está la palabra de verdad, para que el que quiera pueda ir más allá.

![Recorrido de la línea de Docker a Kubernetes](../gifs/recorrido-general.gif)

## Semana 00: la bolsa de café sellada (Docker)

Imagina que haces el mejor café del mundo en tu casa. Tu amigo lo prueba en la suya y le queda horrible: su agua es distinta, su olla es distinta, se le olvidó un paso.

Entonces se te ocurre algo: meter en una **bolsa sellada** el café ya molido, la receta, la cucharita exacta y hasta el agua. Así, donde sea que abran esa bolsa, el café sale idéntico.

- La **receta escrita** de cómo armar la bolsa es el `Dockerfile`.
- La **bolsa sellada** es la imagen. Nadie la puede cambiar; si quieres otra receta, haces otra bolsa.
- La **taza servida**, ya caliente, es el contenedor.

Los 5 retos de esta semana eran bolsas mal armadas:

1. **La taza que se enfría sola:** el que servía el café se iba a hacer otra cosa y la taza quedaba sola. Le dijimos que se quedara al frente de la taza. (`daemon off;`: el proceso principal no puede irse a segundo plano.)
2. **La receta sin el ingrediente secreto:** la receta pedía un ingrediente que nadie había puesto en la bolsa. Lo agregamos. (Variable de entorno que faltaba.)
3. **El barista con la llave de todo el edificio:** el que servía tenía la llave maestra del local, y si se equivocaba podía dañar todo. Le dimos solo la llave de su mesa. (Correr como usuario sin privilegios, no como root.)
4. **La bolsa con la libreta de contraseñas adentro:** al empacar se metió sin querer una libreta con secretos. Hicimos una lista de lo que NUNCA se empaca. (`.dockerignore`.)
5. **La ventanilla equivocada:** el café se entregaba por una ventanilla de atrás que daba a la cocina, y los clientes esperaban en la de adelante. Abrimos la ventanilla correcta. (Escuchar en `0.0.0.0` y en el puerto correcto.)

**Cómo sabemos que quedó bien (la parte de QA):** con cada bolsa hicimos tres pruebas. Primero, que la bolsa mala de verdad sale mala, porque si la prueba no detecta el error no sirve para nada. Después, que la bolsa arreglada sale bien. Y al final, que si a propósito volvemos a dañar la bolsa arreglada, la prueba lo vuelve a notar. Ese último truco se llama **prueba mutante**: probar al que prueba.

## De una taza a una cadena de cafeterías (Kubernetes)

Una bolsa de café sirve una taza. Pero ¿y si llegan mil clientes? ¿Y si se cae una taza? ¿Y si se va la luz en una mesa?

Kubernetes es **la gerencia de una cadena de cafeterías**. Tú no le dices "sirve esta taza en esa mesa". Le dices **lo que quieres**: "quiero siempre 3 tazas de este café listas". La gerencia se encarga del resto, todo el tiempo:

- **La caja** (`kube-apiserver`) recibe todos los pedidos y revisa que estén bien escritos.
- **El libro de cuentas** (`etcd`) anota lo que se pidió, para no olvidarlo nunca.
- **El que reparte las mesas** (`kube-scheduler`) mira qué mesa tiene espacio y agua, y ahí pone la taza.
- **El barista de cada mesa** (`kubelet`) prepara la taza y le toma la temperatura todo el tiempo.
- **El supervisor** (`controller`) cuenta las tazas: si una se cae, manda a servir otra de inmediato.
- **El mesero** (`Service`) lleva a los clientes a las tazas que están listas, aunque las tazas cambien.

![Flujo completo con los puntos de control de QA](../gifs/flujo-completo-qa.gif)

## Semana 01: la bandeja y la oficina de gerencia (Pods y arquitectura)

Ya tienes la bolsa de café sellada. Pero en una cafetería de verdad nunca se sirve una taza sola, suelta en el aire: toda taza va sobre una bandeja, a veces con un vasito de agua al lado. Esa bandeja es lo mínimo que se lleva a la mesa (el Pod).

Para servir bandejas en grande hacen falta mesas de trabajo con agua y cafeteras (las mesas de barismo, o nodos) y una oficina de gerencia que organiza todo sin preparar café ella misma:

- La caja, donde se anotan todos los pedidos (el API server).
- El libro de cuentas, donde queda registrado cada pedido para no olvidarlo nunca (etcd).
- El despachador, que mira qué mesa tiene agua y cafetera libres y manda ahí la bandeja (el scheduler).
- El barista de cada mesa, que recibe la orden de gerencia, prepara la bandeja y la vigila todo el tiempo para que no se enfríe (el kubelet).

Los 4 retos de esta semana eran bandejas con problemas:

1. **La bandeja con la etiqueta de una bolsa de café que no existe:** el barista fue a la bodega a buscar esa bolsa exacta y no la encontró, o la etiqueta venía mal escrita. (`ImagePullBackOff`: la imagen no se pudo descargar.)
2. **La bandeja que se cae una y otra vez apenas el barista la suelta:** algo en la orden hace que el café se derrame siempre, así que el barista la vuelve a servir, se cae de nuevo, y así sin parar. (`CrashLoopBackOff`: el contenedor arranca y se cae en bucle.)
3. **La bandeja que pide 64 cafeteras y nunca hay una mesa tan grande:** el despachador revisa todas las mesas, ninguna tiene esa capacidad, y deja el pedido esperando para siempre. (`Pending`: el scheduler no encuentra un nodo con recursos suficientes.)
4. **La orden escrita con errores de ortografía:** la caja ni siquiera acepta el papel porque trae palabras que no existen en el formulario oficial. (YAML inválido: el API server rechaza el manifiesto antes de crear nada.)

## Semana 02: el supervisor de barra (Deployments)

Una bandeja sola es frágil: si el barista se resbala o se va a almorzar, nadie atiende. Por eso se contrata a un supervisor de barra que camina entre las mesas contando baristas: si la orden pide que siempre haya 3 trabajando y uno falta, repone otro de inmediato sin que el cliente se entere. (ReplicaSet y autorreparación o *self-healing*: el controlador compara lo que se pidió contra lo que hay de verdad.)

Ese mismo supervisor sabe cambiar la receta del café sin cerrar la tienda: va reemplazando baristas uno por uno con la receta nueva, mientras los demás siguen atendiendo. (Rolling update: actualización progresiva sin caídas.) Y si la receta nueva sale mala, se devuelve a la receta anterior en segundos. (Rollback: `kubectl rollout undo`.)

Los 4 retos de esta semana eran órdenes mal dadas al supervisor:

1. **El supervisor que no reconoce a sus propios baristas:** la lista de nombres que debía vigilar no coincidía con el nombre real que llevaban puestos los baristas, así que contaba cero y no sabía a quién cuidar. (Selector que no coincide con las etiquetas del Pod.)
2. **La receta que pide un ingrediente que no existe:** el supervisor manda a los baristas a buscar una bolsa de café que nunca llegó a la bodega, y ninguna mesa queda lista. (Imagen inexistente: `ImagePullBackOff` bloqueando el despliegue.)
3. **La instrucción de cambio mal escrita:** el papel que explica cómo reemplazar baristas uno por uno trae una palabra que no es ninguna de las dos formas válidas, y la caja lo rechaza antes de empezar. (Estrategia de rollout inválida.)
4. **La orden mal alineada:** el formulario tiene los renglones corridos, como si parte del pedido quedara metida dentro de otra parte por error, y la caja no logra leerlo. (Indentación rota en el YAML.)

## Semana 03: el mesero de barra fija y la puerta de entrada (Services y Gateway)

Los baristas cambian de mesa todo el tiempo: cada vez que uno se reemplaza, queda en un lugar distinto. Si mandaras a los clientes a buscar directamente al barista, los perderías. Por eso hay un mesero de barra fija: siempre está en el mismo lugar conocido y lleva el pedido a cualquier barista disponible y sano, aunque los baristas vayan cambiando. (Service: una dirección estable que apunta siempre a los Pods correctos.)

Para los clientes que vienen de la calle, además hay una puerta principal que los recibe y una recepcionista que los dirige a la barra correcta según lo que pidan. (Gateway: la puerta con sus puertos y certificados. HTTPRoute: la recepcionista que decide hacia dónde encaminar a cada cliente.)

Los 4 retos de esta semana eran problemas para llegar hasta el barista:

1. **El mesero que busca una barra con el nombre equivocado:** tiene anotado un nombre de mesa que ningún barista real lleva puesto, así que no encuentra a nadie a quien atender. (Selector del Service sin coincidencia: Endpoints vacío.)
2. **El mesero que toca la ventanilla equivocada:** llega a la mesa correcta, pero golpea una puertita que no es por donde el barista de verdad entrega el café. (`targetPort` que no coincide con el puerto real del contenedor.)
3. **La puerta con un número de local fuera del mapa de la ciudad:** alguien pidió abrir una ventanilla externa en una dirección que el mapa de la ciudad ni siquiera reconoce como válida. (`NodePort` fuera del rango permitido.)
4. **La recepcionista que manda a los clientes a una puerta que no existe:** da instrucciones hacia una entrada que nunca se construyó, así que nadie llega a ningún lado. (HTTPRoute con un `parentRef` roto hacia un Gateway inexistente.)

Las semanas 04 en adelante se agregan aquí a medida que se resuelven sus retos.

## Para verlo por dentro

Dos figuras en 3D que puedes recorrer con el mouse: [de Docker a Kubernetes](../3d/de-docker-a-kubernetes/de-docker-a-kubernetes.html) y [el diagnóstico de fallos](../3d/diagnostico-kubernetes/diagnostico-kubernetes.html).
