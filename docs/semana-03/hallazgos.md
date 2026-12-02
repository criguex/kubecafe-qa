# Hallazgos — Semana 03 (Services, CoreDNS y Gateway API) — criguex

Corridas de referencia: `evidencias/semana-03/20261202-140612/` y `evidencias/semana-03/20261202-141345/`
(mismo resultado en las dos corridas consecutivas: 14/14 PASA).

## Reto 01 — `01-service-selector-roto.yaml`

- **Síntoma:** `kubectl get endpoints barra-svc` muestra `ENDPOINTS: <none>` aunque el Deployment
  tiene 2/2 Pods `Running`.
- **Diagnóstico:** `kubectl describe svc barra-svc` → `Selector: app=barra-equivocada`.
  `kubectl get pods --show-labels` → los Pods reales tienen `app=kubecafe-barra`. El selector del
  Service nunca coincide con ninguna etiqueta de Pod.
- **Causa raíz:** el selector del `Service` quedó escrito como `barra-equivocada` en vez de
  `kubecafe-barra` (la etiqueta real del `Deployment`/Pod).
- **Arreglo:** cambiar `spec.selector.app` del Service a `kubecafe-barra`.
- **Lección:** un `Service` de Kubernetes no valida en ningún momento que su selector
  "tenga sentido": el objeto se crea sin error aunque apunte a cero Pods. La única forma de
  confirmarlo es revisar `Endpoints`/`EndpointSlices`, nunca basta con que `kubectl apply` no
  truene.
- **Equivalente en producción:** un typo en un `selector` (o una etiqueta que cambia en un
  refactor de Deployment sin actualizar el Service) deja un microservicio sin tráfico de forma
  silenciosa: no hay error, no hay evento, solo timeouts aguas arriba. Es el primer sospechoso
  cuando "el pod está `Running` pero nadie le llega".

## Reto 02 — `02-service-targetport-incorrecto.yaml`

- **Síntoma:** el Service SÍ tiene Endpoints, pero `curl http://caja-svc` falla con
  `Connection refused` (código `000` en el arnés, `exit 7` de curl).
- **Diagnóstico:** `kubectl describe svc caja-svc` → `TargetPort: 9090/TCP`.
  `kubectl get deploy kubecafe-caja -o jsonpath='{...containerPort}'` → el contenedor expone el
  `80`. `kubectl get endpoints caja-svc` muestra la IP del Pod seguida de `:9090`.
- **Causa raíz:** `targetPort: 9090` no coincide con el `containerPort: 80` real de nginx.
- **Arreglo:** cambiar `targetPort` a `80`.
- **Lección:** "Endpoints no vacíos" NO es prueba de que el Service funcione; hay que revisar
  también el puerto de esos Endpoints contra el puerto real del contenedor. Son dos fallas
  distintas con el mismo síntoma superficial ("no conecta") pero diagnósticos diferentes
  (reto 01: sin Endpoints; reto 02: Endpoints con el puerto equivocado).
- **Equivalente en producción:** cuando alguien cambia el puerto de escucha de la app
  (por ejemplo al migrar de un framework a otro, o al endurecer una imagen) y se olvida de
  actualizar el `targetPort` del Service, el resultado es exactamente este: Endpoints "sanos"
  pero `Connection refused` en todos los clientes.

## Reto 03 — `03-nodeport-fuera-de-rango.yaml`

- **Síntoma:** `kubectl apply` rechaza el Service completo con el mensaje
  `provided port is not in the valid range. The range of valid ports is 30000-32767`; el objeto
  nunca llega a crearse (`kubectl get svc vitrina-svc` → `NotFound`).
- **Diagnóstico:** el mensaje de error del propio API Server ya da la causa raíz.
- **Causa raíz:** `nodePort: 8080` está fuera del rango permitido por defecto
  (`30000-32767`).
- **Arreglo:** cambiar `nodePort` a `30090` (dentro del rango).
- **Lección:** a diferencia de los retos 01 y 02 (que se crean pero se comportan mal), este es
  un fallo de validación de esquema: el API Server rechaza el objeto *antes* de crear nada.
  Es la clase de error "barato" de encontrar (sale en el primer `apply`) pero bloquea todo el
  despliegue si no se corrige.
- **Equivalente en producción:** un pipeline de IaC/Helm con un `nodePort` hardcodeado que choca
  con el rango del clúster (o que un admin cambió el rango por política) tumba el `apply` completo
  de ese Service en CI/CD, aunque el resto del manifiesto esté perfecto.

## Reto 04 — `04-httproute-parentref-roto.yaml`

- **Síntoma:** la ruta `kubecafe-api-route` no enruta tráfico; `kubectl get httproute
  kubecafe-api-route -o jsonpath='{.status.parents}'` devuelve **vacío** (ninguna entrada), no
  solo `Accepted: False`.
- **Diagnóstico:** `kubectl get gateway -A` muestra que el único Gateway real es
  `kubecafe-gateway`; `gateway-fantasma` no existe en ningún namespace. Por separado,
  `kubectl get svc cocina-svc -o jsonpath='{.spec.ports[0].port}'` muestra que el Service expone
  el puerto `80`, no el `8080` que usa el `backendRef`.
- **Causa raíz:** dos fallos independientes en el mismo archivo: `parentRefs.name` apunta a un
  Gateway inexistente, y `backendRefs[0].port` apunta a un puerto que el Service no tiene.
- **Arreglo:** `parentRefs.name` → `kubecafe-gateway`; `backendRefs[0].port` → `80`.
- **Lección:** Gateway API separa dos condiciones independientes en `status.parents[].conditions`:
  `Accepted` (¿el `parentRef` resuelve a un Gateway/listener real?) y `ResolvedRefs` (¿el
  `backendRef` resuelve a un Service/puerto real?). Cuando el `parentRef` no resuelve, el
  HTTPRoute ni siquiera aparece en `status.parents` de ningún Gateway: no hay "a medias". Un
  `curl` al Gateway no es una prueba confiable por sí sola en este caso: Envoy devuelve `404`
  tanto si no hay ninguna ruta adjunta (cuerpo vacío) como si la ruta sí llega al backend pero el
  backend no tiene ese path (cuerpo con la página de error real de nginx). La señal confiable es
  el objeto `status.parents` de la API, no el código HTTP crudo.
- **Equivalente en producción:** un Ingress/Gateway/VirtualService que referencia un recurso
  padre o un backend con el nombre equivocado (típico en un refactor o una migración
  Ingress→Gateway API) produce exactamente este tipo de "404 silencioso": el backend está sano,
  el Gateway está sano, pero la ruta entre ambos nunca se armó. Revisar `status.conditions` del
  recurso de ruteo es más confiable que solo probar con `curl`.
- **Nota de entorno (no es un defecto del curso):** este clúster Kind no tiene ningún
  `CiliumLoadBalancerIPPool` configurado (`kubectl get ciliumloadbalancerippool -A` → vacío),
  aunque el Gateway de Cilium crea un Service `LoadBalancer` para su Envoy embebido. Por eso el
  Gateway queda con `Programmed: False` / `AddressNotAssigned` indefinidamente: nunca obtiene una
  `EXTERNAL-IP`. Esto NO bloqueó la prueba de la condición de negocio real (el enlace
  HTTPRoute↔Gateway↔Service), porque la verificación en vivo se hizo contra la `ClusterIP` del
  Service `cilium-gateway-kubecafe-gateway` (que Cilium sí crea igual), accesible desde dentro del
  clúster. Si en el futuro un reto de esta semana necesita probar la `EXTERNAL-IP` real o el
  anuncio L2, haría falta crear primero un `CiliumLoadBalancerIPPool` (y una
  `CiliumL2AnnouncementPolicy`) en el clúster.
