// KubeCafé Express por dentro: lo que pasa en el video demo del Proyecto Final del curso
// "De Cero a Capitán en Kubernetes" (Cloud Native Medellín), sobre el clúster Kind real de war.
// Metáforas y arquetipos tomados de explain-in-3d/docs/metaforas-y-semantica.md.
// HONESTIDAD: cada número viene de la bitácora o de los archivos de evidencias de la entrega
// (aportes-comunidad/soluciones-retos/criguex/proyecto-final/). Lo que no se midió se dice.

const PF = "aportes-comunidad/soluciones-retos/criguex/proyecto-final";
const BIT = `${PF}/bitacora.md`;
const EV = `${PF}/evidencias`;
const CURSO = "edwinbermudez91/Fundamentos-Kubernetes · proyecto-final/README.md";

export default {
  title: "KubeCafé Express por dentro",
  subtitle: "Lo que pasa en el video demo del Proyecto Final · clúster Kind real (1 control-plane + 2 workers, Cilium)",
  lang: "es",
  intro:
    "Siete estaciones, en el mismo orden del video: la bodega de imágenes, un pedido de punta a punta, " +
    "la hora pico, el caos en la bodega, Zero Trust, GitOps y el tablero de observabilidad. " +
    "Cada máquina cuenta con su movimiento lo que hace Kubernetes en ese momento. Los números salen " +
    "de la bitácora y de las evidencias de la entrega de @criguex; donde un dato no se midió, la ficha lo dice.",
  numbers: [
    "<b>7</b> estaciones · <b>3</b> imágenes sin root (UID 10001) · <b>2</b> réplicas de Caja · <b>1</b> base en StatefulSet.",
    "Hora pico: CPU del barista <b>608 %</b> contra un objetivo de 50 %; el HPA sube de <b>1 a 4</b> réplicas en unos 30 s.",
    "Caos: la base se borra y vuelve en <b>~7 s</b> con el mismo volumen; <b>6 = 6</b> pedidos (bitácora), <b>9 = 9</b> (video).",
    "Proyecto Final entregado: PR #222 fusionado, <b>650 XP</b> · ⚓ Capitán K8s.",
  ],
  sources: [
    `${BIT} (Misiones 1 a 6)`,
    `${EV}/hpa-escalando.txt, prometheus-target-up.txt, gateway-curl.txt, bonus-grafana-dashboard.png`,
    CURSO,
    "proyecto-final/chart/kubecafe-express (templates y values.yaml)",
    "proyecto-final/observability/install-monitoring.md y registry/install-harbor.md",
    "kubecafe-qa/docs/proyecto-final/TRIAGE.md (mutantes del chart)",
    "explain-in-3d/docs/metaforas-y-semantica.md (metáforas KubeCafé)",
  ],
  ui: {
    overview: "Resumen", step: "Paso", of: "de",
    topView: "Vista superior (T)", isoView: "Isométrica (I)", guided: "Cámara guiada (G)",
    pause: "Pausa", play: "Reproducir",
    help: "Arrastra: orbita · rueda: acerca · clic derecho: desplaza · clic en una pieza: entra · ← →: pasos · Esc: volver",
    hoverStation: "clic para entrar", noGate: "sin punto de control", gateApprove: "verificado",
    leaves: "Pasa sin punto de control", leavesText: "Sigue a la estación siguiente.",
    lineHint: "pasa el puntero por una estación y haz clic para entrar",
    steps: "Pasos", sheet: "Ficha de la estación", issues: "Qué puede fallar",
    tests: "Cómo se comprueba", sources: "Fuentes",
    skipped: "Esta estación no tiene corrida propia.",
    stageOf: "Estación", flow: "▶ Recorrido completo (F)", stopFlow: "Detener recorrido (F)", thread: "Hilo",
    approvedBy: "verificado por", passed: "superado", done: "Hecho", noGateDone: "Sin punto de control",
    next: "Siguiente", end: "Fin del recorrido",
    flowStart: "Abre la sucursal KubeCafé Express. Cada punto de control muestra la evidencia real con la que se superó.",
    flowEnd: "Fin: la sucursal corre, se defiende, se repara sola y se ve en un tablero.",
    speed: "Velocidad", lower: "menos es mejor", higher: "más es mejor", best: "mejor",
    numbers: "La corrida en números", none: "sin comparación posible", socket: "Historial",
    opens: "El narrador abre la estación", opensText: "Presenta la estación y espera la señal.",
    before: "Antes de leer los podios", history: "Historial por elemento", costs: "Costos", beforeCosts: "Antes de leer las barras",
  },
  stages: [
    // ─────────────────────────── 1 · Harbor ───────────────────────────
    {
      key: "Harbor", name: "La bodega mayorista (Harbor)",
      summary: "Antes de abrir: las 3 imágenes (Caja, Barista y Mostrador) se construyen sin privilegios, se guardan en Harbor dentro del clúster y los 3 nodos las sacan de ahí.",
      approved: "Las 3 imágenes en harbor.local:30002/kubecafe; los 3 nodos las jalaron sin ImagePullBackOff (bitácora, Misión 3).",
      gate: { id: "non_root", approver: "docker run --entrypoint id", knob: "square", title: "UID 10001 en las 3 imágenes", reviews: "Cada imagen responde uid=10001(appuser) gid=10001(appgroup): ninguna corre como root." },
      facts: [
        { label: "Analogía KubeCafé", value: "Imagen = bolsa de café sellada; Registry (Harbor) = bodega mayorista" },
        { label: "Imágenes", value: "kubecafe-caja, kubecafe-barista y kubecafe-mostrador :1.0.0, multi-stage" },
      ],
      issues: [
        { id: "jobservice", text: "harbor-jobservice entró en CrashLoopBackOff al primer arranque. No bloquea subir ni bajar imágenes, que pasan por harbor-registry." },
        { id: "sed-busy", text: "El sed -i de la guía oficial para editar /etc/hosts en los nodos Kind falla con «Device or resource busy»; se reescribió el archivo completo con Python." },
      ],
      tests: [
        "docker run --rm --entrypoint id kubecafe-caja:1.0.0   # uid=10001",
        "docker push harbor.local:30002/kubecafe/kubecafe-caja:1.0.0",
        "kubectl get pods -n kubecafe-express   # ningún ImagePullBackOff",
      ],
      sources: [`${BIT} (Misiones 2 y 3)`, "proyecto-final/registry/install-harbor.md"],
      machines: [
        { id: "imagenes", type: "stack", sheets: 3, label: "3 imágenes · UID 10001", title: "Tres bolsas selladas", text: "Caja y Barista (Python 3.12) y Mostrador (Nginx 1.27), construidas en varias etapas y sin root.",
          sub: [{ t: "docker build ×3", d: "kubecafe-caja, kubecafe-barista y kubecafe-mostrador :1.0.0." }, { t: "uid=10001(appuser)", d: "Confirmado con docker run --entrypoint id en las tres." }] },
        { id: "harbor", type: "assembler", crates: 3, title: "Harbor: la bodega dentro del clúster", text: "Proyecto público kubecafe en harbor.local:30002. Cada nodo lo encuentra por /etc/hosts y containerd (hosts.toml).",
          sub: [{ t: "docker push", d: "Las 3 imágenes al proyecto kubecafe.", flow: ["imagenes", "harbor"] }, { t: "Los nodos jalan", d: "containerd baja las imágenes desde Harbor, no desde el portátil." }] },
        { id: "trivy", type: "scanner", modules: 12, title: "Trivy revisa cada capa", text: "Busca vulnerabilidades HIGH y CRITICAL. El CI del curso corre el mismo escaneo («Build y Escaneo Trivy», en verde).",
          sub: [{ t: "Escaneo HIGH/CRITICAL", d: "Capas del sistema y dependencias.", flow: ["harbor", "trivy"] }] },
      ],
    },
    // ─────────────────────────── 2 · Pedido ───────────────────────────
    {
      key: "Pedido", name: "Un pedido de punta a punta",
      summary: "El cliente entra por la puerta (Gateway, envoy); el Mostrador agrega la llave y pasa /api a la Caja; la Caja guarda el pedido en la Bodega; un Barista lo toma y lo lleva de en_cola a preparando a listo.",
      approved: "Pedido real «Tinto Especial» de en_cola a listo; helm test kubecafe: Phase Succeeded (bitácora, Misiones 2 y 3).",
      gate: { id: "helm_test", approver: "helm test (pod kubecafe-test)", knob: "square", title: "helm test: Phase Succeeded", reviews: "Un pod de prueba comprueba /ready, /metrics y /api/inspection pasando por la NetworkPolicy, como lo haría un cliente." },
      facts: [
        { label: "La puerta (bonus Producción)", value: "Gateway gateway-lab (cilium, IP del pool de LoadBalancer de Cilium, PROGRAMMED=True). curl por el Gateway: HTTP/1.1 200 OK, server: envoy" },
        { label: "Sello de inspección", value: "/api/inspection: non_root, readonly_rootfs, no_sa_token, db_statefulset, secret_auth y active_baristas, los 6 en true" },
      ],
      issues: [
        { id: "arranque", text: "Al arrancar, el Barista muestra «Connection refused» contra la Caja durante 2 o 3 s: es la carrera normal de arranque y se resuelve sola." },
        { id: "gateway-mano", text: "El Gateway gateway-lab y el pool de IPs de Cilium se crearon a mano en war: todavía no están en git." },
      ],
      tests: [
        "curl -s http://<mostrador>/api/inspection",
        "curl -X POST http://<mostrador>/api/orders -d '{\"customer\":\"Prueba\",\"drink\":\"Tinto Especial\"}'",
        "helm test kubecafe -n kubecafe-express",
      ],
      sources: [`${BIT} (Misiones 2 y 3)`, `${EV}/gateway-curl.txt`, CURSO],
      machines: [
        { id: "mostrador", type: "sorter", bins: ["/api → Caja", "/api/internal → 403"], title: "Mostrador (Nginx :8080, 2 réplicas)", text: "Recibe al cliente que llega por el Gateway, le pone la llave X-API-Key sacada de un Secret y solo deja pasar /api/ hacia la Caja.",
          sub: [{ t: "Entra por la puerta", d: "Gateway con envoy: HTTP 200." }, { t: "Pone la llave", d: "El cliente nunca ve la API key." }, { t: "Pasa /api a la Caja", d: "Proxy a kubecafe-caja:8000." }] },
        { id: "caja", type: "connectors", teams: ["Caja ×2 :8000", "Bodega :5432", "Barista"], title: "Caja (API Python, 2 réplicas)", text: "Comprueba la llave con hmac.compare_digest, guarda el pedido con SQL parametrizado y expone /health, /ready y /metrics.",
          sub: [{ t: "Comprueba la llave", d: "API_KEY para el Mostrador; INTERNAL_API_KEY solo para el Barista.", flow: ["mostrador", "caja"] }, { t: "Anota el pedido", d: "Queda en la base como en_cola." }] },
        { id: "bodega", type: "tree", title: "Bodega (PostgreSQL 16, StatefulSet)", text: "Una réplica con nombre fijo, kubecafe-bodega-db-0, y su propio volumen: PVC pgdata-kubecafe-bodega-db-0, Bound, StorageClass standard.",
          sub: [{ t: "Guarda en el volumen", d: "Los datos viven en el PVC, no dentro del pod.", flow: ["caja", "bodega"] }] },
        { id: "barista", type: "vessel", level: 0.7, bubbles: 6, label: "en_cola → listo", title: "Barista (trabajador sin puertos)", text: "Le pide trabajo a la Caja con su llave interna; la base reparte con FOR UPDATE SKIP LOCKED para que dos baristas nunca tomen el mismo pedido.",
          sub: [{ t: "Pide un pedido", d: "/internal/claim con INTERNAL_API_KEY.", flow: ["bodega", "barista"] }, { t: "Lo prepara", d: "en_cola → preparando." }, { t: "Lo entrega", d: "preparando → listo." }] },
      ],
    },
    // ─────────────────────────── 3 · Hora pico ───────────────────────────
    {
      key: "Hora-pico", name: "Hora pico: el HPA llama refuerzos",
      summary: "Con carga real, la CPU del barista pasa de 4 % a 608 % frente a un objetivo de 50 %. El HPA sube de 1 a 4 réplicas en unos 30 s, y la base reparte los pedidos sin repetir ninguno.",
      approved: "kubecafe-barista-hpa: de 1 a 4 réplicas (el máximo), cpu 608%/50% a las 13:34:57; en la prueba manual, 6 pedidos repartidos entre 3 baristas sin duplicados.",
      gate: { id: "sin_duplicados", approver: "PostgreSQL (FOR UPDATE SKIP LOCKED)", knob: "round", title: "Ningún pedido repetido ni perdido", reviews: "Cada barista bloquea solo la fila que toma; las filas bloqueadas se saltan." },
      facts: [
        { label: "Configuración (mi-sucursal.yaml)", value: "hpa.enabled: true · minReplicas 1 · maxReplicas 4 · targetCPUUtilizationPercentage 50" },
        { label: "Línea de tiempo real", value: "13:34:26 cpu 8 % (1 réplica) → 13:34:36 cpu 72 % → 13:34:57 cpu 608 %, 4 pods → 13:35:07 REPLICAS 4" },
        { label: "Prueba manual (Misión 4)", value: "kubectl scale de 1 a 3: 6 pedidos en los pods ...-47qc2, ...-59cmt y ...-jpj2m, sin IDs repetidos" },
      ],
      issues: [
        { id: "argo-hpa", text: "Argo CD y el HPA pueden pelear por spec.replicas; por eso la Application ignora /spec/replicas del barista (ignoreDifferences)." },
        { id: "metrics", text: "Sin metrics-server el HPA no tiene con qué medir. En war está instalado con --kubelet-insecure-tls." },
      ],
      tests: ["kubectl get hpa -n kubecafe-express -w", "kubectl logs -l app=kubecafe-barista --prefix=true --tail=20"],
      sources: [`${EV}/hpa-escalando.txt`, `${BIT} (Misión 4)`, `${PF}/mi-sucursal.yaml`],
      machines: [
        { id: "cpu", type: "dial", value: 1.0, title: "Termómetro de CPU del barista", text: "El objetivo es 50 %. Con la carga llegó a 608 %: la aguja da la vuelta completa.",
          sub: [{ t: "Reposo", d: "cpu 4 % / 50 %." }, { t: "Llega la carga", d: "72 % y luego 608 % / 50 %." }] },
        { id: "hpa", type: "board", groups: [{ count: 1 }, { count: 3, kind: "grey" }], pins: 3, title: "HPA: de 1 a 4 baristas", text: "Mientras la CPU siga por encima del 50 %, el autoescalador agrega baristas hasta el máximo de 4; sin carga, los vuelve a quitar.",
          sub: [{ t: "Pide refuerzos", d: "13:34:57: 4 pods de barista en Running.", flow: ["cpu", "hpa"] }, { t: "Vuelve a 1", d: "Sin carga baja otra vez; el tablero de Grafana muestra la subida y la bajada." }] },
        { id: "fila", type: "map", rows: 6, title: "La fila de pedidos (SKIP LOCKED)", text: "Cada barista bloquea una fila distinta y las bloqueadas se saltan: así ninguno repite un pedido.",
          sub: [{ t: "Tres baristas, seis pedidos", d: "Cada pod tomó pedidos distintos.", flow: ["hpa", "fila"] }] },
      ],
    },
    // ─────────────────────────── 4 · Caos ───────────────────────────
    {
      key: "Caos", name: "Caos en la bodega: se borra la base",
      summary: "Se borra a propósito el pod de PostgreSQL. El StatefulSet lo vuelve a crear con el mismo nombre y le monta el mismo volumen: los pedidos siguen ahí.",
      approved: "kubecafe-bodega-db-0 recreado en ~7 s con el mismo PVC: 6 pedidos antes y 6 después (bitácora). En la grabación del video: 9 y 9.",
      gate: { id: "persistencia", approver: "QA (conteo antes y después)", knob: "square", title: "Pedidos antes = pedidos después", reviews: "Se cuentan los pedidos antes de borrar el pod y otra vez cuando vuelve a estar Ready." },
      facts: [
        { label: "Analogía KubeCafé", value: "StatefulSet = caja registradora numerada; PVC = contrato de espacio en la bodega" },
        { label: "Por qué no un Deployment con emptyDir", value: "Un emptyDir muere con el pod. El PVC vive aparte y se vuelve a enganchar al pod que nace con el mismo nombre." },
      ],
      issues: [
        { id: "sin-sc", text: "Sin una StorageClass por defecto, kubecafe-bodega-db-0 se queda en Pending." },
        { id: "mutante-pvc", text: "Mutante «sin-pvc» de kubecafe-qa (emptyDir en vez de volumeClaimTemplates): el pedido desaparece y el escenario de persistencia lo detecta." },
      ],
      tests: [
        "kubectl delete pod kubecafe-bodega-db-0 -n kubecafe-express",
        "kubectl wait --for=condition=Ready pod/kubecafe-bodega-db-0 --timeout=90s",
        "kubectl get pod,pvc -l app=kubecafe-bodega-db",
      ],
      sources: [`${BIT} (Misión 4, «Caos en la Bodega»)`, "kubecafe-qa/docs/proyecto-final/TRIAGE.md"],
      machines: [
        { id: "statefulset", type: "tree", title: "StatefulSet: la caja numerada", text: "Sabe que tiene que existir exactamente kubecafe-bodega-db-0; si desaparece, lo crea de nuevo con el mismo nombre.",
          sub: [{ t: "Se borra el pod", d: "kubectl delete pod kubecafe-bodega-db-0." }, { t: "Vuelve con el mismo nombre", d: "Ready otra vez en ~7 s." }] },
        { id: "pvc", type: "catalog", count: 9, title: "El volumen: los pedidos guardados", text: "pgdata-kubecafe-bodega-db-0 sigue Bound todo el tiempo; el pod nuevo monta el mismo volumen.",
          sub: [{ t: "El volumen no se toca", d: "Bound contra la StorageClass standard.", flow: ["statefulset", "pvc"] }] },
        { id: "conteo", type: "balance", left: "antes: 6", right: "después: 6", title: "El conteo", text: "Mismo número de pedidos antes y después del borrado.",
          sub: [{ t: "Se compara", d: "6 = 6 en la bitácora; 9 = 9 en el video.", flow: ["pvc", "conteo"] }] },
      ],
    },
    // ─────────────────────────── 5 · Zero Trust ───────────────────────────
    {
      key: "Zero-Trust", name: "Zero Trust: nadie entra sin permiso",
      summary: "Tres intentos que tienen que fallar: un intruso no llega a la base, nadie de afuera entra a la ruta interna y Kubernetes rechaza un pod privilegiado antes de crearlo.",
      approved: "nc a :5432 → Connection timed out; POST /api/internal/claim → 403; pod-inseguro → Forbidden por PodSecurity restricted (bitácora, Misión 4).",
      gate: { id: "tres_rechazos", approver: "NetworkPolicy + Nginx + Pod Security Admission", knob: "square", title: "Los 3 intentos rechazados", reviews: "Cada intento se hace de verdad contra el clúster y tiene que fallar con el mensaje esperado." },
      facts: [
        { label: "Las NetworkPolicies", value: "default-deny-all más reglas mínimas: solo la Caja llega a :5432; solo Mostrador, Barista y el test llegan a :8000; DNS solo hacia kube-system:53" },
        { label: "Mensaje real del rechazo", value: "violates PodSecurity \"restricted:latest\": privileged..., runAsUser=0..." },
      ],
      issues: [
        { id: "kindnet", text: "En un Kind con kindnet (sin Cilium) la NetworkPolicy no se aplica y el intruso sí conecta." },
        { id: "mutante-deny", text: "Mutante «sin-default-deny»: sobrevive a la prueba del intruso porque la base sigue protegida por allow-caja-to-db-only; lo detecta otra prueba, la de entrada desde otro namespace (TRIAGE.md)." },
      ],
      tests: [
        "kubectl run intruso --rm -i --image=busybox:1.36 -- nc -zv -w 3 kubecafe-bodega-db 5432",
        "curl -X POST http://<mostrador>/api/internal/claim   # 403",
        "kubectl run pod-inseguro --overrides='{...privileged: true, runAsUser: 0...}'",
      ],
      sources: [`${BIT} (Misión 4, «Zero Trust» y «Pod Security Standards»)`, "kubecafe-qa/docs/proyecto-final/TRIAGE.md"],
      machines: [
        { id: "netpol", type: "lock", text: "timeout :5432", title: "NetworkPolicy: la puerta de la bodega",
          sub: [{ t: "El intruso toca", d: "Un pod busybox intenta nc a kubecafe-bodega-db:5432." }, { t: "Nadie abre", d: "Connection timed out: solo la Caja tiene permiso." }] },
        { id: "ruta", type: "sorter", bins: ["/api → pasa", "/api/internal → 403"], title: "Mostrador: la ruta interna es solo para baristas", text: "Desde afuera, /api/internal/claim responde 403 aunque la ruta exista.",
          sub: [{ t: "POST /api/internal/claim", d: "HTTP 403 desde el Mostrador.", flow: ["netpol", "ruta"] }] },
        { id: "pss", type: "lock", text: "Forbidden", title: "Pod Security restricted",
          sub: [{ t: "Se pide un pod peligroso", d: "privileged: true y runAsUser: 0.", flow: ["ruta", "pss"] }, { t: "Rechazado antes de crearse", d: "violates PodSecurity restricted:latest." }, { t: "Lo de KubeCafé sigue en verde", d: "helm test pasa: sus pods ya cumplían restricted." }] },
      ],
    },
    // ─────────────────────────── 6 · GitOps ───────────────────────────
    {
      key: "GitOps", name: "GitOps: el Fork manda",
      summary: "Argo CD lee la rama criguex/proyecto-final del Fork y deja el clúster igual a lo que dice git: si alguien cambia algo a mano, lo devuelve; si cambias git, lo aplica solo.",
      approved: "Application kubecafe-criguex Synced y Healthy; Self-Heal recreó kubecafe-mostrador en ~11 s; Auto-Sync escaló el barista de 1 a 3 tras un git push (bitácora, Misión 5).",
      gate: { id: "synced", approver: "Argo CD", knob: "round", title: "Synced + Healthy", reviews: "Lo que corre en el clúster coincide con lo que dice el Fork y todos los recursos están sanos." },
      facts: [
        { label: "Fuentes de la Application", value: "chart del curso + mi-sucursal.yaml del Fork (Multi-Source) + carpeta observabilidad/ con el dashboard" },
        { label: "AppProject aislado", value: "kubecafe-project: solo puede desplegar en el namespace kubecafe-express" },
      ],
      issues: [
        { id: "comparison", text: "Si mi-sucursal.yaml no está subido a GitHub, Argo CD da ComparisonError." },
        { id: "helm-manual", text: "Quedaban anotaciones del helm manual; por eso se hizo helm uninstall antes de darle el control a Argo CD." },
      ],
      tests: [
        "kubectl delete deployment kubecafe-mostrador -n kubecafe-express   # Argo CD lo recrea",
        "git push (barista.replicaCount: 3) + refresh   # Argo CD escala solo",
        "kubectl get application kubecafe-criguex -n argocd",
      ],
      sources: [`${BIT} (Misión 5)`, `${PF}/argocd-application.yaml`, "proyecto-final/gitops/install-argocd.md"],
      machines: [
        { id: "argocd", type: "radar", title: "Argo CD vigila el Fork", text: "Cada pocos minutos compara lo que dice git con lo que corre en el clúster.",
          sub: [{ t: "Lee la rama", d: "criguex/proyecto-final de criguex/Fundamentos-Kubernetes." }] },
        { id: "deseado", type: "balance", left: "git", right: "clúster", title: "Lo deseado contra lo real", text: "Si alguien borra o cambia algo a mano, la balanza se inclina y Argo CD lo nota.",
          sub: [{ t: "Detecta la diferencia", d: "Alguien borró a mano el Deployment del Mostrador.", flow: ["argocd", "deseado"] }] },
        { id: "selfheal", type: "press", title: "Self-Heal y Auto-Sync", text: "Vuelve a estampar lo que dice git: recrea lo borrado y aplica los cambios nuevos.",
          sub: [{ t: "Self-Heal", d: "Recrea kubecafe-mostrador: 2 pods Ready en ~11 s.", flow: ["deseado", "selfheal"] }, { t: "Auto-Sync", d: "Un git push con replicaCount 3 escala el barista sin tocar kubectl." }] },
      ],
    },
    // ─────────────────────────── 7 · Observabilidad ───────────────────────────
    {
      key: "Grafana", name: "El tablero de la sucursal (Prometheus y Grafana)",
      summary: "Prometheus lee cada 15 s las métricas de la Caja y Grafana las pinta: base arriba, baristas activos, pedidos por estado, réplicas del HPA y CPU del barista.",
      approved: "Target kubecafe-caja-monitor UP en las 2 réplicas de la Caja; kubecafe_db_up = 1; dashboard «KubeCafé Express · criguex» desplegado por GitOps (evidencias/bonus-grafana-dashboard.png).",
      caveat: "El tablero tiene un hueco de 14:30 a 17:50 del 9-dic: es el tiempo en que WSL tuvo apagado el clúster en war, no una falla de la aplicación.",
      gate: { id: "target_up", approver: "Prometheus", knob: "round", title: "ServiceMonitor UP", reviews: "El target de la Caja aparece UP y las métricas de KubeCafé tienen datos." },
      facts: [
        { label: "Métricas de la Caja", value: "kubecafe_db_up, kubecafe_baristas_active y kubecafe_orders_total{status}" },
        { label: "Cómo se cuentan", value: "Cada réplica de la Caja reporta el total de la base: el tablero usa el máximo entre réplicas, no la suma." },
      ],
      issues: [
        { id: "kind-targets", text: "Los targets de controller-manager, etcd y scheduler aparecen caídos: en Kind escuchan solo en localhost. Es una limitación de Kind, no de KubeCafé." },
        { id: "selector", text: "Sin serviceMonitorSelectorNilUsesHelmValues=false, Prometheus no descubre el ServiceMonitor del chart." },
      ],
      tests: ["kubectl get servicemonitor -n kubecafe-express", "Prometheus → Status → Targets: kubecafe-caja-monitor UP", "Grafana → dashboard «KubeCafé Express · criguex»"],
      sources: [`${EV}/prometheus-target-up.txt`, `${EV}/bonus-grafana-dashboard.png`, `${PF}/observabilidad/dashboard-kubecafe.yaml`, "proyecto-final/observability/install-monitoring.md"],
      machines: [
        { id: "prometheus", type: "scanner", modules: 12, title: "Prometheus lee /metrics", text: "Cada 15 s pasa por las 2 réplicas de la Caja y guarda lo que mide.",
          sub: [{ t: "ServiceMonitor", d: "kubecafe-caja-monitor, cada 15 s." }, { t: "Target UP", d: "Las 2 réplicas de la Caja responden." }] },
        { id: "grafana", type: "semaphore", lights: 5, title: "Grafana: 5 paneles", text: "Base de datos, baristas activos, pedidos por estado, réplicas del HPA y CPU del barista.",
          sub: [{ t: "Base de datos", d: "Arriba (kubecafe_db_up = 1).", flow: ["prometheus", "grafana"] }, { t: "HPA", d: "Se ve la subida de 1 a 4 réplicas y la bajada." }] },
        { id: "tablero-git", type: "map", rows: 3, title: "El tablero también vive en git", text: "Un ConfigMap con grafana_dashboard=1 en la carpeta observabilidad/ del Fork; Argo CD lo sincroniza y Grafana lo carga solo.",
          sub: [{ t: "Commit bca4ca2", d: "Tercera fuente de la Application de Argo CD.", flow: ["grafana", "tablero-git"] }] },
      ],
    },
  ],
};
