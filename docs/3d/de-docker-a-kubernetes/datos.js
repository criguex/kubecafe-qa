// De Docker a Kubernetes — con la mirada de calidad (QA)
// Workshop "De Cero a Capitán en Kubernetes" (Cloud Native Medellín), analogía KubeCafé.
//
// FUENTES (resumen; cada etapa repite la suya):
//   - Curso: ~/Projects/Fundamentos-Kubernetes (README.md, recursos/de-un-tinto-a-kubernetes.md,
//     semana-00 a semana-05 y sus 2.reto-roto/, recursos/guia-trivy-seguridad.md,
//     recursos/guia-harbor-registry.md, recursos/cheatsheet-kubectl.md).
//   - Documentación oficial: kubernetes.io (es) y docs.docker.com.
//   - Dos herramientas de industria que NO aparecen en el material del curso (hadolint, kubeconform)
//     se agregan aquí como ejemplo de la mirada QA; están marcadas como tal en su propia ficha.
//
// HONESTIDAD: el nombre del microservicio (`kubecafe-api`), los hashes, IPs, réplicas puntuales y
// nombres de Pods son ILUSTRATIVOS (sirven para contar una sola historia de punta a punta). Los
// mensajes de error, comandos, nombres de campos y citas textuales SÍ son reales del curso o de la
// documentación oficial, con su archivo o URL en cada ficha. Dos avisos (`caveat`) están marcados
// explícitamente donde la figura supone algo que el curso no muestra tal cual (etcd de un solo nodo
// en Kind vs. clúster Raid de producción; los límites reales de `--dry-run=server`).

const K8S_ES = "https://kubernetes.io/es/docs";
const K8S = "https://kubernetes.io/docs";

export default {
  title: "De Docker a Kubernetes",
  subtitle: "La mirada QA · workshop «De Cero a Capitán en Kubernetes» · Cloud Native Medellín",
  lang: "es",
  intro:
    "Ocho estaciones, una por etapa: de `docker build` a que un `curl` real responda 200 OK. " +
    "Cada sala tiene su propia máquina — el tostador que apila capas, la bodega que sella y escanea, " +
    "la caja que valida el YAML, el libro contable, el despachador, el barista, el supervisor y el " +
    "mesero con la recepción — y entre etapas hay un punto de control que dice QUÉ VALIDA QA antes de " +
    "dejar pasar el pedido. Pasa el puntero por una pieza para ver su ficha; haz clic para entrar. " +
    "El botón «flujo completo» recorre las ocho etapas hasta el `curl` final. Los comandos, mensajes " +
    "de error y citas vienen del material del taller (semana 00 a 05) o de la documentación oficial; " +
    "lo marcado como ilustrativo son nombres, cifras o hashes de ejemplo.",
  numbers: [
    "<b>8</b> etapas y <b>8</b> puntos de control, de <code>docker build</code> al <code>curl</code> final.",
    "Los retos rotos citados (<code>ImagePullBackOff</code>, <code>CrashLoopBackOff</code>, <code>Pending</code>, selector roto, <code>targetPort</code> mal escrito, <code>OOMKilled</code>...) son reales de las semanas 00 a 05 del taller.",
    "Nombres de Pods, hashes de ReplicaSet, IPs y réplicas puntuales son <b>ilustrativos</b>: cuentan una sola historia para ver el flujo completo.",
  ],
  sources: [
    "Fundamentos-Kubernetes/recursos/de-un-tinto-a-kubernetes.md (analogía KubeCafé, tabla maestra de correspondencia)",
    "Fundamentos-Kubernetes/README.md",
    "Fundamentos-Kubernetes/semana-00-fundamentos-docker/README.md y 2.reto-roto/README.md",
    "Fundamentos-Kubernetes/semana-01-arquitectura/README.md, 1.ejemplos/README.md y 2.reto-roto/*.yaml",
    "Fundamentos-Kubernetes/semana-02-deployments/README.md y 2.reto-roto/*.yaml",
    "Fundamentos-Kubernetes/semana-03-services-gateway/README.md y 2.reto-roto/*.yaml",
    "Fundamentos-Kubernetes/semana-05-operacion-seguridad/README.md, 1.ejemplos/README.md y 2.reto-roto/*.yaml",
    "Fundamentos-Kubernetes/recursos/guia-trivy-seguridad.md",
    "Fundamentos-Kubernetes/recursos/guia-harbor-registry.md",
    "Fundamentos-Kubernetes/recursos/cheatsheet-kubectl.md",
    `${K8S_ES}/concepts/overview/components/ (Componentes de la arquitectura de Kubernetes)`,
    `${K8S_ES}/concepts/workloads/controllers/deployment/`,
    `${K8S_ES}/concepts/services-networking/service/`,
    "https://gateway-api.sigs.k8s.io/",
    `${K8S_ES}/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/`,
    "https://docs.docker.com/develop/develop-images/dockerfile_best-practices/",
    "https://github.com/hadolint/hadolint (herramienta de industria, no está en el material del curso)",
    "https://github.com/yannh/kubeconform (herramienta de industria, no está en el material del curso)",
    "explain-in-3d/docs/metaforas-y-semantica.md (biblioteca de metáforas KubeCafé reutilizada en esta figura, con la fuente de cada fila)",
  ],
  ui: {
    overview: "Resumen", compare: "Comparar", step: "Paso", of: "de",
    topView: "Vista superior (T)", isoView: "Isométrica (I)", guided: "Cámara guiada (G)",
    pause: "Pausa", play: "Reproducir",
    help: "Arrastra: orbita · rueda: acerca · clic derecho: desplaza · clic en una pieza: entra · ← →: pasos · Esc: volver",
    hoverStation: "clic para entrar", noGate: "sin punto de control", gateApprove: "revisado",
    leaves: "Pasa sin punto de control", leavesText: "Va directo a la siguiente etapa.",
    lineHint: "pasa el puntero por una estación y haz clic para entrar",
    steps: "Pasos", sheet: "Ficha de la etapa", issues: "Qué puede fallar",
    tests: "Qué valida QA aquí", sources: "Fuentes",
    skipped: "En esta corrida de referencia esta etapa no se usó.",
    socket: "Historial", opens: "El narrador abre la etapa", opensText: "Presenta la etapa y espera la señal de inicio.",
    stageOf: "Etapa", flow: "▶ Flujo completo (F)", stopFlow: "Detener flujo (F)", thread: "Hilo",
    approvedBy: "revisado por", passed: "pasó", done: "Hecho", noGateDone: "Sin punto de control",
    next: "Siguiente", end: "Fin del hilo",
    flowStart: "El pedido entra a la línea. Cada punto de control se asume aprobado para poder seguir el hilo hasta el final.",
    flowEnd: "El pedido llegó al final de la línea: el cliente recibe su café.",
    speed: "Velocidad", lower: "menos es mejor", higher: "más es mejor", best: "mejor",
    none: "sin comparación posible", numbers: "La corrida en números", before: "Antes de leer los podios",
    history: "Historial por elemento", costs: "Costos", beforeCosts: "Antes de leer las barras",
  },
  stages: [
    // ───────────────────────────── 1. Dockerfile → docker build ─────────────────────────────
    {
      key: "build", name: "Construir la imagen (Dockerfile → docker build)",
      summary: "El Dockerfile es la receta exacta del tostador: docker build apila sus instrucciones en capas de solo lectura, en orden, hasta formar una imagen inmutable.",
      approved: "kubecafe-api:v1 construida: 7 capas (FROM fijado, usuario no-root creado, COPY --chown, ENV, USER, HEALTHCHECK, CMD en forma exec); hadolint y trivy config sin hallazgos bloqueantes (ilustrativo: la cuenta de capas es de ejemplo).",
      gate: {
        id: "hadolint_build", approver: "pipeline CI / QA", knob: "square",
        title: "hadolint + trivy config",
        reviews: "hadolint sobre el Dockerfile (imagen base fijada, sin :latest, USER no root, forma exec en CMD) y trivy config (malas configuraciones de IaC); sin los dos limpios la imagen no pasa a etiquetarse.",
      },
      facts: [
        { label: "Analogía del curso", value: "Dockerfile = receta del tostador · imagen = bolsa de café sellada al vacío" },
        { label: "Buena práctica citada", value: "Usuario no-root: RUN adduser -u 10001 -S appuser; USER appuser" },
        { label: "Buena práctica citada", value: "Tags fijados: FROM python:3.12-alpine, nunca FROM python:latest" },
        { label: "Ejemplo real del curso", value: "semana-00/1.ejemplos/02-app-python-api/Dockerfile: addgroup -g 10001, COPY --chown, HEALTHCHECK, CMD [\"python\",\"app.py\"]" },
      ],
      issues: [
        { id: "pid1-background", text: "Reto 01 (01-dockerfile-roto): el proceso principal no corre en primer plano (PID 1) y el contenedor se apaga solo al segundo de arrancar." },
        { id: "env-faltante", text: "Reto 02 (02-variable-entorno-faltante): falta una ENV requerida por la app; el contenedor termina con Exited (1)." },
        { id: "root-user", text: "Reto 03 (03-contenedor-como-root/Dockerfile): no se declara USER; `docker run --rm <img> whoami` responde root (UID 0). En un clúster con runAsNonRoot esto falla más adelante con CreateContainerConfigError (ver etapa 6)." },
        { id: "dockerignore", text: "Reto 04 (04-dockerignore-y-archivos-secretos): sin .dockerignore, un COPY . . empaqueta un .env con credenciales dentro de las capas públicas de la imagen." },
        { id: "bind-localhost", text: "Reto 05 (05-puerto-y-host-desalineado): la app escucha en 127.0.0.1 en vez de 0.0.0.0, o el puerto interno no coincide con el mapeo; curl responde Connection refused / Empty reply." },
      ],
      tests: [
        "hadolint Dockerfile (ilustrativo: herramienta de industria que no está en el material del curso)",
        "trivy config semana-00-fundamentos-docker/1.ejemplos/02-app-python-api/Dockerfile",
        "docker build -t kubecafe-api:v1 .",
        "docker run --rm kubecafe-api:v1 whoami   # UID distinto de 0",
        "docker ps -a   &&   docker logs <id>   # el proceso debe seguir Up, no Exited",
      ],
      sources: [
        "Fundamentos-Kubernetes/semana-00-fundamentos-docker/README.md (tabla de 7 buenas prácticas y diccionario de síntomas)",
        "Fundamentos-Kubernetes/semana-00-fundamentos-docker/2.reto-roto/README.md",
        "Fundamentos-Kubernetes/semana-00-fundamentos-docker/1.ejemplos/02-app-python-api/Dockerfile",
        "Fundamentos-Kubernetes/recursos/guia-trivy-seguridad.md (sección 5: auditar el Dockerfile)",
        "https://docs.docker.com/develop/develop-images/dockerfile_best-practices/",
        "https://github.com/hadolint/hadolint (ilustrativo: no está en el material del curso)",
      ],
      machines: [
        {
          id: "inputs", type: "inputs", docs: 2,
          title: "Código fuente + Dockerfile", text: "El grano verde (app.py) y la receta del tostador (Dockerfile) llegan a la línea de build.",
          sub: [
            { t: "Llega el código", d: "app.py / index.html: la lógica de negocio, cruda todavía." },
            { t: "Llega la receta", d: "El Dockerfile: FROM, RUN, COPY, ENV, USER, HEALTHCHECK, CMD." },
          ],
        },
        {
          id: "imagen", type: "stack", sheets: 7, label: "kubecafe-api:v1",
          title: "Tostador: las capas se apilan (docker build)",
          text: "Cada instrucción del Dockerfile agrega una capa de solo lectura; el resultado es inmutable, como una bolsa sellada al vacío.",
          sub: [
            { t: "FROM python:3.12-alpine", d: "Imagen base fijada (pinned tag), no :latest.", flow: ["inputs", "imagen"] },
            { t: "RUN addgroup/adduser", d: "Crea appuser con UID/GID 10001 (usuario sin privilegios)." },
            { t: "COPY --chown=appuser:appgroup", d: "Copia el código asignando su propiedad al usuario no-root." },
            { t: "ENV + EXPOSE + HEALTHCHECK", d: "Variables por defecto, puerto documentado y verificación de salud." },
            { t: "USER appuser", d: "A partir de aquí la imagen ya no corre como root." },
            { t: "CMD [\"python\",\"app.py\"] (forma exec)", d: "El proceso queda en PID 1 y recibe señales (SIGTERM) para apagarse limpio." },
          ],
        },
        {
          id: "lint", type: "flags", count: 4,
          title: "hadolint + trivy config",
          text: "Audita el Dockerfile antes de construir de verdad: tag fijado, USER no-root, --chown correcto, CMD en forma exec.",
          sub: [
            { t: "Tag fijado", d: "Rechaza FROM *:latest.", flow: ["imagen", "lint"] },
            { t: "Usuario no-root", d: "Exige una línea USER distinta de root." },
            { t: "Sin secretos copiados", d: "Si falta .dockerignore y hay COPY . ., lo marca." },
          ],
        },
      ],
    },

    // ───────────────────────────── 2. Imagen OCI → Registro ─────────────────────────────
    {
      key: "registry", name: "Imagen OCI → Registro (Harbor)",
      summary: "La bolsa sellada se etiqueta, se escanea en busca de CVEs y se publica en la bodega mayorista (Harbor); solo entonces el clúster podrá descargarla.",
      approved: "kubecafe-api@sha256:3f0c… publicada en harbor.local/kubecafe/kubecafe-api:v1 — 0 CVEs CRITICAL/HIGH sin parche, digest inmutable asignado (ilustrativo: el hash y el conteo de CVEs son de ejemplo).",
      gate: {
        id: "registry_scan", approver: "Harbor (política del proyecto) + QA", knob: "square",
        title: "trivy image + política de Harbor",
        reviews: "trivy image --severity HIGH,CRITICAL sin hallazgos sin parche y digest sha256 generado; si Harbor tiene activada la política de prevención, bloquea el pull de cualquier imagen que la incumpla.",
      },
      facts: [
        { label: "Analogía KubeCafé (tabla oficial)", value: "Registry (Harbor / Hub) = bodega mayorista: catálogo central donde se almacenan, versionan y escanean las bolsas selladas" },
        { label: "Nomenclatura OCI", value: "<servidor-harbor>/<proyecto>/<imagen>:<tag>, p. ej. harbor.local:8080/kubecafe/kubecafe-api:v1" },
        { label: "Mensaje real de bloqueo", value: "\"Error response from daemon: unknown: The image is vulnerable and cannot be pulled according to the project policy.\"" },
        { label: "Experimento del curso (Alpine vs. Debian)", value: "python:3.12 (~1.0 GB): 15–30+ CVEs críticas/altas · python:3.12-alpine (~50 MB): 0 CVEs (comparación ilustrativa tal como la presenta el curso)" },
        { label: "Credenciales en el clúster", value: "kubectl create secret docker-registry + imagePullSecrets en el Pod" },
      ],
      issues: [
        { id: "tag-inexistente", text: "Reto 01 Semana 1 (01-pod-con-errores.yaml): la imagen nginx:version-fantasma-999 no existe en el registro; el kubelet, más adelante, no podrá descargarla (ImagePullBackOff / ErrImagePull, ver etapa 6)." },
        { id: "politica-bloqueo", text: "Si el escaneo de Trivy encuentra CVEs por encima del umbral configurado, Harbor rechaza el pull aunque el push haya tenido éxito: el despliegue nunca llega a la etapa 3." },
        { id: "credenciales-robot", text: "Sin un Secret docker-registry válido (cuenta robot), el kubelet recibe 401/403 al intentar el pull desde un registro privado." },
      ],
      tests: [
        "trivy image --severity HIGH,CRITICAL kubecafe-api:v1",
        "trivy image --ignore-unfixed --severity HIGH,CRITICAL kubecafe-api:v1",
        "docker tag kubecafe-api:v1 harbor.local:8080/kubecafe/kubecafe-api:v1  &&  docker push …",
        "docker inspect --format '{{index .RepoDigests 0}}' kubecafe-api:v1   # obtiene el digest sha256",
      ],
      sources: [
        "Fundamentos-Kubernetes/recursos/guia-trivy-seguridad.md",
        "Fundamentos-Kubernetes/recursos/guia-harbor-registry.md (política de prevención, cuentas robot, mensaje de bloqueo)",
        "Fundamentos-Kubernetes/semana-01-arquitectura/2.reto-roto/01-pod-con-errores.yaml",
        "Fundamentos-Kubernetes/semana-00-fundamentos-docker/README.md (diagrama Dockerfile → Imagen OCI → Registry)",
      ],
      machines: [
        {
          id: "empaque", type: "assembler", crates: 3,
          title: "Harbor: etiqueta y publica (docker tag + push)",
          text: "Etiqueta, empaca y sube la bolsa sellada al registro con una cuenta robot (no con la contraseña personal).",
          sub: [
            { t: "docker tag", d: "harbor.local:8080/kubecafe/kubecafe-api:v1." },
            { t: "docker login con robot$…", d: "Autenticación con una cuenta robot de permisos mínimos." },
            { t: "docker push", d: "Sube las capas nuevas; Harbor asigna el digest sha256 inmutable." },
          ],
        },
        {
          id: "scanner", type: "scanner", modules: 18,
          title: "Escáner Trivy (scan on push)",
          text: "Trivy revisa cada capa del sistema operativo y cada dependencia buscando CVEs; la política del proyecto puede bloquear el pull si hay CRITICAL/HIGH sin parche.",
          sub: [
            { t: "Escanea capas", d: "Paquetes del SO y dependencias de la app.", flow: ["empaque", "scanner"] },
            { t: "Aplica la política", d: "Si supera el umbral configurado, Harbor rechaza futuros pull." },
          ],
        },
      ],
    },

    // ───────────────────────────── 3. kubectl apply → kube-apiserver ─────────────────────────────
    {
      key: "apiserver", name: "kubectl apply → kube-apiserver",
      summary: "La ventanilla única: todo pedido (kubectl) entra por aquí. Autentica quién pregunta, autoriza por RBAC, corre los admission controllers y valida el esquema antes de anotar nada en el libro contable.",
      approved: "Deployment kubecafe-api aceptado: autenticado, autorizado por RBAC, admitido y con esquema OpenAPI válido (ilustrativo: el nombre exacto del Deployment es de ejemplo).",
      caveat: "`kubectl apply --dry-run=server` valida contra el API Server real sin persistir en etcd, pero no es garantía absoluta: la bitácora de un asistente del curso (aportes-comunidad/soluciones-retos/eandreaja/semana-03/03-nodeport-fuera-de-rango/README.md) registró que un nodePort fuera del rango 30000-32767 pasó el dry-run=server y solo el apply real lo rechazó. Es un hallazgo de un estudiante, no una garantía documentada oficialmente; se deja aquí como aviso, no como regla.",
      gate: {
        id: "apiserver_admission", approver: "kube-apiserver", knob: "square",
        title: "dry-run=server + kubeconform",
        reviews: "kubectl apply --dry-run=server (valida esquema, RBAC, cuotas y admission controllers sin escribir en etcd) y, antes de eso, kubeconform contra el esquema oficial de Kubernetes.",
      },
      facts: [
        { label: "Analogía KubeCafé (tabla oficial)", value: "kube-apiserver = caja / mostrador: ventanilla única donde entran y se validan todos los pedidos (kubectl)" },
        { label: "Modo imperativo vs. declarativo", value: "k run (orden verbal) vs. k apply -f (formulario impreso); este curso usa casi siempre el declarativo" },
        { label: "dry-run=client", value: "Simula localmente, sin tocar el clúster; sirve para generar la plantilla YAML" },
        { label: "dry-run=server", value: "Envía la petición al API Server real: valida permisos RBAC, cuotas y admission controllers, pero no persiste el objeto en etcd" },
        { label: "Cadena de admisión", value: "Autenticación → Autorización (RBAC) → Admission Controllers → Validación de esquema" },
      ],
      issues: [
        { id: "yaml-sintaxis", text: "Reto 04 Semana 1 (04-pod-yaml-molesto.yaml): apiVersion: v2 inválido e imaeg: (typo) en vez de image; el apiserver rechaza el apply de inmediato por esquema." },
        { id: "selector-no-coincide", text: "Reto 01 Semana 2 (01-deployment-selector-roto.yaml): spec.selector.matchLabels no coincide con template.metadata.labels; el apiserver rechaza el Deployment con \"The Deployment is invalid: spec.template.metadata.labels: Invalid value: ... selector does not match template labels\" — se detecta aquí, no en el ReplicaSet (etapa 7)." },
        { id: "apiversion-indentacion", text: "Reto 04 Semana 2 (04-deployment-yaml-identacion.yaml): apiVersion obsoleto (v1) e indentación rota en template.spec; falla la validación de esquema." },
        { id: "dry-run-no-garantiza", text: "El dry-run=server no siempre detecta todo: un nodePort fuera de rango pasó el dry-run y solo falló en el apply real (ver caveat de esta etapa)." },
      ],
      tests: [
        "kubectl apply -f deployment.yaml --dry-run=server",
        "kubeconform -summary -kubernetes-version 1.31 deployment.yaml   (ilustrativo: herramienta de industria que no está en el material del curso)",
        "kubectl explain deployment.spec --recursive | head -n 40",
        "kubectl auth can-i create deployments --as=<usuario-o-serviceaccount>",
      ],
      sources: [
        "Fundamentos-Kubernetes/semana-01-arquitectura/1.ejemplos/README.md (sección 3: --dry-run=client vs. --dry-run=server)",
        "Fundamentos-Kubernetes/semana-01-arquitectura/2.reto-roto/04-pod-yaml-molesto.yaml",
        "Fundamentos-Kubernetes/semana-02-deployments/2.reto-roto/01-deployment-selector-roto.yaml y 04-deployment-yaml-identacion.yaml",
        "Fundamentos-Kubernetes/aportes-comunidad/soluciones-retos/eandreaja/semana-03/03-nodeport-fuera-de-rango/README.md (hallazgo de un asistente, citado en el caveat)",
        "Fundamentos-Kubernetes/recursos/cheatsheet-kubectl.md",
        `${K8S_ES}/concepts/overview/components/ (kube-apiserver)`,
        "https://github.com/yannh/kubeconform (ilustrativo: no está en el material del curso)",
      ],
      machines: [
        {
          id: "pedido", type: "inputs", docs: 1,
          title: "Orden de pedido (kubectl apply -f deployment.yaml)",
          text: "El manifiesto .yaml llega a la ventanilla única: la especificación declarativa de lo que se quiere desplegar.",
          sub: [{ t: "Llega el YAML", d: "kubectl apply -f deployment.yaml, o -f carpeta/ completa." }],
        },
        {
          id: "caja", type: "sorter", bins: ["aceptado", "rechazado"],
          title: "kube-apiserver: autentica y valida",
          text: "Ventanilla única: autentica, autoriza por RBAC, corre los admission controllers y valida el esquema antes de escribir en el libro contable.",
          sub: [
            { t: "Autentica", d: "¿Quién firma el pedido? Certificado, token o ServiceAccount.", flow: ["pedido", "caja"] },
            { t: "Autoriza por RBAC", d: "¿Ese usuario puede crear Deployments en este namespace?" },
            { t: "Valida el esquema", d: "Campos, tipos y estructura contra el OpenAPI de Kubernetes." },
          ],
        },
        {
          id: "admision", type: "checklist",
          items: ["autenticación", "autorización (RBAC)", "admission controllers", "esquema OpenAPI"],
          title: "Cadena de admisión",
          text: "Los cuatro filtros que corre el API Server antes de aceptar cualquier objeto, en orden.",
          sub: [{ t: "Los cuatro pasan en orden", d: "Si uno falla, el apply se rechaza sin tocar etcd.", flow: ["caja", "admision"] }],
        },
      ],
    },

    // ───────────────────────────── 4. etcd ─────────────────────────────
    {
      key: "etcd", name: "etcd: el libro contable del estado deseado",
      summary: "Una vez admitido, el objeto se escribe en etcd: el registro llave-valor único e inmutable de todo lo que debería estar corriendo.",
      approved: "Estado deseado escrito en etcd: Deployment kubecafe-api, 3 réplicas, imagen v1 (ilustrativo: cifras de ejemplo).",
      caveat: "En los laboratorios de este taller (Kind, clúster local) etcd corre como una sola instancia dentro del nodo de control-plane. El dato de un clúster de 3 o 5 miembros con consenso Raft para alta disponibilidad es documentación oficial de Kubernetes para producción, no lo que este curso levanta en el laboratorio local.",
      gate: {
        id: "etcd_commit", approver: "etcd (quorum Raft)", knob: "round",
        title: "Escritura confirmada en etcd",
        reviews: "El objeto queda persistido como la única fuente de verdad del estado deseado; sin quorum, el apiserver no puede confirmar escrituras nuevas (las lecturas existentes pueden seguir sirviendo).",
      },
      facts: [
        { label: "Analogía KubeCafé (tabla oficial)", value: "etcd = libro contable: registro absoluto, oficial e inmutable de todas las órdenes y el estado de las mesas" },
        { label: "Qué es", value: "Base de datos llave-valor distribuida; guarda todo el estado del clúster (objetos, configuración, estado)" },
        { label: "Quién lo lee", value: "Solo el kube-apiserver habla directo con etcd; el resto de componentes observan (watch) al apiserver" },
        { label: "Producción (oficial, no este laboratorio)", value: "Kubernetes recomienda 3 o 5 miembros con consenso Raft para tolerar la caída de uno sin perder quorum" },
      ],
      issues: [
        { id: "sin-quorum", text: "Si etcd pierde el quorum (mayoría de miembros sanos), el apiserver deja de poder confirmar escrituras nuevas; el clúster puede seguir sirviendo lecturas en caché por un tiempo, pero ningún kubectl apply nuevo se persiste. No hay un reto roto de este curso que lo reproduzca; es comportamiento documentado oficialmente." },
      ],
      tests: [
        "kubectl get events --sort-by=.lastTimestamp   # qué se escribió realmente y cuándo",
        "kubectl get deployment kubecafe-api -o yaml   # lo que etcd terminó guardando, vía el apiserver",
        "kubectl get componentstatuses   (deprecado) / endpoint oficial /healthz/etcd del apiserver",
      ],
      sources: [
        "Fundamentos-Kubernetes/recursos/de-un-tinto-a-kubernetes.md (etcd = Libro contable)",
        "Fundamentos-Kubernetes/semana-01-arquitectura/README.md (paso 2: \"La Caja la anota en el Libro Contable (etcd)\")",
        "Fundamentos-Kubernetes/recursos/cheatsheet-kubectl.md",
        `${K8S_ES}/concepts/overview/components/ (etcd)`,
      ],
      machines: [
        {
          id: "libro", type: "map", rows: 5,
          title: "etcd: libro contable",
          text: "Cada escritura aceptada por la Caja queda anotada como una línea nueva: Deployment, ReplicaSet, Pod spec, ConfigMap, Secret.",
          sub: [
            { t: "Anota el Deployment", d: "Réplicas deseadas, imagen, estrategia de actualización." },
            { t: "Anota objetos relacionados", d: "ReplicaSet, referencias a ConfigMap y Secret." },
          ],
        },
        {
          id: "raft", type: "connectors", teams: ["etcd-1", "etcd-2", "etcd-3"],
          title: "Quorum por consenso Raft (producción)",
          text: "En producción, 3 o 5 miembros se mantienen de acuerdo entre sí; si uno cae, los demás siguen confirmando escrituras. (Este laboratorio local corre un solo etcd: ver el aviso de esta etapa.)",
          sub: [{ t: "Los miembros se sincronizan", d: "Cada escritura necesita la mayoría de votos antes de confirmarse.", flow: ["libro", "raft"] }],
        },
      ],
    },

    // ───────────────────────────── 5. kube-scheduler ─────────────────────────────
    {
      key: "scheduler", name: "kube-scheduler: el despachador de mesas",
      summary: "Revisa qué mesa de barismo (Worker Node) tiene cafetera (CPU) y agua (RAM) libres, y que ninguna tenga un taint sin tolerancia, antes de asignar la bandeja.",
      approved: "Pod kubecafe-api-7d4f9b8c-x2z1p asignado al Worker Node mesa-sur: 200m CPU / 128Mi RAM libres, sin taints bloqueantes (ilustrativo).",
      gate: {
        id: "scheduler_bind", approver: "kube-scheduler", knob: "round",
        title: "bind a un nodo apto",
        reviews: "El Pod solo se liga (bind) a un nodo que cumpla sus resources.requests y no tenga un taint sin tolerancia correspondiente.",
      },
      facts: [
        { label: "Analogía KubeCafé (tabla oficial)", value: "kube-scheduler = despachador de mesas: revisa qué mesa de barismo tiene cafetera y agua libres para asignar la bandeja" },
        { label: "Qué filtra", value: "resources.requests (CPU/RAM mínimos garantizados) y taints/tolerations de cada nodo" },
        { label: "Qué NO hace", value: "El scheduler no arranca contenedores: solo decide y anota en qué nodo debería vivir el Pod" },
        { label: "Diagnóstico", value: "kubectl describe pod muestra en Events por qué un nodo fue descartado (p. ej. Insufficient cpu)" },
      ],
      issues: [
        { id: "pending-insufficient-cpu", text: "Reto 03 Semana 1 (03-pod-pendiente-infinito.yaml): pide 64 CPU y 500Gi de RAM; ningún Worker Node del laboratorio tiene esa capacidad. El Pod queda en Pending indefinidamente con \"Insufficient cpu\" en Events." },
        { id: "taint-sin-tolerar", text: "Un nodo con un taint (p. ej. reservado para IA/GPU) descarta cualquier Pod que no declare la toleration correspondiente, aunque le sobren recursos." },
      ],
      tests: [
        "kubectl describe pod <nombre>   # bloque Events al final: por qué cada nodo fue descartado",
        "kubectl get nodes -o wide",
        "kubectl top nodes   (requiere metrics-server)",
      ],
      sources: [
        "Fundamentos-Kubernetes/semana-01-arquitectura/README.md (diccionario de estados: Pending)",
        "Fundamentos-Kubernetes/semana-01-arquitectura/2.reto-roto/03-pod-pendiente-infinito.yaml",
        `${K8S_ES}/concepts/overview/components/ (kube-scheduler)`,
      ],
      machines: [
        {
          id: "mesas", type: "board",
          groups: [{ count: 10 }, { count: 6, kind: "grey" }], pins: 1,
          title: "Mesas de barismo: CPU/RAM disponible",
          text: "El Despachador revisa cuánta cafetera (CPU) y agua (RAM) libre tiene cada mesa antes de asignar la bandeja; las casillas grises son mesas sin espacio o con un taint sin tolerar.",
          sub: [
            { t: "Filtra por recursos", d: "Descarta nodos sin los CPU/RAM solicitados." },
            { t: "Filtra por taints", d: "Descarta nodos reservados sin la toleration correspondiente." },
            { t: "Asigna (bind)", d: "El pin cae sobre la mesa elegida: mesa-sur." },
          ],
        },
        {
          id: "pending", type: "lock",
          title: "Pending: Insufficient cpu",
          text: "Pending: si ninguna mesa tiene las cafeteras libres que pide el pedido, este queda en sala de espera indefinidamente (no es un error del YAML: el esquema es válido, solo no hay dónde ponerlo).",
          sub: [{ t: "Ninguna mesa alcanza", d: "64 CPU solicitados, ninguna mesa libre los tiene.", flow: ["mesas", "pending"] }],
        },
      ],
    },

    // ───────────────────────────── 6. kubelet + containerd (Worker) ─────────────────────────────
    {
      key: "kubelet", name: "kubelet + containerd en el Worker: el barista",
      summary: "El barista de esa mesa va a la bodega (containerd hace el pull de la imagen), enciende la máquina (arranca el contenedor) y prueba la bebida antes de servirla (probes) antes de avisar que la bandeja está lista.",
      approved: "Pod kubecafe-api-7d4f9b8c-x2z1p en estado Running y Ready 1/1: imagen descargada, contenedor arrancado, startupProbe y readinessProbe en verde (ilustrativo).",
      gate: {
        id: "kubelet_ready", approver: "kubelet (probes)", knob: "round",
        title: "Running + Ready 1/1",
        reviews: "Running + Ready 1/1: readinessProbe en verde y el Pod aparece Ready:true, Serving:true en el EndpointSlice del Service.",
      },
      facts: [
        { label: "Analogía KubeCafé (tabla oficial)", value: "kubelet = barista de la mesa: recibe órdenes de la gerencia, prepara la bandeja y vigila que las tazas no se enfríen" },
        { label: "startupProbe", value: "Protege apps lentas al arrancar; mientras no pase, no corren ni readiness ni liveness" },
        { label: "readinessProbe", value: "Decide si el Pod entra al EndpointSlice (recibe tráfico); si falla, Kubernetes NO reinicia el contenedor, solo lo saca de la lista de tráfico" },
        { label: "livenessProbe", value: "Si falla 3 veces seguidas, Kubernetes mata y reinicia el contenedor (Killing container)" },
        { label: "OOMKilled", value: "Si el contenedor supera resources.limits.memory, el kernel lo mata al instante: Exit Code 137 (señal SIGKILL = 128+9)" },
      ],
      issues: [
        { id: "image-pull-backoff", text: "Reto 01 Semana 1 (01-pod-con-errores.yaml): nginx:version-fantasma-999 no existe en el registro (ver etapa 2); el kubelet no logra el pull → ImagePullBackOff / ErrImagePull." },
        { id: "crashloop-backoff", text: "Reto 02 Semana 1 (02-pod-crashloop.yaml): el comando tiene un typo (\"echho\"); el proceso principal falla al arrancar una y otra vez → CrashLoopBackOff." },
        { id: "liveness-ruta-rota", text: "Reto 01 Semana 5 (01-liveness-probe-ruta-rota.yaml): livenessProbe.httpGet.path apunta a una ruta que no existe (404); Nginx sigue sano en '/' pero la sonda lo reinicia igual (Unhealthy, reinicios continuos)." },
        { id: "oomkilled", text: "Reto 02 Semana 5 (02-pod-oomkilled-limite-bajo.yaml): el proceso necesita ~24Mi pero limits.memory está en 8Mi; el contenedor muere con OOMKilled (Exit Code 137)." },
        { id: "root-bloqueado", text: "Reto 03 Semana 5 (03-security-context-root-bloqueado.yaml): si la imagen no declaró USER no-root (ver etapa 1) y el Pod exige runAsNonRoot, el contenedor ni siquiera arranca: CreateContainerConfigError (\"container has runAsNonRoot and image will run as root\")." },
      ],
      tests: [
        "kubectl describe pod <nombre>   # Events: Pulling, Pulled, Created, Started / Unhealthy",
        "kubectl logs <nombre> --previous   # qué gritó el contenedor antes de reiniciar",
        "kubectl get endpointslices -l kubernetes.io/service-name=<svc>   # Ready:true, Serving:true",
        "kubectl describe pod … | grep -A 8 'Last State'   # Reason: OOMKilled, Exit Code: 137",
      ],
      sources: [
        "Fundamentos-Kubernetes/semana-01-arquitectura/2.reto-roto/01-pod-con-errores.yaml y 02-pod-crashloop.yaml",
        "Fundamentos-Kubernetes/semana-05-operacion-seguridad/2.reto-roto/01-liveness-probe-ruta-rota.yaml, 02-pod-oomkilled-limite-bajo.yaml y 03-security-context-root-bloqueado.yaml",
        "Fundamentos-Kubernetes/semana-05-operacion-seguridad/1.ejemplos/README.md (Lab 1: Probes, Lab 2: OOMKilled)",
        `${K8S_ES}/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/`,
      ],
      machines: [
        {
          id: "barista", type: "vessel", level: 0.85, bubbles: 6, label: "kubecafe-api",
          title: "kubelet + containerd: pull y arranque",
          text: "El barista va a la bodega (containerd hace el pull de la imagen por digest), enciende la máquina (arranca el contenedor) y espera a que esté caliente antes de ofrecerlo.",
          sub: [
            { t: "containerd hace el pull", d: "Descarga la imagen por su digest desde Harbor." },
            { t: "Crea y arranca el contenedor", d: "containerd crea el contenedor; el proceso principal corre como appuser." },
            { t: "Espera el precalentamiento", d: "startupProbe da tiempo antes de activar las otras dos sondas." },
          ],
        },
        {
          id: "termometro", type: "dial", value: 0.95,
          title: "Termómetro de calidad (probes)",
          text: "readinessProbe decide si entra al EndpointSlice; livenessProbe reinicia el contenedor si deja de responder sano.",
          sub: [
            { t: "readinessProbe", d: "Si falla, sale del EndpointSlice sin reiniciar.", flow: ["barista", "termometro"] },
            { t: "livenessProbe", d: "Si falla 3 veces seguidas, Kubernetes reinicia el contenedor." },
          ],
        },
      ],
    },

    // ───────────────────────────── 7. Controller Manager / ReplicaSet ─────────────────────────────
    {
      key: "controller", name: "Controller Manager / ReplicaSet: el supervisor",
      summary: "El Supervisor de salón compara sin parar el libro contable (deseado) contra lo que de verdad corre (actual): si falta una bandeja, ordena preparar otra; si cambia la receta, la reemplaza bandeja por bandeja sin cerrar el local.",
      approved: "ReplicaSet reto-kubecafe-5699b9f4c5 mantiene 3/3 Pods Ready; rollout de v1 a v2 completado sin caídas (ilustrativo).",
      gate: {
        id: "controller_reconcile", approver: "kube-controller-manager", knob: "square",
        title: "Replicas Ready == Desired",
        reviews: "Replicas Ready == Replicas Desired; el rollout queda \"successfully rolled out\" o se revierte con rollout undo antes de darse por bueno.",
      },
      facts: [
        { label: "Analogía KubeCafé (tabla oficial)", value: "Controller Manager / ReplicaSet = supervisor de salón: vigila que todo coincida con el libro contable; si una taza se derrama, ordena otra al instante" },
        { label: "Jerarquía", value: "Deployment → ReplicaSet → Pods; el Deployment administra versiones y rollouts, el ReplicaSet cuenta réplicas" },
        { label: "Autorreparación citada", value: "\"El Controlador de Réplicas detectó que Actual: 2 != Desired: 3 y ordenó crear un nuevo Pod idéntico\"" },
        { label: "RollingUpdate", value: "maxSurge / maxUnavailable: reemplaza Pods de a poco, sin apagar el servicio completo" },
        { label: "Rollback", value: "kubectl rollout undo vuelve a la revisión anterior en segundos; los Pods viejos siguen vivos mientras el rollout nuevo está bloqueado" },
      ],
      issues: [
        { id: "selector-roto-recordatorio", text: "El selector roto de la Semana 2 (Reto 01) se rechaza en la etapa 3 (apiserver), no aquí: el ReplicaSet nunca llega a crearse con un selector inválido." },
        { id: "imagen-caida-rollback", text: "Reto 02 Semana 2 (02-deployment-imagen-caida-rollback.yaml): una imagen inexistente deja el Deployment en 0/3 READY; rollout status se bloquea pero los Pods viejos (si los había) siguen sirviendo tráfico — cero caídas — hasta el rollout undo." },
        { id: "replicas-uno", text: "Buena práctica citada: nunca usar replicas: 1 en producción; se pierde alta disponibilidad durante el reinicio de un nodo." },
      ],
      tests: [
        "kubectl rollout status deployment/<nombre>",
        "kubectl rollout history deployment/<nombre>",
        "kubectl rollout undo deployment/<nombre>",
        "kubectl get deployments,replicasets,pods",
        "kubectl delete pod <uno-de-los-tres>   &&   kubectl get pods -w   # ver la autorreparación en vivo",
      ],
      sources: [
        "Fundamentos-Kubernetes/semana-02-deployments/README.md (analogía del Supervisor de turno, autorreparación citada)",
        "Fundamentos-Kubernetes/semana-02-deployments/2.reto-roto/02-deployment-imagen-caida-rollback.yaml",
        `${K8S_ES}/concepts/workloads/controllers/deployment/`,
        `${K8S_ES}/concepts/workloads/controllers/replicaset/`,
      ],
      machines: [
        {
          id: "balanza", type: "balance", left: "deseado: 3", right: "actual: 2",
          title: "Reconciliación: Desired vs. Actual",
          text: "El Controller Manager compara constantemente el libro contable (deseado) contra lo que de verdad corre (actual) y corrige cualquier diferencia de inmediato.",
          sub: [{ t: "Detecta la diferencia", d: "Actual: 2 != Desired: 3 → ordena crear un reemplazo." }],
        },
        {
          id: "rolling", type: "press", name: "ReplicaSet", model: "RollingUpdate",
          title: "Rolling update: reemplazo progresivo",
          text: "Reemplaza Pods uno a uno (maxSurge/maxUnavailable) sin apagar el servicio completo; rollout undo repone la versión anterior en segundos si algo sale mal.",
          sub: [
            { t: "Crea Pods v2", d: "De a poco, sin tumbar todos los v1 a la vez.", flow: ["balanza", "rolling"] },
            { t: "Retira Pods v1", d: "Solo cuando el v2 equivalente ya está Ready." },
          ],
        },
      ],
    },

    // ───────────────────────────── 8. Service / Gateway API ─────────────────────────────
    {
      key: "service", name: "Service / Gateway API: el mesero y la recepción",
      summary: "El mesero (Service) solo entrega bandejas que están Ready; la puerta y la recepción (Gateway + HTTPRoute) deciden a qué mesero enviar según el camino que pida el cliente.",
      approved: "Endpoints de kubecafe-api-svc con 3/3 direcciones Ready; HTTPRoute /api enruta el tráfico y un curl de smoke test responde 200 OK (ilustrativo).",
      gate: {
        id: "end_to_end", approver: "QA (smoke test)", knob: "round",
        title: "Endpoints no vacíos + curl 200",
        reviews: "Endpoints / EndpointSlices no vacíos, HTTPRoute con Accepted=True y ResolvedRefs=True, y un curl de punta a punta responde 200 OK: recién ahí se certifica el despliegue completo.",
      },
      facts: [
        { label: "Analogía KubeCafé (tabla oficial)", value: "Service = mesero de barra fija; Gateway + HTTPRoute = puerta y recepción que reciben a los clientes de la calle" },
        { label: "Service (ClusterIP)", value: "IP virtual estable; balancea tráfico solo hacia Pods con label correcto Y Ready:true" },
        { label: "EndpointSlice reemplaza a Endpoints", value: "discovery.k8s.io/v1 divide las IPs en bloques de hasta 100; Endpoints (v1) está deprecado desde Kubernetes v1.33+" },
        { label: "Gateway API", value: "Sucesor oficial de Ingress: Gateway gestiona TLS/puertos de entrada, HTTPRoute decide el enrutamiento por path, host o header" },
      ],
      issues: [
        { id: "selector-service-roto", text: "Reto 01 Semana 3 (01-service-selector-roto.yaml): el selector del Service (app: barra-equivocada) no coincide con las etiquetas reales de los Pods; kubectl get endpoints muestra <none>." },
        { id: "targetport-incorrecto", text: "Reto 02 Semana 3 (02-service-targetport-incorrecto.yaml): el Service sí tiene Endpoints, pero targetPort: 9090 no coincide con el containerPort: 80 real; curl responde Connection refused." },
        { id: "nodeport-fuera-de-rango", text: "Reto 03 Semana 3 (03-nodeport-fuera-de-rango.yaml): un nodePort fuera de 30000-32767 es rechazado por el API Server al aplicar de verdad (recordatorio: el dry-run=server lo había dejado pasar, ver el caveat de la etapa 3)." },
        { id: "httproute-parentref-roto", text: "Reto 04 Semana 3 (04-httproute-parentref-roto.yaml): el HTTPRoute apunta a un Gateway inexistente o a un puerto erróneo; kubectl describe httproute muestra ResolvedRefs=False." },
      ],
      tests: [
        "kubectl get svc,endpoints",
        "kubectl get endpointslices -l kubernetes.io/service-name=<svc>",
        "kubectl describe svc <nombre>   # revisa Selector, Port y TargetPort",
        "kubectl describe httproute <nombre>   # condiciones Accepted y ResolvedRefs",
        "curl -s -o /dev/null -w \"HTTP %{http_code}\\n\" http://<service-o-gateway>/   # 200 esperado",
      ],
      sources: [
        "Fundamentos-Kubernetes/semana-03-services-gateway/README.md (analogía del mesero, la puerta y la recepción)",
        "Fundamentos-Kubernetes/semana-03-services-gateway/2.reto-roto/*.yaml (los 4 retos citados)",
        "Fundamentos-Kubernetes/semana-05-operacion-seguridad/1.ejemplos/README.md (EndpointSlice: Ready/Serving, deprecación de Endpoints en v1.33+)",
        `${K8S_ES}/concepts/services-networking/service/`,
        "https://gateway-api.sigs.k8s.io/",
      ],
      machines: [
        {
          id: "mesero", type: "semaphore", lights: 3,
          title: "Service: Endpoints sanos",
          text: "El mesero solo entrega bandejas que están Ready en el EndpointSlice; nunca manda a un cliente a una mesa que no contestó la sonda.",
          sub: [
            { t: "Revisa el EndpointSlice", d: "Solo cuentan las IPs con Ready:true, Serving:true." },
            { t: "Balancea el tráfico", d: "Reparte entre las que sí están sanas." },
          ],
        },
        {
          id: "recepcion", type: "catalog", count: 3,
          title: "Gateway + HTTPRoute: reglas de enrutamiento",
          text: "La puerta principal (Gateway) certifica el puerto y el TLS; la recepción (HTTPRoute) decide a qué mesero enviar según el camino que pida el cliente (/api, /postres, por header o canario por peso).",
          sub: [
            { t: "Gateway acepta la conexión", d: "Puerto 80/443, certificados TLS.", flow: ["mesero", "recepcion"] },
            { t: "HTTPRoute resuelve la regla", d: "Por path, host o header hacia el Service correcto." },
            { t: "curl responde 200", d: "El smoke test de punta a punta cierra el flujo." },
          ],
        },
      ],
    },
  ],
};
