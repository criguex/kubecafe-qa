# Glosario

Las palabras que aparecen en los retos del curso, dichas en simple, con su equivalente en KubeCafé y el reto donde se ven. Para la historia completa contada a un niño, ver [Kubernetes explicado para niños](para-ninos/README.md).

## Docker (semana 00)

| Palabra | Qué es, en simple | En KubeCafé | Dónde se ve |
|---|---|---|---|
| Imagen | Un paquete cerrado con la app y todo lo que necesita para correr. No cambia. | La bolsa de café sellada | Toda la [semana 00](guias/semana-00-docker.md) |
| Contenedor | Una imagen corriendo. Se puede crear, parar y borrar. | La taza servida | Toda la semana 00 |
| `Dockerfile` | La receta para armar la imagen, paso por paso. | La receta escrita de la bolsa | Reto 01 |
| Proceso principal (PID 1) | El primer programa que arranca el contenedor. Si termina, el contenedor se apaga. | El que atiende la taza: si se va, la taza se enfría | Reto 01: `nginx` se iba a segundo plano y el contenedor moría (`daemon off;` lo arregla) |
| Variable de entorno | Un dato que el programa lee al arrancar, como una clave o un puerto. | El ingrediente que la receta pide | Reto 02: faltaba `APP_SECRET_TOKEN` |
| `root` | El usuario con permiso para todo. Un contenedor no debería correr así. | La llave de todo el edificio | Reto 03: `id -u` devolvía `0` |
| `.dockerignore` | La lista de archivos que no deben entrar a la imagen. | Lo que nunca se empaca | Reto 04: el `.env` con secretos quedaba adentro |
| `127.0.0.1` y `0.0.0.0` | Dónde escucha el programa. `127.0.0.1` solo atiende desde adentro del contenedor; `0.0.0.0` atiende lo que llega de afuera. | La ventanilla de la cocina contra la ventanilla del mostrador | Reto 05: con `127.0.0.1` el `curl` daba `000` |

## Kubernetes (semanas 01 a 06)

| Palabra | Qué es, en simple | En KubeCafé | Dónde se ve |
|---|---|---|---|
| Pod | Uno o más contenedores que Kubernetes trata como una unidad. | Una mesa con su taza | [Semana 01](guias/semana-01-pods.md) |
| `CrashLoopBackOff` | El contenedor arranca, se cae, Kubernetes lo reinicia y vuelve a caer, cada vez esperando más. | La taza que se cae una y otra vez | Semana 01, reto 02 |
| `Pending` | El Pod no encuentra un nodo donde quepa. | No hay mesa libre con lo que pide el pedido | Semana 01, reto 03 |
| `kubectl` | El programa con el que se le habla a Kubernetes. | El teléfono de la gerencia | Todas las semanas |
| Deployment | Le dice a Kubernetes cuántas copias de un Pod quieres y cómo cambiarlas sin apagar el servicio. | El supervisor que mantiene N tazas listas | [Semana 02](guias/semana-02-deployments.md) |
| Rollback | Volver a la versión anterior que sí funcionaba. | Deshacer el cambio de receta | Semana 02, reto 02; semana 06, reto 06 |
| Label y selector | Etiquetas en los Pods y la regla que las busca. Si no coinciden, nada se conecta. | El nombre en la mesa y el mesero que lo busca | Semana 02, reto 01; semana 03, reto 01 |
| Service | Una dirección fija que reparte el tráfico entre los Pods que cumplan su selector. | El mesero que lleva clientes a las tazas listas | [Semana 03](guias/semana-03-services.md) |
| Endpoints | La lista de Pods a los que un Service puede mandar tráfico. Vacía significa que nadie atiende. | Las mesas que el mesero tiene anotadas | Semana 03, reto 01 |
| `targetPort` | El puerto del contenedor al que el Service envía el tráfico. | La ventanilla exacta de la cocina | Semana 03, reto 02; semana 06, reto 04 |
| `NodePort` | Un puerto del nodo abierto hacia afuera. Solo vale entre 30000 y 32767. | Una puerta a la calle con número permitido | Semana 03, reto 03 |
| Gateway API, `HTTPRoute` | Reglas para que el tráfico de afuera llegue al Service correcto. | El letrero de la entrada que dice a qué barra ir | Semana 03, reto 04 |
| ConfigMap | Datos de configuración que el Pod lee, a la vista. | La carta del día | [Semana 04](guias/semana-04-configuracion-almacenamiento.md) |
| Secret | Datos sensibles para el Pod. Van en base64, que **no** es cifrado: cualquiera con acceso los puede leer. | La receta secreta en un sobre, no en una caja fuerte | Semana 04, reto 02 |
| PVC y StorageClass | El pedido de un disco y el tipo de disco que lo atiende. Sin StorageClass que exista, el pedido queda en `Pending`. | Pedir una alacena a la bodega correcta | Semana 04, reto 03 |
| Probe (liveness) | Una pregunta periódica de Kubernetes al contenedor: "¿sigues vivo?". Si falla, lo reinicia. | El que toma la temperatura de la taza | [Semana 05](guias/semana-05-operacion-seguridad.md), reto 01 |
| `OOMKilled` | El contenedor usó más memoria de la permitida y el sistema lo mató. | La taza se rebosó y se botó | Semana 05, reto 02 |
| `securityContext` | Las reglas de seguridad del contenedor, como no correr como `root`. | Quién puede tocar qué en la cocina | Semana 05, reto 03 |
| RBAC | Quién puede hacer qué dentro del clúster. | Los permisos de cada empleado | Semana 05, reto 04 |
| Helm chart | Un paquete con plantillas de Kubernetes y valores para llenarlas. | El kit de franquicia | [Semana 06](guias/semana-06-helm.md) |
| `values.yaml` y `nindent` | Los valores del chart y la función que indenta un bloque al meterlo en la plantilla. Un nombre mal escrito deja el valor vacío. | La hoja de personalización por ciudad | Semana 06, retos 02 y 03 |
| Kind | Kubernetes corriendo dentro de contenedores, para practicar en un solo computador. | Una cafetería de juguete idéntica a la real | El laboratorio de todo el curso |

## Las palabras de QA de este repo

| Palabra | Qué es, en simple |
|---|---|
| Prueba negativa | Correr la prueba contra el archivo roto del curso. Tiene que fallar; si pasa, la prueba no ve el defecto. |
| Prueba positiva | Correr la misma prueba contra el arreglo. Tiene que pasar. |
| Prueba mutante | Volver a meter el defecto en el arreglo y correr la prueba otra vez. Tiene que fallar; si pasa, la prueba está ciega. |
| Oráculo | Lo que decide si algo está bien mirando lo que pasa de verdad: el contenedor corriendo, `id -u`, `curl`, `kubectl get`. No el texto del archivo. |
| Validador del bot | El programa del curso que revisa los retos de cada estudiante y reparte XP. Revisa con búsquedas de texto. |
| Falso positivo | El validador aprueba algo que sigue roto. |
| Falso negativo | El validador rechaza un arreglo que sí funciona. |
| Evidencia | El log y la fila de `resultados.json` que deja cada caso, con fecha y comando. |
| Gherkin, pytest-bdd | Pruebas escritas como frases (`Dado`, `Cuando`, `Entonces`) que pytest ejecuta. |
| Screenplay | Una forma de ordenar el código de prueba: un actor con habilidades (usar Docker) hace tareas (construir, correr) y responde preguntas (¿qué `id -u` da?). |
