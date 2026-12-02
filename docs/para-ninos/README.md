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

Las siguientes semanas se agregan aquí a medida que se resuelven sus retos.
