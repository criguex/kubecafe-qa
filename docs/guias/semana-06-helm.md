# Guía de estudio — Semana 06: Empaquetado con Helm

Fuentes: material oficial del curso (`semana-06-helm/README.md`, `semana-06-helm/2.reto-roto/README.md`, los 4 charts rotos de `2.reto-roto/01-chart-metadata-roto/` a `04-service-port-mismatch/` y los 2 retos interactivos `05-helm-hook-test-roto/` y `06-helm-cli-upgrade-rollback/`), la analogía KubeCafé (`recursos/de-un-tinto-a-kubernetes.md`). Esta semana todavía no tiene hallazgos ni matriz de trazabilidad propios en `docs/semana-06/`.

Grabaciones de las sesiones en vivo: canal de YouTube [@CloudNativeColombia](https://www.youtube.com/@CloudNativeColombia). No hay marcas de tiempo propias verificadas para esta semana; no se inventan.

## Conceptos clave

- **`Chart.yaml`:** metadatos del paquete. Para Helm v3, `apiVersion` debe ser `v2`, y tanto `version` (la del Chart) como `appVersion` deben seguir SemVer real; un `apiVersion: v1` o una `version` que no sea SemVer válido rompe `helm lint` y cualquier operación posterior sobre ese Chart.
- **`values.yaml`:** valores por defecto que los templates referencian con `{{ .Values.<clave> }}`. Un typo en el nombre de la clave entre el template y `values.yaml` **no** se detecta como error de sintaxis: el template simplemente renderiza ese campo vacío (`nil`) en lugar de fallar de forma explícita.
- **`templates/`:** archivos Go template que Helm combina con `values.yaml` y los objetos integrados (`.Release`, `.Chart`) para producir el YAML final que se manda al API server. `helm template` renderiza sin aplicar nada; `helm install`/`helm upgrade` sí aplican.
- **`toYaml` y `nindent`:** al inyectar un bloque completo (como `resources`) desde `values.yaml` con `{{ toYaml .Values.resources }}`, hace falta `| nindent <N>` para reindentar ese bloque multilínea al nivel correcto dentro del YAML final. Sin el `nindent` correcto, el YAML queda mal indentado y falla al renderizarse o al aplicarse.
- **Selector y puertos coherentes entre `Deployment` y `Service`:** que un `Service` tome `port`/`targetPort` y `selector` desde `values.yaml` no garantiza que ese selector coincida con las `labels` reales del `Deployment`, ni que el `targetPort` coincida con el `containerPort` real del contenedor. Helm no valida esa coherencia por ti; es responsabilidad de quien escribe el Chart.
- **`helm lint`:** valida sintaxis y buenas prácticas del Chart sin tocar el clúster.
- **`helm template`:** renderiza los manifiestos finales en pantalla (combinando `Chart.yaml` + `values.yaml` + `templates/`) sin crear nada.
- **`helm install` / `helm upgrade`:** instala o actualiza un *Release*; cada ejecución de `upgrade` crea una nueva revisión en el historial de ese Release.
- **`helm history` / `helm rollback`:** `history` lista las revisiones de un Release; `rollback <release> <revisión>` vuelve a aplicar exactamente los manifiestos de esa revisión anterior.
- **`helm test` (Chart Hooks):** un manifiesto con la anotación `helm.sh/hook: test` se ejecuta por separado con `helm test <release> --logs` después de instalar o actualizar, y debe terminar en `Phase: Succeeded` para considerarse una prueba pasada.

## Tabla de la analogía KubeCafé

| Concepto técnico | En KubeCafé | Función |
| :--- | :--- | :--- |
| Helm Chart | Kit de franquicia | Plano maestro parametrizado para inaugurar una sucursal completa de KubeCafé en un solo comando. |
| `Chart.yaml` + `templates/` | Planos arquitectónicos de la cafetería | Definen la estructura fija del local (qué `Deployment`, qué `Service`, qué variables acepta). |
| `values.yaml` | Hoja de personalización por ciudad | En Medellín `replicas: 5`, en una sucursal pequeña `replicas: 2`, sin tocar los planos. |
| `helm install` | Inaugurar la sucursal | Con un solo comando levantas mesas, meseros, bodega y seguridad ya definidos en el plano. |
| Release + `helm history` | Bitácora de remodelaciones del local | Cada `upgrade` queda anotado como una revisión; puedes ver toda la historia de cambios de esa sucursal. |
| `helm rollback` | Volver a la remodelación anterior | Si la última remodelación salió mal, vuelves al plano exacto de la revisión anterior en segundos. |
| `helm test` (hook) | Inspección de control de calidad antes de abrir al público | Un cliente de prueba (Pod efímero) verifica que el mesero responde bien antes de dejar entrar clientes reales. |

## Comandos esenciales

```bash
helm lint <ruta-del-chart>                                     # valida Chart.yaml, values.yaml y templates/ sin tocar el clúster
helm template <release> <ruta-del-chart>                       # renderiza el YAML final combinando Chart + values + templates
helm template <release> <ruta-del-chart> -f values-prod.yaml   # renderiza usando un archivo de valores alterno
helm install <release> <ruta-del-chart>                        # instala el Release con los valores por defecto
helm install <release> <ruta-del-chart> --dry-run --debug      # simula la instalación y muestra el YAML generado
helm list                                                        # releases activos, revisión actual y estado (deployed/failed)
helm get values <release>                                       # valores efectivos con los que quedó el Release actual
helm upgrade <release> <ruta-del-chart> --set <clave>=<valor>   # actualiza el Release y crea una nueva revisión
helm history <release>                                          # historial de revisiones del Release
helm rollback <release> <revisión>                               # revierte el Release a una revisión anterior exacta
helm test <release> --logs                                      # ejecuta los Pods con el hook helm.sh/hook: test y muestra sus logs
kubectl get pods -l app.kubernetes.io/instance=<release>        # Pods reales creados por ese Release
```

## Retos rotos: qué investigar

Los 6 retos están en `semana-06-helm/2.reto-roto/` del repo del curso (`Fundamentos-Kubernetes`), uno por carpeta. Los 4 primeros son Charts a reparar; el 05 y el 06 son interactivos (`helm test` y CLI de `upgrade`/`rollback`). No se da la solución aquí; estas son pistas y comandos para diagnosticar por cuenta propia.

| Reto | Síntoma | Qué investigar |
| :--- | :--- | :--- |
| 01 — `01-chart-metadata-roto/` | `helm lint 01-chart-metadata-roto/` falla antes de llegar a renderizar ningún template. | Lee el mensaje exacto de `helm lint`; abre `Chart.yaml` y revisa qué `apiVersion` exige Helm v3 para un Chart y qué formato SemVer válido necesita el campo `version`. |
| 02 — `02-template-values-roto/` | `helm template <release> 02-template-values-roto/` renderiza el campo `image` sin su `tag` (sale vacío o `<nil>`). | Compara, clave por clave, cada referencia `{{ .Values.* }}` de `templates/deployment.yaml` contra los nombres reales declarados en `values.yaml`. |
| 03 — `03-template-indentacion-nindent/` | `helm template <release> 03-template-indentacion-nindent/` produce un bloque `resources` mal indentado, o `helm install` falla al aplicar ese YAML. | Revisa cómo se inyecta `{{ toYaml .Values.resources }}` en `templates/deployment.yaml` y compáralo contra otro bloque del mismo Chart que sí use `| nindent` correctamente, al mismo nivel de anidación. |
| 04 — `04-service-port-mismatch/` | Tras `helm install`, el Service no tiene `Endpoints` o la conexión falla aunque el Pod esté `Running`. | `kubectl describe svc <release>-reto-04-svc` (`Selector`, `Port`, `TargetPort`); `kubectl get pods --show-labels` para ver la label real del Deployment; compara ambos contra `templates/service.yaml` y `values.yaml` (puerto real donde escucha Nginx). |
| 05 — `05-helm-hook-test-roto/` (interactivo) | `helm test <release> --logs` termina con `Phase: Failed`. | Revisa `templates/tests/test-connection.yaml` (a qué `host:puerto` se conecta el Pod de prueba) contra el puerto real que expone `templates/service.yaml` y `values.yaml`. |
| 06 — `06-helm-cli-upgrade-rollback/` (interactivo) | Tras `helm upgrade` con `values-prod.yaml`, los Pods quedan en `ImagePullBackOff` / `ErrImagePull`. | `kubectl describe pod -l app.kubernetes.io/instance=<release>` (`Events`: qué imagen y tag intentó descargar); `helm history <release>` para ubicar la revisión anterior sana antes de decidir el rollback. |
