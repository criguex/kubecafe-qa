// Diagnóstico de fallos en Kubernetes — el eje de troubleshooting del curso
// "De Cero a Capitán en Kubernetes" (KubeCafé, Cloud Native Medellín).
//
// Público: un SDET (Cristian) resolviendo los retos rotos del curso. Cada estación es un ESTADO DE
// FALLO real (no una etapa de un pipeline): ImagePullBackOff, CrashLoopBackOff, Pending,
// CreateContainerConfigError, Service sin Endpoints, OOMKilled y CrashLoopBackOff por probe. La
// máquina de cada sala es el diagnóstico en sí (un radar que busca la imagen, un agente que pulsa
// con cada reinicio, una balanza que pesa recursos, un candado para el estado bloqueado, un tablero
// de etiquetas, un semáforo de probes). El punto de control entre etapas es la PREGUNTA DE
// DIAGNÓSTICO que hay que responder con el comando exacto antes de seguir.
//
// Esta figura NO toca ningún clúster: es solo una explicación, construida leyendo archivos.
//
// FUENTES (resumen; cada etapa repite la suya):
//   - Curso: ~/Projects/Fundamentos-Kubernetes — README.md (convención "2.reto-roto/", línea ~1121)
//     y, por semana, sus 2.reto-roto/*.yaml y 2.reto-roto/README.md (semana 01, 04 y 05).
//   - QA: ~/Projects/kubecafe-qa/docs/semana-{00,01,03,04,05}/hallazgos.md — corridas reales contra
//     los clústeres Kind "kubecafe" y "kubecafe2" (kubectl describe/get/logs, salida citada). Las
//     siete etapas de esta figura ya tienen una corrida de QA propia (semana-04 y semana-05 se
//     agregaron después de la primera versión de esta figura; antes de eso, cuatro etapas solo
//     tenían la fuente del curso — ver el campo `caveat` de cada una, actualizado para citar esa
//     corrida real en vez de señalar que faltaba).
//   - Biblioteca de metáforas: ~/Projects/explain-in-3d/docs/metaforas-y-semantica.md (el mismo
//     mapeo concepto → metáfora → máquina → fuente, reutilizado en esta figura).
//   - Documentación oficial: kubernetes.io (inglés; las citas literales se verificaron contra esa
//     versión).
//
// HONESTIDAD: los nombres de Pods, Deployments, Services, ConfigMaps y Secrets (reto-01-imagen,
// reto-02-crash, kubecafe-barra, menu-precios-cfg, credenciales-kubecafe...) son LITERALES del
// repositorio del curso, no inventados ni ilustrativos. Lo que sí sería ilustrativo (un hash, una
// IP, una réplica puntual) no aparece en esta figura. Un aviso queda marcado explícitamente con
// `caveat`: la etapa 7 junta dos retos del curso que el taller agrupa bajo "salud y seguridad" pero
// que NO producen el mismo estado — un probe roto sí causa CrashLoopBackOff, pero un runAsNonRoot
// sin usuario válido produce CreateContainerConfigError, y esta figura lo dice de forma explícita en
// vez de igualarlos. Los demás `caveat` de esta figura ahora documentan un matiz verificado en vivo
// (no una falta de datos), con su hallazgos.md citado.

const K8S = "https://kubernetes.io/docs";

export default {
  title: "Diagnóstico de fallos en Kubernetes",
  subtitle: "Troubleshooting · workshop «De Cero a Capitán en Kubernetes» · KubeCafé",
  lang: "es",
  intro:
    "Siete estaciones, una por cada estado de fallo real de los retos rotos del curso (semana 00 a 05). " +
    "En cada sala la máquina ES el diagnóstico: un radar que busca la imagen en el registro, un agente " +
    "que pulsa con cada reinicio, una balanza que pesa lo que el Pod pide contra lo que el nodo tiene, " +
    "un candado para el estado bloqueado, un clasificador y un tablero de etiquetas que no casan, un " +
    "semáforo que registra cada intento de un probe. El punto de control entre etapas es la PREGUNTA DE " +
    "DIAGNÓSTICO que hay que responder con el comando exacto antes de seguir — qué dice " +
    "kubectl describe pod, kubectl logs o kubectl get endpoints. Los nombres de Pods, Deployments, " +
    "Services, ConfigMaps y Secrets son los literales del repositorio del curso, no son ilustrativos. " +
    "Esta figura no toca ningún clúster: es solo una explicación.",
  numbers: [
    "<b>7</b> estados de fallo, cada uno con su comando de diagnóstico exacto y su causa raíz confirmada en el curso o en kubernetes.io.",
    "Las <b>7</b> etapas citan ahora una corrida real de QA (kubecafe-qa, semana 00, 01, 03, 04 y 05 — semana 02 no tiene un estado de fallo propio en esta figura); el único <code>caveat</code> que queda documenta un matiz real, no datos faltantes: que <code>probecrash</code> agrupa dos retos del curso que NO producen el mismo estado.",
  ],
  sources: [
    "Fundamentos-Kubernetes/README.md (convención «2.reto-roto/», sección «Rangos de Navegación y Puntaje»)",
    "Fundamentos-Kubernetes/semana-01-arquitectura/2.reto-roto/*.yaml",
    "Fundamentos-Kubernetes/semana-03-services-gateway/2.reto-roto/*.yaml y README.md",
    "Fundamentos-Kubernetes/semana-04-configuracion-almacenamiento/2.reto-roto/*.yaml y README.md",
    "Fundamentos-Kubernetes/semana-05-operacion-seguridad/2.reto-roto/*.yaml y README.md",
    "kubecafe-qa/docs/semana-00/hallazgos.md, semana-01/hallazgos.md, semana-02/NOTA.md y matriz-trazabilidad.md, semana-03/hallazgos.md, semana-04/hallazgos.md, semana-05/hallazgos.md",
    "explain-in-3d/docs/metaforas-y-semantica.md (biblioteca de metáforas KubeCafé reutilizada en esta figura, con la fuente de cada fila)",
    `${K8S}/tasks/debug/debug-application/debug-pods/`,
    `${K8S}/tasks/debug/debug-application/debug-running-pod/`,
    `${K8S}/tasks/debug/debug-application/debug-service/`,
    `${K8S}/concepts/configuration/manage-resources-containers/`,
    `${K8S}/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/`,
    `${K8S}/tasks/configure-pod-container/configure-pod-configmap/`,
    `${K8S}/concepts/storage/storage-classes/`,
  ],
  ui: {
    overview: "Resumen", step: "Paso", of: "de",
    topView: "Vista superior (T)", isoView: "Isométrica (I)", guided: "Cámara guiada (G)",
    pause: "Pausa", play: "Reproducir",
    help: "Arrastra: orbita · rueda: acerca/aleja · clic derecho: desplaza · clic en una pieza: entra · ← →: pasos · Esc: volver",
    hoverStation: "clic para entrar", noGate: "sin punto de control", gateApprove: "diagnosticado",
    leaves: "Pasa sin punto de control", leavesText: "Va directo a la siguiente estación.",
    lineHint: "pasa el puntero por una estación y haz clic para entrar",
    steps: "Pasos", sheet: "Ficha de la etapa", issues: "Qué puede fallar",
    tests: "Qué se revisa aquí", sources: "Fuentes",
    skipped: "En esta figura esta etapa no ocurrió.",
    stageOf: "Estado", flow: "▶ Flujo completo (F)", stopFlow: "Detener flujo (F)", thread: "Hilo",
    approvedBy: "diagnosticado por", passed: "resuelto", done: "Hecho", noGateDone: "Sin punto de control",
    next: "Siguiente", end: "Fin del hilo",
    flowStart: "El Pod entra al diagnóstico. Cada punto de control se da por respondido para poder seguir el hilo hasta el final.",
    flowEnd: "El Pod llegó al final del recorrido de diagnóstico.",
    speed: "Velocidad", numbers: "La figura en números", before: "Antes de leer las fichas",
  },
  stages: [
    // ───────────────────────────── 1. ImagePullBackOff ─────────────────────────────
    {
      key: "imagepull", name: "ImagePullBackOff — una imagen que no existe",
      summary: "El Pod se queda pidiendo una imagen que el registro no tiene; Kubernetes reintenta con espera creciente en vez de darse por vencido.",
      approved: 'Causa raíz: nginx:version-fantasma-999 no existe en el registro (y un containerPort: 80809 fuera de rango bloqueaba antes la creación del Pod). Arreglo: containerPort: 80 + image: nginx:alpine.',
      gate: {
        id: "events_pull", approver: "SDET", knob: "round",
        title: "Events → Failed to pull image",
        reviews: '¿Qué imagen y tag aparecen en Events bajo "Failed to pull image", y existen de verdad en el registro?',
      },
      facts: [
        { label: "Comando de diagnóstico", value: "kubectl describe pod reto-01-imagen → sección Events" },
        { label: "Mensaje en Events", value: 'Failed to pull image "nginx:version-fantasma-999": ...not found' },
        { label: "Bug que lo enmascara", value: "containerPort: 80809 (fuera de 1-65535) rechaza el Pod antes de programarse" },
        { label: "Arreglo", value: "containerPort: 80 + image: nginx:alpine" },
      ],
      issues: [
        { id: "dos-bugs", text: "El mismo YAML tiene dos fallos independientes: el puerto fuera de rango bloquea la creación del objeto (el API server lo rechaza) y enmascara el ImagePullBackOff hasta que se corrige primero." },
        { id: "deployment-variant", text: "En un Deployment (semana 02, reto 02) el mismo síntoma aparece como 0/3 Ready con los Pods en ImagePullBackOff; esa corrida particular coincidió con una caída de Cilium en el clúster, así que ese dato puntual se lee con cautela (NOTA.md de kubecafe-qa)." },
      ],
      tests: [
        "kubectl describe pod <pod> (sección Events)",
        "kubectl get pods (STATUS: ImagePullBackOff / ErrImagePull)",
        "docker pull <imagen> en manual, para confirmar que el tag existe (kubernetes.io)",
      ],
      sources: [
        "Fundamentos-Kubernetes/semana-01-arquitectura/2.reto-roto/01-pod-con-errores.yaml",
        "kubecafe-qa/docs/semana-01/hallazgos.md (Reto 01)",
        "Fundamentos-Kubernetes/semana-02-deployments/2.reto-roto/02-deployment-imagen-caida-rollback.yaml y kubecafe-qa/docs/semana-02/NOTA.md",
        `${K8S}/tasks/debug/debug-application/debug-pods/`,
      ],
      machines: [
        {
          id: "pull", type: "radar",
          title: "containerd pide la imagen",
          text: "kubelet le pide a containerd la imagen del manifiesto; containerd la busca en el registro configurado.",
          sub: [
            { t: "Lee el manifiesto", d: 'image: nginx:version-fantasma-999 (Pod reto-01-imagen, semana 01).' },
            { t: "Busca el tag en el registro", d: "El registro tiene muchos tags de nginx, pero no «version-fantasma-999»." },
            { t: "No lo encuentra", d: "La búsqueda vuelve vacía; el intento de pull falla." },
          ],
        },
        {
          id: "events", type: "scanner", modules: 10,
          title: "kubectl describe pod → Events",
          text: "La sección Events del describe cuenta, en orden, cada intento de pull y por qué falló.",
          sub: [
            { t: "kubectl describe pod reto-01-imagen", d: "El comando que pide el propio curso (comentario de línea 3 del YAML).", flow: ["pull", "events"] },
            { t: 'Failed to pull image', d: 'Failed to pull image "nginx:version-fantasma-999": ...not found (hallazgos.md semana 01).' },
            { t: "Error: ImagePullBackOff", d: "El estado final que ve kubectl get pods tras varios reintentos con espera creciente." },
          ],
        },
        {
          id: "fix", type: "press",
          title: "Corrige el manifiesto y reaplica",
          text: "Dos arreglos independientes: el puerto fuera de rango y el tag inexistente.",
          sub: [
            { t: "containerPort: 80809 → 80", d: "El valor original es inválido (fuera de 1-65535) y bloqueaba la creación del Pod antes del pull.", flow: ["events", "fix"] },
            { t: "image: ...version-fantasma-999 → nginx:alpine", d: "Un tag que sí existe en el registro." },
            { t: "kubectl apply -f ...", d: "Reaplica y confirma Running con kubectl get pods." },
          ],
        },
      ],
    },

    // ───────────────────────────── 2. CrashLoopBackOff (proceso) ─────────────────────────────
    {
      key: "crashloop", name: "CrashLoopBackOff — el proceso se cae solo",
      summary: "El contenedor arranca, el comando falla al primer segundo y Kubernetes lo reinicia una y otra vez; kubectl logs, no describe, dice por qué.",
      approved: 'Causa raíz: "echho" no es un binario ni un builtin de sh (typo de "echo"). Arreglo: cambiar echho por echo en command.',
      gate: {
        id: "logs_previous", approver: "SDET", knob: "square",
        title: "kubectl logs → causa real",
        reviews: "¿Qué dice kubectl logs (o logs --previous tras un reinicio) del proceso que se cae, y coincide con lastState.terminated en kubectl describe pod?",
      },
      facts: [
        { label: "Comando de diagnóstico", value: "kubectl logs reto-02-crash (no kubectl describe pod)" },
        { label: "Salida literal", value: "sh: line 0: echho: not found" },
        { label: "Causa raíz", value: '"echho" no existe como binario ni builtin de sh en la imagen busybox/alpine' },
        { label: "Dónde mirar el reinicio anterior", value: "lastState.terminated en kubectl describe pod (lo que terminó la vez pasada)" },
      ],
      issues: [
        { id: "describe-no-basta", text: "kubectl describe pod solo muestra que hubo reinicios (Restart Count); la causa real está en kubectl logs o kubectl logs --previous (lección citada en hallazgos.md)." },
        { id: "otras-causas", text: "El mismo estado (CrashLoopBackOff) aparece con cualquier proceso que termine solo: un bug de la aplicación, una dependencia que falta, una señal no manejada. El reto usa un typo de comando como ejemplo concreto, pero el comando de diagnóstico es el mismo en todos los casos." },
      ],
      tests: [
        "kubectl logs <pod>",
        "kubectl logs <pod> --previous (si ya hubo un reinicio)",
        "kubectl describe pod <pod> → Restart Count y lastState.terminated",
      ],
      sources: [
        "Fundamentos-Kubernetes/semana-01-arquitectura/2.reto-roto/02-pod-crashloop.yaml",
        "kubecafe-qa/docs/semana-01/hallazgos.md (Reto 02)",
        `${K8S}/tasks/debug/debug-application/debug-running-pod/`,
      ],
      machines: [
        {
          id: "proceso", type: "agent", name: "reto-02-crash", model: 'sh -c "echho ..."',
          title: "El proceso arranca y se cae",
          text: "El contenedor arranca, ejecuta el comando y termina casi de inmediato; Kubernetes lo reinicia con espera creciente.",
          sub: [
            { t: "Arranca", d: 'command: ["sh","-c","echho \'¡Hola Cloud Native Medellín!\' && sleep 3600"] (Pod reto-02-crash, semana 01).' },
            { t: "Se cae", d: "sh no reconoce echho; el script termina con error antes de llegar al sleep 3600." },
            { t: "Reinicia", d: "RESTARTS sube en kubectl get pods y el estado pasa a CrashLoopBackOff." },
          ],
        },
        {
          id: "logs", type: "map", rows: 5,
          title: "kubectl logs reto-02-crash",
          text: "Los logs del contenedor, línea por línea, dicen exactamente qué comando falló.",
          sub: [
            { t: "kubectl logs reto-02-crash", d: "El comando que pide el curso (comentario de línea 4 del YAML).", flow: ["proceso", "logs"] },
            { t: "sh: line 0: echho: not found", d: "La salida literal documentada en kubecafe-qa/docs/semana-01/hallazgos.md." },
            { t: "describe no alcanza", d: "kubectl describe pod solo dice que hubo un reinicio; no explica la causa." },
          ],
        },
        {
          id: "fix", type: "stack", sheets: 4, label: "comando corregido",
          title: "Corrige el comando y reaplica",
          text: "Un typo de una letra; el arreglo es cambiar echho por echo.",
          sub: [
            { t: "echho → echo", d: "echho no es un binario ni un builtin de sh en busybox.", flow: ["logs", "fix"] },
            { t: "kubectl apply -f ...", d: "Reaplica y confirma RESTARTS estable en kubectl get pods." },
          ],
        },
      ],
    },

    // ───────────────────────────── 3. Pending (recursos imposibles / PVC sin StorageClass) ─────────────────────────────
    {
      key: "pending", name: "Pending — recursos imposibles o un PVC sin StorageClass",
      summary: "El Pod nunca se liga a un nodo: o pide más CPU/memoria de la que existe, o espera por un volumen que depende de una StorageClass que no existe.",
      approved: "Causa raíz: 64 cpu / 500Gi no caben en ningún nodo (cada worker tiene ~12 cpu / ~39Gi asignable) y, por separado, un PVC pedía una StorageClass (ssd-ultra-inexistente) que no existe, además de pedir 50Gi contra un PV manual de solo 1Gi. Arreglo verificado en vivo: cpu 250m / memory 128Mi, y storageClassName: manual + requests.storage: 1Gi (cabe exacto en el PV estático).",
      caveat: "Matiz verificado en vivo (kubecafe-qa/docs/semana-04/hallazgos.md, Reto 03): storageClassName: manual sí liga el PVC con el PV estático aunque kubectl get storageclass no liste ningún objeto manual en este clúster (solo standard, dinámica). En aprovisionamiento ESTÁTICO, storageClassName es solo una cadena que el binder controller compara entre el PV y la PVC; un objeto StorageClass real solo hace falta para el aprovisionamiento DINÁMICO. El Evento original lo confirma de forma literal: storageclass.storage.k8s.io \"ssd-ultra-inexistente\" not found — el controlador sí intenta resolver ese nombre y falla porque no existe, pero para manual esa misma resolución nunca bloquea el Bound porque ya hay un PV estático que coincide por nombre de clase, acceso y capacidad.",
      gate: {
        id: "failedscheduling", approver: "SDET", knob: "round",
        title: "Events → FailedScheduling / PVC Pending",
        reviews: "¿El evento FailedScheduling dice Insufficient cpu/memory (no caben los requests), o el PVC queda Pending por una StorageClass que no existe?",
      },
      facts: [
        { label: "Comando de diagnóstico (recursos)", value: "kubectl describe pod reto-03-exigente → Events" },
        { label: "Mensaje en Events (recursos)", value: "0/3 nodes are available: 1 node(s) had untolerated taint {node-role.kubernetes.io/control-plane: }, 2 Insufficient cpu, 2 Insufficient memory" },
        { label: "Capacidad real por worker", value: "~12 cpu / ~39Gi asignable (kubectl get nodes -o jsonpath sobre .status.allocatable)" },
        { label: "Comando de diagnóstico (PVC)", value: "kubectl get pv,pvc  ·  kubectl describe pvc bodega-reto-03-pvc" },
        { label: "Causa raíz (PVC)", value: "storageClassName: ssd-ultra-inexistente no existe, y el tamaño pedido (50Gi) no coincide con el único PV manual disponible (1Gi)" },
        { label: "Evento real (PVC)", value: "storageclass.storage.k8s.io \"ssd-ultra-inexistente\" not found (kubecafe-qa/docs/semana-04/hallazgos.md, Reto 03; corrida real contra el clúster)" },
      ],
      issues: [
        { id: "no-es-bug-yaml", text: "Pending no es un error de esquema: el YAML es válido, solo no hay dónde programarlo (ni nodo con los recursos, ni StorageClass que exista)." },
        { id: "doble-causa-pvc", text: "El PVC tiene dos problemas a la vez: la clase no existe y, aunque existiera, el tamaño pedido no calza con el único PV manual disponible." },
      ],
      tests: [
        "kubectl describe pod <pod> → Events (FailedScheduling, Insufficient cpu/memory)",
        "kubectl get nodes -o jsonpath → .status.allocatable, para saber cuánto hay de verdad",
        "kubectl get pv,pvc  ·  kubectl describe pvc <pvc> → Events",
      ],
      sources: [
        "Fundamentos-Kubernetes/semana-01-arquitectura/2.reto-roto/03-pod-pendiente-infinito.yaml",
        "kubecafe-qa/docs/semana-01/hallazgos.md (Reto 03)",
        "Fundamentos-Kubernetes/semana-04-configuracion-almacenamiento/2.reto-roto/03-pvc-pendiente-storageclass.yaml y README.md",
        "kubecafe-qa/docs/semana-04/hallazgos.md (Reto 03; corrida real contra el clúster, incluye el matiz de storageClassName: manual)",
        `${K8S}/concepts/configuration/manage-resources-containers/`,
        `${K8S}/concepts/storage/storage-classes/`,
      ],
      machines: [
        {
          id: "recursos", type: "balance", left: "pide: 64 cpu / 500Gi", right: "nodo: ~12 cpu / 39Gi",
          title: "El scheduler pesa el pedido",
          text: "kube-scheduler compara resources.requests del Pod contra lo que cada nodo tiene disponible (allocatable).",
          sub: [
            { t: "Lee el request", d: 'resources.requests: cpu: "64", memory: "500Gi" (Pod reto-03-exigente).' },
            { t: "Pesa contra cada nodo", d: "Cada worker real tiene ~12 cpu / ~39Gi asignable (hallazgos.md)." },
            { t: "No cierra la balanza", d: "Ni sumando los dos workers se llega a 64 cpu; el Pod no se liga a ningún nodo." },
          ],
        },
        {
          id: "pvc", type: "lock", text: "PVC: Pending (storageClassName inexistente)",
          title: "El volumen espera una clase que no existe",
          sub: [
            { t: "storageClassName: ssd-ultra-inexistente", d: "El PVC bodega-reto-03-pvc pide una StorageClass que no está creada (semana 04)." },
            { t: "El tamaño tampoco calza", d: "Pide 50Gi; el único PV manual disponible ofrece 1Gi." },
            { t: "Se queda Pending", d: "Sin provisioner ni PV que cumpla ambas condiciones, el PVC espera indefinidamente." },
          ],
        },
        {
          id: "fix", type: "checklist", items: ["cpu: 250m", "memory: 128Mi", "storageClassName válida"],
          title: "Ajusta y reaplica",
          text: "Bajar el pedido a algo que un nodo real pueda dar, y apuntar el PVC a una clase que exista (o al PV manual con el tamaño correcto).",
          sub: [
            { t: "cpu: 64 → 250m", d: "Un pedido que cabe en un worker real.", flow: ["recursos", "fix"] },
            { t: "memory: 500Gi → 128Mi", d: "Igual de real que el anterior." },
            { t: "storageClassName corregida", d: "Apunta a una clase que existe, o al PV manual con 1Gi.", flow: ["pvc", "fix"] },
          ],
        },
      ],
    },

    // ───────────────────────────── 4. CreateContainerConfigError ─────────────────────────────
    {
      key: "configerror", name: "CreateContainerConfigError — un ConfigMap o Secret que no existe",
      summary: "El contenedor nunca llega a arrancar: le falta una pieza de configuración (una clave de un ConfigMap, o un Secret completo) que el manifiesto da por hecha.",
      approved: "Causa raíz: el Pod pide la clave PRECIO_ESPRESSO (no existe en menu-precios-cfg) y, en otro reto, un Secret y clave que tampoco existen (secreto-inexistente / TOKEN_SECRETO). Arreglo verificado en vivo: cambiar la clave a PRECIO_TINTO, o apuntar name/key a credenciales-kubecafe / API_TOKEN.",
      caveat: "El reto del Secret se llama «secret-base64-roto», pero la corrida real (kubecafe-qa/docs/semana-04/hallazgos.md, Reto 02) confirmó que el YAML usa stringData (no data): Kubernetes codifica el valor a Base64 del lado del servidor, y no había ningún base64 inválido escrito a mano. Se verificó decodificando el Secret real (kubectl get secret credenciales-kubecafe -o jsonpath='{.data.API_TOKEN}' | base64 -d) y dio exactamente kubecafe-super-token-2026: la codificación siempre fue válida. El fallo real es la referencia rota (name/key), no la codificación; el nombre del reto es temático, no un defecto del curso.",
      gate: {
        id: "configmap_secret", approver: "SDET", knob: "square",
        title: "¿Existen el ConfigMap/Secret y la clave?",
        reviews: "¿El ConfigMap o Secret que referencia el Pod existe, y la clave (key) dentro de él también existe?",
      },
      facts: [
        { label: "Comando de diagnóstico", value: "kubectl describe pod <pod>  ·  kubectl get configmap  ·  kubectl get secret" },
        { label: "Caso ConfigMap", value: "menu-precios-cfg define PRECIO_TINTO y MONEDA; el Pod barista-reto-01 pide la clave PRECIO_ESPRESSO" },
        { label: "Evento real (ConfigMap)", value: "Error: configmap \"menu-precios-cfg\" key \"PRECIO_ESPRESSO\" not found (kubecafe-qa/docs/semana-04/hallazgos.md, Reto 01; corrida real contra el clúster)" },
        { label: "Caso Secret", value: "El Secret real es credenciales-kubecafe (clave API_TOKEN); el Pod caja-reto-02 referencia secreto-inexistente / TOKEN_SECRETO" },
        { label: "Evento real (Secret)", value: "CreateContainerConfigError: secret \"secreto-inexistente\" not found (hallazgos.md, Reto 02)" },
        { label: "Estado reportado por el curso", value: "CreateContainerConfigError (tabla de 2.reto-roto/README.md, semana 04)" },
      ],
      issues: [
        { id: "nombre-vs-clave", text: "Hay dos formas de fallar en el mismo lugar: el ConfigMap/Secret existe pero la clave no (caso PRECIO_ESPRESSO), o ni el ConfigMap/Secret existe (caso secreto-inexistente)." },
        { id: "optional-false", text: "Por defecto una referencia a ConfigMap/Secret es obligatoria (optional no está en true); si falta, el contenedor no llega a crearse." },
        { id: "containercreating-distinto", text: "Un ConfigMap montado como volumen con un items[].key inexistente NO da CreateContainerConfigError: el Pod se programa, pero el kubelet nunca termina de montar el volumen y queda en ContainerCreating (MountVolume.SetUp failed: references non-existent config key, hallazgos.md semana-04 Reto 05). Es un estado distinto, aunque la causa también sea una clave de ConfigMap mal referenciada." },
      ],
      tests: [
        "kubectl describe pod <pod> → Reason: CreateContainerConfigError",
        "kubectl get configmap <nombre> -o yaml",
        "kubectl get secret <nombre> -o yaml",
        "kubectl get secret credenciales-kubecafe -o jsonpath='{.data.API_TOKEN}' | base64 -d   # confirma la codificación, no la referencia",
      ],
      sources: [
        "Fundamentos-Kubernetes/semana-04-configuracion-almacenamiento/2.reto-roto/01-configmap-clave-inexistente.yaml",
        "Fundamentos-Kubernetes/semana-04-configuracion-almacenamiento/2.reto-roto/02-secret-base64-roto.yaml",
        "Fundamentos-Kubernetes/semana-04-configuracion-almacenamiento/2.reto-roto/README.md",
        "kubecafe-qa/docs/semana-04/hallazgos.md (Retos 01, 02 y 05; corridas reales contra el clúster)",
        `${K8S}/tasks/configure-pod-container/configure-pod-configmap/`,
      ],
      machines: [
        {
          id: "configmap", type: "connectors", teams: ["Pod barista-reto-01", "ConfigMap menu-precios-cfg", "clave PRECIO_ESPRESSO"],
          title: "La clave no conecta",
          text: "El Pod pide una clave del ConfigMap que nunca se definió; el enlace entre el Pod y esa clave no se completa.",
          sub: [
            { t: "El ConfigMap existe", d: "menu-precios-cfg define PRECIO_TINTO y MONEDA (semana 04)." },
            { t: "La clave pedida, no", d: "configMapKeyRef.key: PRECIO_ESPRESSO no está entre las claves definidas." },
            { t: "El contenedor no arranca", d: "kubelet no puede armar el entorno del contenedor sin esa clave." },
          ],
        },
        {
          id: "secret", type: "flags", count: 2,
          title: "Secret y clave inexistentes",
          text: "En este otro reto, ni el Secret referenciado ni su clave existen de verdad.",
          sub: [
            { t: "secretKeyRef.name: secreto-inexistente", d: "El Secret real del clúster se llama credenciales-kubecafe." },
            { t: "secretKeyRef.key: TOKEN_SECRETO", d: "La clave real del Secret es API_TOKEN." },
          ],
        },
        {
          id: "fix", type: "press",
          title: "Corrige la referencia y reaplica",
          text: "Agrega la clave que falta en el ConfigMap, o corrige el nombre y la clave del Secret.",
          sub: [
            { t: "Agrega PRECIO_ESPRESSO", d: "O cambia la clave que pide el Pod por una que sí existe.", flow: ["configmap", "fix"] },
            { t: "secretKeyRef.name/key corregidos", d: "Apunta a credenciales-kubecafe / API_TOKEN.", flow: ["secret", "fix"] },
          ],
        },
      ],
    },

    // ───────────────────────────── 5. Service sin Endpoints ─────────────────────────────
    {
      key: "sinendpoints", name: "Service sin Endpoints — el selector no coincide",
      summary: "El Service existe y tiene Pods corriendo detrás, pero su selector busca una label que ningún Pod tiene: el tráfico no tiene a dónde ir.",
      approved: "Causa raíz: el selector del Service quedó en app: barra-equivocada; los Pods reales tienen app: kubecafe-barra. Arreglo: corregir spec.selector.app del Service.",
      gate: {
        id: "selector_labels", approver: "SDET", knob: "round",
        title: "selector vs labels",
        reviews: "¿El selector del Service (kubectl describe svc) coincide EXACTAMENTE con las labels reales del Pod (kubectl get pods --show-labels)?",
      },
      facts: [
        { label: "Comando de diagnóstico", value: "kubectl get endpoints barra-svc  ·  kubectl describe svc barra-svc  ·  kubectl get pods --show-labels" },
        { label: "Endpoints", value: "ENDPOINTS: <none>, con el Deployment en 2/2 Pods Running" },
        { label: "Selector del Service", value: "Selector: app=barra-equivocada" },
        { label: "Labels reales del Pod", value: "app=kubecafe-barra" },
      ],
      issues: [
        { id: "svc-no-valida", text: "Un Service se crea aunque su selector no apunte a ningún Pod: Kubernetes no valida que el selector «tenga sentido»." },
        { id: "equivalente-produccion", text: "Un typo de selector o un refactor de labels sin actualizar el Service deja tráfico silenciosamente sin destino, sin ningún error visible en el propio Service." },
        { id: "no-confundir-deployment-selector", text: "No confundir con semana-02-deployments/2.reto-roto/01-deployment-selector-roto.yaml: ese selector mismatch es Deployment.spec.selector contra .spec.template.metadata.labels, y el apiserver SÍ lo rechaza al aplicar. Son dos objetos y dos momentos distintos del diagnóstico." },
      ],
      tests: [
        "kubectl get endpoints <svc> (¿<none>?)",
        "kubectl describe svc <svc> → Selector",
        "kubectl get pods --show-labels",
      ],
      sources: [
        "Fundamentos-Kubernetes/semana-03-services-gateway/2.reto-roto/01-service-selector-roto.yaml",
        "kubecafe-qa/docs/semana-03/hallazgos.md (Reto 01)",
        `${K8S}/tasks/debug/debug-application/debug-service/`,
      ],
      machines: [
        {
          id: "endpoints", type: "connectors", teams: ["barra-svc (selector: app=barra-equivocada)", "Pod 1", "Pod 2"],
          title: "El Service busca Pods que coincidan",
          text: "kube-proxy y el controlador de Endpoints solo conectan Pods cuyas labels calcen con el selector del Service.",
          sub: [
            { t: "Lee el selector", d: "Service barra-svc: selector app=barra-equivocada." },
            { t: "Busca Pods con esa label", d: "Ningún Pod real tiene app=barra-equivocada." },
            { t: "0 Endpoints", d: "kubectl get endpoints barra-svc → <none>, aunque los Pods estén Running." },
          ],
        },
        {
          id: "labels", type: "sorter", bins: ["coincide", "no coincide"],
          title: "kubectl get pods --show-labels",
          text: "Muestra las labels reales de cada Pod, para compararlas con el selector del Service.",
          sub: [
            { t: "kubectl get pods --show-labels", d: "Lista las labels reales (hallazgos.md semana 03).", flow: ["endpoints", "labels"] },
            { t: "app=kubecafe-barra", d: "La label real de los Pods del Deployment kubecafe-barra." },
            { t: "No coincide", d: "barra-equivocada ≠ kubecafe-barra: todos los Pods caen en el lado «no coincide»." },
          ],
        },
        {
          id: "fix", type: "stack", sheets: 3, label: "selector corregido",
          title: "Corrige el selector y reaplica",
          text: "Cambia spec.selector.app del Service para que coincida con la label real de los Pods.",
          sub: [
            { t: "selector: app: barra-equivocada → app: kubecafe-barra", d: "Ahora sí coincide con la label real.", flow: ["labels", "fix"] },
            { t: "kubectl get endpoints barra-svc", d: "Confirma que ya no dice <none>." },
          ],
        },
      ],
    },

    // ───────────────────────────── 6. OOMKilled ─────────────────────────────
    {
      key: "oomkilled", name: "OOMKilled — el límite de memoria se queda corto",
      summary: "El proceso pide más memoria de la que su limits.memory permite; el kernel lo mata (OOM kill) y Kubernetes lo reporta como Exit Code 137.",
      approved: "Causa raíz: el proceso reserva ~24Mi (más el overhead del intérprete python3.12-alpine) pero limits.memory es de 8Mi. Arreglo verificado en vivo: subir requests.memory y limits.memory a 32Mi (Running, restartCount=0, sostenido 35s de observación en una prueba aislada antes de fijar el valor).",
      gate: {
        id: "oom_exit137", approver: "SDET", knob: "square",
        title: "lastState.terminated → OOMKilled",
        reviews: "¿lastState.terminated muestra Reason: OOMKilled y Exit Code 137, y el límite de memoria alcanza lo que el proceso realmente necesita?",
      },
      facts: [
        { label: "Comando de diagnóstico", value: "kubectl describe pod reto-02-oom → lastState.terminated" },
        { label: "Límite configurado", value: 'resources.requests.memory y limits.memory: "8Mi"' },
        { label: "Lo que el proceso pide", value: 'data = "A" * (24 * 1024 * 1024)  → ~24Mi, el triple del límite' },
        { label: "Síntoma reportado por el curso", value: "El contenedor muere con OOMKilled (Exit Code 137)" },
        { label: "Diagnóstico real (corrida en vivo)", value: "lastState.terminated.reason = OOMKilled, exitCode = 137, restarts=2 a los 20s del original (kubecafe-qa/docs/semana-05/hallazgos.md, Reto 02, clúster kind-kubecafe2)" },
        { label: "Dato verificado en vivo, no adivinado", value: "8Mi era insuficiente; se subió a 32Mi (no a un número arbitrario) y se confirmó Running sin OOMKilled sostenido en una prueba aislada" },
      ],
      issues: [
        { id: "reactivo", text: "Kubernetes.io documenta que el límite de memoria se aplica de forma reactiva: el kernel mata el proceso cuando detecta presión de memoria, no apenas se supera el número." },
        { id: "137-sigkill", text: "137 = 128 + 9: el proceso terminó por la señal 9 (SIGKILL), la misma que usa el OOM killer del kernel." },
      ],
      tests: [
        "kubectl describe pod <pod> → lastState.terminated.reason (OOMKilled) y exitCode (137)",
        "kubectl get pod <pod> -o jsonpath → .status.containerStatuses[].restartCount",
      ],
      sources: [
        "Fundamentos-Kubernetes/semana-05-operacion-seguridad/2.reto-roto/02-pod-oomkilled-limite-bajo.yaml",
        "Fundamentos-Kubernetes/semana-05-operacion-seguridad/2.reto-roto/README.md",
        "kubecafe-qa/docs/semana-05/hallazgos.md (Reto 02; corrida real contra el clúster kind-kubecafe2, arreglo verificado en vivo con 32Mi)",
        `${K8S}/concepts/configuration/manage-resources-containers/`,
      ],
      machines: [
        {
          id: "consumo", type: "dial", value: 1.0,
          title: "El uso de memoria sube contra el límite",
          text: "El proceso va reservando memoria; la aguja llega al límite configurado (8Mi) y lo pasa.",
          sub: [
            { t: "limits.memory: 8Mi", d: "El límite declarado en el manifiesto del Pod reto-02-oom." },
            { t: 'data = "A" * 24Mi', d: "El script Python del contenedor reserva unos 24Mi, el triple del límite." },
            { t: "La aguja se pasa del límite", d: "El kernel detecta presión de memoria sobre el cgroup del contenedor." },
          ],
        },
        {
          id: "kill", type: "lock", text: "OOMKilled · Exit 137",
          title: "El kernel termina el contenedor",
          sub: [
            { t: "SIGKILL", d: "El OOM killer del kernel manda la señal 9 al proceso." },
            { t: "Exit Code 137", d: "128 + 9: Kubernetes reporta ese código en lastState.terminated." },
            { t: "Reinicia", d: "Con restartPolicy: Always, kubelet vuelve a arrancar el contenedor, y vuelve a fallar igual." },
          ],
        },
        {
          id: "fix", type: "press",
          title: "Sube el límite y reaplica",
          text: "El límite debe alcanzar lo que el proceso realmente necesita, con margen, medido en vivo y no adivinado.",
          sub: [
            { t: "limits.memory: 8Mi → 32Mi", d: "Por encima de los ~24Mi que el proceso reserva; verificado en vivo antes de fijar el valor.", flow: ["kill", "fix"] },
            { t: "requests.memory también sube a 32Mi", d: "Para que el scheduler reserve ese espacio de verdad; confirmado Running, 0 reinicios." },
          ],
        },
      ],
    },

    // ───────────────────────────── 7. CrashLoopBackOff por probe (y CreateContainerConfigError por securityContext) ─────────────────────────────
    {
      key: "probecrash", name: "CrashLoopBackOff por probe (y CreateContainerConfigError por securityContext)",
      summary: "Un liveness probe que apunta a una ruta rota reinicia el contenedor una y otra vez; un runAsNonRoot sin usuario válido en la imagen, en cambio, ni lo deja arrancar.",
      approved: "Causa raíz 1: livenessProbe.httpGet.path apunta a /ruta-inexistente-999 (nginx solo responde 200 en /) → reinicios por Unhealthy. Causa raíz 2 (reto aparte): runAsNonRoot: true con nginx:alpine (que arranca como root) da CreateContainerConfigError, no CrashLoopBackOff. Arreglo 2 verificado en vivo: cambiar a nginxinc/nginx-unprivileged:alpine (puerto 8080), confirmado sirviendo tráfico real.",
      caveat: 'El curso agrupa el probe roto y el securityContext bloqueado bajo la misma semana de "salud y seguridad", pero sus síntomas NO son el mismo estado — el probe roto sí reinicia el contenedor (Unhealthy → CrashLoopBackOff, confirmado en vivo en kubecafe-qa/docs/semana-05/hallazgos.md); runAsNonRoot sin un usuario no-root válido en la imagen da CreateContainerConfigError (el contenedor nunca llega a arrancar, no hay reinicios). Esta figura muestra ambos con esa diferencia marcada de forma explícita, en vez de igualarlos bajo "CrashLoopBackOff".',
      gate: {
        id: "unhealthy_or_configerror", approver: "SDET", knob: "round",
        title: "Unhealthy vs CreateContainerConfigError",
        reviews: "¿El Events dice Unhealthy por un liveness probe a una ruta que no existe (CrashLoopBackOff), o dice CreateContainerConfigError porque runAsNonRoot no tiene un usuario no-root válido en la imagen?",
      },
      facts: [
        { label: "Comando de diagnóstico", value: "kubectl describe pod <pod> → Events" },
        { label: "Probe roto", value: "livenessProbe.httpGet.path: /ruta-inexistente-999 (nginx solo responde 200 en /)" },
        { label: "Evento real (probe)", value: "Liveness probe failed: HTTP probe failed with statuscode: 404 · Killing container ...: Container failed liveness probe, will be restarted; a los 20s, ready=false restarts=2 (kubecafe-qa/docs/semana-05/hallazgos.md, Reto 01, clúster kind-kubecafe2)" },
        { label: "securityContext roto", value: "runAsNonRoot: true a nivel de Pod + image: nginx:alpine (arranca como UID 0)" },
        { label: "Mensaje reportado (securityContext)", value: "CreateContainerConfigError: container has runAsNonRoot and image will run as root" },
        { label: "Arreglo real verificado en vivo (securityContext)", value: "Imagen nginxinc/nginx-unprivileged:alpine (UID 101, puerto 8080); con el Pod Ready, un Pod cliente busybox:1.36 confirmó HTTP/1.1 200 OK real contra ese puerto (hallazgos.md, Reto 03)" },
      ],
      issues: [
        { id: "no-es-el-mismo-estado", text: "runAsNonRoot sin un usuario no-root válido en la imagen NO produce CrashLoopBackOff: el contenedor ni llega a crearse, así que tampoco hay reinicios que contar." },
        { id: "codigo-http", text: "kubernetes.io documenta que cualquier código HTTP fuera de 200-399 cuenta como fallo del probe; un 404 por una ruta que no existe basta para marcar Unhealthy." },
        { id: "politica-no-instruccion", text: "runAsNonRoot: true es una política de admisión, no una instrucción que cambie cómo arranca la imagen: si la imagen no soporta ejecutarse sin root, hay que cambiar de imagen (o fijar runAsUser con una imagen que sí lo soporte), no solo «forzar» el flag (lección citada en hallazgos.md, Reto 03)." },
      ],
      tests: [
        "kubectl describe pod <pod> → Events (Unhealthy / CreateContainerConfigError)",
        "kubectl get pods (RESTARTS creciendo vs. 0/1 sin arrancar)",
        "curl <ruta del probe> dentro del Pod o con kubectl exec, para confirmar el código real",
      ],
      sources: [
        "Fundamentos-Kubernetes/semana-05-operacion-seguridad/2.reto-roto/01-liveness-probe-ruta-rota.yaml",
        "Fundamentos-Kubernetes/semana-05-operacion-seguridad/2.reto-roto/03-security-context-root-bloqueado.yaml",
        "Fundamentos-Kubernetes/semana-05-operacion-seguridad/2.reto-roto/README.md",
        "kubecafe-qa/docs/semana-05/hallazgos.md (Retos 01 y 03; corridas reales contra el clúster kind-kubecafe2)",
        `${K8S}/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/`,
      ],
      machines: [
        {
          id: "probe", type: "semaphore", lights: 3,
          title: "El liveness probe falla cada vez",
          text: "kubelet llama a la ruta del probe en cada intervalo; una ruta que no existe responde 404, fuera del rango de éxito (200-399).",
          sub: [
            { t: "GET /ruta-inexistente-999", d: "livenessProbe.httpGet.path apunta a una ruta que nginx no tiene." },
            { t: "404, fuera de 200-399", d: "Cualquier código fuera de ese rango cuenta como fallo del probe (kubernetes.io)." },
            { t: "Unhealthy → Killing → reinicia", d: "Tras fallar el umbral configurado, kubelet mata y reinicia el contenedor." },
          ],
        },
        {
          id: "securitycontext", type: "lock", text: "CreateContainerConfigError (no CrashLoopBackOff)",
          title: "runAsNonRoot bloquea el arranque",
          sub: [
            { t: "runAsNonRoot: true", d: "El Pod exige que el contenedor NO corra como root." },
            { t: "nginx:alpine arranca como root", d: "La imagen por defecto corre su proceso como UID 0." },
            { t: "El contenedor nunca arranca", d: "kubelet lo bloquea antes de crearlo: CreateContainerConfigError, sin reinicios." },
          ],
        },
        {
          id: "fix", type: "checklist", items: ["ruta del probe corregida", "imagen sin privilegios o runAsUser"],
          title: "Corrige cada causa por separado",
          text: "Son dos retos distintos con dos arreglos distintos.",
          sub: [
            { t: "livenessProbe.httpGet.path → /", d: "La ruta real que nginx sí responde con 200.", flow: ["probe", "fix"] },
            { t: "Imagen sin privilegios o runAsUser", d: "Cambiar a nginxinc/nginx-unprivileged:alpine (puerto 8080), o fijar runAsUser con una imagen compatible.", flow: ["securitycontext", "fix"] },
          ],
        },
      ],
    },
  ],
};
