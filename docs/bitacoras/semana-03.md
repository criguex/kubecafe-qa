# Borrador de bitácora — Semana 03 (Services, CoreDNS y Gateway API)

**Aprendizaje:** aprendí que un `Service` puede crearse sin ningún error y aun así no enrutar
nada, por tres motivos independientes que dan el mismo síntoma superficial ("no conecta") pero
piden diagnósticos distintos: selector sin coincidencia (`Endpoints: <none>`), `targetPort`
distinto del puerto real del contenedor (Endpoints con el puerto equivocado, connection refused),
y un `nodePort` fuera del rango permitido (el API Server rechaza el objeto completo antes de
crear nada). También aprendí que en Gateway API el `HTTPRoute` tiene dos condiciones separadas en
`status.parents[].conditions` (`Accepted` para el Gateway padre y `ResolvedRefs` para el backend)
y que, si el `parentRef` no resuelve, el `status.parents` queda vacío en lugar de mostrar
`Accepted: False`.

**Lo más retador / qué error diagnosticó:** el reto 04 (HTTPRoute roto). Lo más difícil no fue
encontrar el fallo (el comentario del archivo ya lo decía), sino decidir cómo PROBARLO de verdad:
un `curl` contra el Gateway devuelve `404` tanto cuando la ruta nunca se enlaza (cuerpo vacío de
Envoy) como cuando sí se enlaza pero el backend no tiene ese path (cuerpo real de error de
nginx), así que el código HTTP solo no basta como aserción. Tuve que usar
`kubectl get httproute -o jsonpath='{.status.parents}'` como la señal confiable: vacío cuando el
`parentRef` no existe, poblado con `Accepted=True`/`ResolvedRefs=True` cuando sí. De paso
encontré que el validador automático del curso para ese reto se puede engañar: aprueba un
`parentRef` a un Gateway inexistente si su nombre solo CONTIENE la palabra "kubecafe-gateway",
sin comprobar que sea el nombre exacto.

**Comandos practicados:** `kubectl get endpoints`, `kubectl get endpointslices`,
`kubectl describe svc`, `kubectl get pods --show-labels`, `kubectl apply --dry-run=server`,
`kubectl get gateway`, `kubectl describe httproute`, `kubectl get httproute -o jsonpath`, y
`curl` desde un Pod cliente dentro del clúster para distinguir `Connection refused` (código
`000`) de un `200`/`404` reales.

**Cómo lo aplicaría en mi trabajo de QA:** en una revisión de manifiestos de Kubernetes (o de un
PR de Helm/Gateway API) no me conformo con que `kubectl apply` no truene; reviso Endpoints,
`status.conditions` de Services/HTTPRoute/Ingress, y pruebo conectividad real desde un Pod
cliente, no solo desde mi máquina. Para los retos sin backend real detrás del selector (como el
03), construyo yo mismo un backend de prueba mínimo para no dejar la aserción "en el aire". Y
cuando escribo un validador automático de este estilo (regex sobre texto), reviso si puede
aprobar una variante "casi igual pero rota" del fallo, como encontré aquí.

**Dudas:** ¿este clúster de práctica debería tener configurado un `CiliumLoadBalancerIPPool` para
poder probar la `EXTERNAL-IP` real de un Gateway/LoadBalancer, o es intencional dejarlo sin IP
externa en este taller y probar solo contra la ClusterIP del Service de Envoy?
