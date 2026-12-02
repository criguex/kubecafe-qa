# Borrador de bitácora - Semana 02 (Deployments, réplicas y autorreparación)

Borrador para revisar y enviar por el formulario del curso. Primera persona, sin emojis.

**Aprendizaje (1-2 frases):** un Deployment es un contrato de estado deseado, no una orden de una sola vez. Si la etiqueta del `template` no coincide con el `selector.matchLabels`, el Deployment no reconoce sus propios Pods; y si la estrategia o la indentación están mal, el API server rechaza el objeto antes de que exista cualquier réplica.

**Lo más retador / qué error diagnostiqué:** el reto 2 (imagen caída y rollback). La imagen `nginx:version-fantasma-prod-999` no existe, así que el rollout se atasca en `ImagePullBackOff`. Lo interesante es que, con `maxUnavailable` bien puesto, las réplicas sanas siguen sirviendo mientras el rollout nuevo no avanza: el Deployment no tumba lo que funciona para meter lo que falla. Lo verifiqué viendo que las réplicas disponibles se mantenían y luego confirmando que la versión corregida llega a 3/3.

**Comandos que practiqué:** `kubectl rollout status deploy/<nombre>` para esperar a que un despliegue termine, `kubectl rollout history` y `kubectl rollout undo` para el flujo de rollback, `kubectl get deploy -o jsonpath='{.status.availableReplicas}'` para medir réplicas disponibles de forma repetible, y `kubectl apply --dry-run=server` para ver el error de estructura del reto de indentación sin tocar el clúster.

**Cómo lo aplicaría en mi trabajo de QA:** el rollback es justo el tipo de comportamiento que hay que probar explícitamente: no basta con que la versión buena despliegue, hay que forzar una mala y comprobar que el sistema no se cae y que se puede revertir. Lo dejé como prueba: desplegar la buena, actualizar a la rota, verificar que el servicio sigue en pie, deshacer.

**Dudas o temas para revisar en clase:** confirmar en vivo el detalle de `maxSurge`/`maxUnavailable` durante un rollout atascado (lo verifiqué tras un incidente de infraestructura en mi clúster, quiero repetirlo con calma).
