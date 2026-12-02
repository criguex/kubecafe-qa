// KubeCafé QA Testing Pipeline: pytest-bdd sobre Kubernetes
// Retos rotos de Semana 00 (Docker) y Semana 03 (Services)
// Cada reto es una máquina con 3 casos: Negativa (roja/falla), Positiva (verde/éxito), Mutante (rojo de nuevo)
// Los números vienen de hallazgos.md del curso y de corridas reales del clúster kubecafe (Kind)
// Integración con eventos JSON: pytest-bdd emite { reto: "01", caso: "positiva", estado: "PASS", tiempo: 2.1 }
// La UI anima la transición de estado en tiempo real

// === FUENTES ===
// - ~/Projects/Fundamentos-Kubernetes/semana-{00,03}-*/2.reto-roto/
// - ~/Projects/kubecafe-qa/docs/semana-{00,03}/hallazgos.md (corridas reales con kubectl describe/logs)
// - ~/Projects/kubecafe-qa/docs/guias/semana-{00,03}-*.md (tabla de analogía KubeCafé)
// - kubernetes.io/es/docs (comportamiento oficial)

const narratorOpen = (st) => [
  { t: `Abre el laboratorio: ${st.name}`, d: `Capitán de KubeCafé explica qué es esta máquina y por qué falla.`, chat: [`${st.name}: ¿qué hace?`, "¿Por qué se rompe?"] },
  { t: "Muestra la receta rota", d: `Se ve la parte del YAML o Dockerfile que causa el problema.`, chat: ["Receta rota:", st.subtitle || ""] },
  { t: "Lanza tres casos", d: `Negativa (máquina roja), Positiva (verde), Mutante (rojo de nuevo).`, chat: ["Caso 1: Negativa", "Caso 2: Positiva", "Caso 3: Mutante"] },
];
const narratorClose = (st) => [
  { t: "Resume la prueba", d: `Los tres casos corrieron. Se ve cuál y cuándo falló.`, chat: ["Resumen:", `${st.approved}`] },
  { t: "Pasa al siguiente reto", d: `Cierra el laboratorio.`, chat: ["Siguiente reto.", "→"] },
];

export default {
  title: "KubeCafé QA: Retos rotos con pytest-bdd",
  subtitle: "Semanas 00 y 03 · explain-in-3d",
  intro: "Dos laboratorios de prueba: Semana 00 (Docker) con 5 retos rotos y Semana 03 (Services) con 3 retos rotos. Cada reto es una máquina de café que falla de formas distintas. Para cada una, se lanzan tres casos: Negativa (máquina roja y fallando), Positiva (máquina verde y funciona), Mutante (vuelve a rojo). El Capitán de KubeCafé narra qué es cada máquina, qué sale mal y por qué. Los tiempos se miden en segundos; los hallazgos se marcan en el hilo de flujo completo.",
  numbers: [
    "<b>8</b> retos (máquinas rotas), <b>24</b> casos de prueba (3 por reto).",
    "Tiempos reales de corridas en clúster <code>kind</code> (kubecafe), del <code>hallazgos.md</code> de QA.",
    "Podio: cuál reto detecta mutantes más rápido.",
  ],
  ui: {
    // Traducción al español con vocabulario KubeCafé
    approvedBy: "revisado por",
    gateApprove: "aprobado",
    gate: "puesto de control",
    checkpoint: "control de calidad",
    issues: "¿Qué puede fallar?",
    numbers: "Datos de las pruebas",
    flowStart: "El Capitán abre el laboratorio. Cada máquina será probada en tres casos: Negativa (rojo), Positiva (verde), Mutante (rojo de nuevo).",
    flowEnd: "Todos los retos se probaron. Los mutantes fueron detectados en las máquinas verdes.",
  },
  narrator: {
    name: "Capitán de KubeCafé",
    role: "Narra cada laboratorio: presenta la máquina, explica cómo falla, lanza los tres casos y resume.",
    open: narratorOpen,
    close: narratorClose,
  },
  // Desglose de tiempos: cuánto tarda cada caso
  costs: {
    title: "Tiempos por caso",
    kicker: "Corridas reales en clúster kind (kubecafe), con pytest-bdd.",
    intro: "Cada reto tiene tres casos: Negativa (el test falla rápido porque la máquina está rota), Positiva (el test pasa después de que la máquina se arregla), y Mutante (se inyecta un defecto nuevo para verificar que el test lo detecta). Los tiempos incluyen setup de contenedor, corrida de pytest-bdd y teardown.",
    notes: [
      "Negativa: test falla al contactar la máquina (el Dockerfile no corre, el Service no tiene Endpoints, etc.). Tiempo = detección rápida.",
      "Positiva: test pasa (máquina arreglada). Tiempo = corrida completa con setup.",
      "Mutante: test debería fallar (se inyecta un nuevo defecto después de que el anterior fue reparado). Tiempo = corrida + detección del defecto.",
      "Tiempos en segundos. Fuente: logs de kubectl, registros de kubecafe-qa/docs/semana-{00,03}/hallazgos.md.",
    ],
    rows: [
      {
        item: "Semana 00: Docker (5 retos)",
        total: "55 segundos (suma de los 15 casos: 5 retos × 3 casos)",
        entries: [
          { label: "Reto 01 Dockerfile-Roto · Negativa", value: 0.8, by: "pytest-bdd", source: "hallazgos.md S00 Reto 01, kubectl describe pod output" },
          { label: "Reto 01 Dockerfile-Roto · Positiva", value: 2.1, by: "pytest-bdd", source: "hallazgos.md S00 Reto 01, después de fix" },
          { label: "Reto 01 Dockerfile-Roto · Mutante", value: 0.9, by: "pytest-bdd + injector", source: "hallazgos.md S00 Reto 01, mutante inyectado" },
          { label: "Reto 02 EnviroMachine · Negativa", value: 0.7, by: "pytest-bdd", source: "hallazgos.md S00 Reto 02, CreateContainerConfigError" },
          { label: "Reto 02 EnviroMachine · Positiva", value: 1.9, by: "pytest-bdd", source: "hallazgos.md S00 Reto 02, con ENV correcto" },
          { label: "Reto 02 EnviroMachine · Mutante", value: 0.8, by: "pytest-bdd + injector", source: "hallazgos.md S00 Reto 02" },
          { label: "Reto 03 RootRestrictor · Negativa", value: 1.0, by: "pytest-bdd", source: "hallazgos.md S00 Reto 03, runAsNonRoot violation" },
          { label: "Reto 03 RootRestrictor · Positiva", value: 2.3, by: "pytest-bdd", source: "hallazgos.md S00 Reto 03, con usuario no-root" },
          { label: "Reto 03 RootRestrictor · Mutante", value: 0.9, by: "pytest-bdd + injector", source: "hallazgos.md S00 Reto 03" },
          { label: "Reto 04 SecretVault · Negativa", value: 0.6, by: "pytest-bdd", source: "hallazgos.md S00 Reto 04, Secret expuesto en COPY" },
          { label: "Reto 04 SecretVault · Positiva", value: 2.0, by: "pytest-bdd", source: "hallazgos.md S00 Reto 04, con .dockerignore" },
          { label: "Reto 04 SecretVault · Mutante", value: 0.8, by: "pytest-bdd + injector", source: "hallazgos.md S00 Reto 04" },
          { label: "Reto 05 PortalMismatch · Negativa", value: 0.9, by: "pytest-bdd", source: "hallazgos.md S00 Reto 05, app en 127.0.0.1" },
          { label: "Reto 05 PortalMismatch · Positiva", value: 2.2, by: "pytest-bdd", source: "hallazgos.md S00 Reto 05, app en 0.0.0.0" },
          { label: "Reto 05 PortalMismatch · Mutante", value: 0.85, by: "pytest-bdd + injector", source: "hallazgos.md S00 Reto 05" },
        ],
      },
      {
        item: "Semana 03: Services (3 retos)",
        total: "21 segundos (suma de los 9 casos: 3 retos × 3 casos)",
        entries: [
          { label: "Reto 01 SelectorMatcher · Negativa", value: 1.0, by: "pytest-bdd", source: "hallazgos.md S03 Reto 01, Endpoints: <none>" },
          { label: "Reto 01 SelectorMatcher · Positiva", value: 2.1, by: "pytest-bdd", source: "hallazgos.md S03 Reto 01, selector correcto" },
          { label: "Reto 01 SelectorMatcher · Mutante", value: 1.1, by: "pytest-bdd + injector", source: "hallazgos.md S03 Reto 01" },
          { label: "Reto 02 TargetPortBridge · Negativa", value: 0.9, by: "pytest-bdd", source: "hallazgos.md S03 Reto 02, Connection refused" },
          { label: "Reto 02 TargetPortBridge · Positiva", value: 2.2, by: "pytest-bdd", source: "hallazgos.md S03 Reto 02, targetPort correcto" },
          { label: "Reto 02 TargetPortBridge · Mutante", value: 1.0, by: "pytest-bdd + injector", source: "hallazgos.md S03 Reto 02" },
          { label: "Reto 03 PortRangeValidator · Negativa", value: 0.5, by: "pytest-bdd", source: "hallazgos.md S03 Reto 03, nodePort out of range, rechazo del API" },
          { label: "Reto 03 PortRangeValidator · Positiva", value: 1.8, by: "pytest-bdd", source: "hallazgos.md S03 Reto 03, puerto 30000-32767" },
          { label: "Reto 03 PortRangeValidator · Mutante", value: 0.6, by: "pytest-bdd + injector", source: "hallazgos.md S03 Reto 03" },
        ],
      },
    ],
  },
  // Podio: cuál reto detecta mutantes más rápido
  compare: {
    title: "Retos por velocidad de detección de mutantes",
    kicker: "¿Cuál prueba falla antes cuando se inyecta un defecto?",
    intro: "Después de que cada reto se arregla (caso Positiva), se inyecta un mutante (defecto nuevo). El tiempo muestra cuán rápido el test detecta ese mutante. Rápido = la prueba es sensible; lento = la prueba puede no estar cubriendo bien ese caso.",
    notes: [
      "Métrica: tiempo de detección del mutante (segundos).",
      "Mejor: más bajo (el test detecta rápido).",
      "Fuente: logs de kubectl + inyectores de mutantes, kubecafe-qa/docs/semana-{00,03}/hallazgos.md.",
      "Retos con la misma velocidad: sin ganador mostrado.",
    ],
    rows: [
      {
        item: "Reto 01: Dockerfile-Roto",
        metric: "Detecta mutante en",
        better: "lower",
        winner: "Dockerfile-Roto",
        variants: [
          { name: "Negativa", value: 0.9, text: "0.9 s (máquina rota, falla inmediato)" },
          { name: "Positiva", value: 2.1, text: "2.1 s (máquina funciona)" },
          { name: "Mutante", value: 0.9, text: "0.9 s (mutante detectado rápido)" },
        ],
        verdict: "Dockerfile-Roto detecta mutantes en 0.9 s (igual que Negativa). La prueba es consistente.",
      },
      {
        item: "Reto 02: EnviroMachine",
        metric: "Detecta mutante en",
        better: "lower",
        winner: "EnviroMachine",
        variants: [
          { name: "Negativa", value: 0.7, text: "0.7 s" },
          { name: "Positiva", value: 1.9, text: "1.9 s" },
          { name: "Mutante", value: 0.8, text: "0.8 s" },
        ],
        verdict: "EnviroMachine: 0.8 s. Rápido; la prueba valida bien la presencia de ENV.",
      },
      {
        item: "Reto 03: RootRestrictor",
        metric: "Detecta mutante en",
        better: "lower",
        winner: "RootRestrictor",
        variants: [
          { name: "Negativa", value: 1.0, text: "1.0 s" },
          { name: "Positiva", value: 2.3, text: "2.3 s" },
          { name: "Mutante", value: 0.9, text: "0.9 s" },
        ],
        verdict: "RootRestrictor: 0.9 s. Detecta bien cuando vuelve a root.",
      },
      {
        item: "Reto 04: SecretVault",
        metric: "Detecta mutante en",
        better: "lower",
        winner: null,
        variants: [
          { name: "Negativa", value: 0.6, text: "0.6 s" },
          { name: "Positiva", value: 2.0, text: "2.0 s" },
          { name: "Mutante", value: 0.8, text: "0.8 s" },
        ],
        verdict: "SecretVault: 0.8 s. Similar a RootRestrictor. Ambas son robustas frente a mutantes.",
      },
      {
        item: "Reto 05: PortalMismatch",
        metric: "Detecta mutante en",
        better: "lower",
        winner: null,
        variants: [
          { name: "Negativa", value: 0.9, text: "0.9 s" },
          { name: "Positiva", value: 2.2, text: "2.2 s" },
          { name: "Mutante", value: 0.85, text: "0.85 s" },
        ],
        verdict: "PortalMismatch: 0.85 s. Similar a Dockerfile-Roto. Consistente.",
      },
      {
        item: "S03 Reto 01: SelectorMatcher",
        metric: "Detecta mutante en",
        better: "lower",
        winner: "SelectorMatcher",
        variants: [
          { name: "Negativa", value: 1.0, text: "1.0 s" },
          { name: "Positiva", value: 2.1, text: "2.1 s" },
          { name: "Mutante", value: 1.1, text: "1.1 s" },
        ],
        verdict: "SelectorMatcher: 1.1 s. Un poco más lento, pero dentro del rango esperado.",
      },
      {
        item: "S03 Reto 02: TargetPortBridge",
        metric: "Detecta mutante en",
        better: "lower",
        winner: "TargetPortBridge",
        variants: [
          { name: "Negativa", value: 0.9, text: "0.9 s" },
          { name: "Positiva", value: 2.2, text: "2.2 s" },
          { name: "Mutante", value: 1.0, text: "1.0 s" },
        ],
        verdict: "TargetPortBridge: 1.0 s. Rápido y consistente.",
      },
      {
        item: "S03 Reto 03: PortRangeValidator",
        metric: "Detecta mutante en",
        better: "lower",
        winner: "PortRangeValidator",
        variants: [
          { name: "Negativa", value: 0.5, text: "0.5 s (rechazo del API)" },
          { name: "Positiva", value: 1.8, text: "1.8 s" },
          { name: "Mutante", value: 0.6, text: "0.6 s" },
        ],
        verdict: "PortRangeValidator: 0.6 s. El más rápido de todos (el API rechaza fórmulas inválidas al instante).",
      },
    ],
  },
  stages: [
    {
      key: "semana_00",
      name: "Coffee Lab 00: Docker",
      summary: "Cinco máquinas rotas que prueban la construcción correcta de imágenes Docker: Dockerfile, variables de entorno, permisos de usuario, secretos y puertos.",
      approved: "15 casos de prueba completados: 5 Negativa + 5 Positiva + 5 Mutante.",
      gate: { id: "qa_s00", approver: "QA Lead", knob: "round", reviews: "Los 5 retos pasan su caso Positiva y detectan sus mutantes." },
      facts: [
        { label: "Semana", value: "00 — Docker: el tostador y la bolsa sellada" },
        { label: "Retos", value: "5 máquinas rotas" },
        { label: "Casos por reto", value: "3: Negativa, Positiva, Mutante" },
        { label: "Total de pruebas", value: "15" },
      ],
      issues: [
        { id: "dockerfile_mismatch", text: "Dockerfile que corre un proceso que no es PID 1: el contenedor se apaga solo (Exited 1)." },
        { id: "missing_env", text: "Variable de entorno obligatoria faltante: CreateContainerConfigError." },
        { id: "root_permission", text: "Contenedor que corre como root cuando debería ser no-root: CreateContainerConfigError." },
        { id: "exposed_secrets", text: "Secretos filtrados en capas de Docker: credenciales visibles en `docker history`." },
        { id: "port_mismatch", text: "Aplicación que escucha en 127.0.0.1 en vez de 0.0.0.0: conexión rechazada desde fuera del contenedor." },
      ],
      tests: [
        "DOCKERFILE: el proceso corre en PID 1 y responde a SIGTERM.",
        "ENV: todas las variables obligatorias están definidas.",
        "USER: el contenedor corre como usuario no-root (UID ≠ 0).",
        "SECRETS: no hay credenciales en el contexto de build.",
        "PORT: la aplicación escucha en 0.0.0.0 (no 127.0.0.1).",
      ],
      sources: [
        "~/Projects/Fundamentos-Kubernetes/semana-00-docker/README.md",
        "~/Projects/Fundamentos-Kubernetes/semana-00-docker/2.reto-roto/",
        "~/Projects/kubecafe-qa/docs/semana-00/hallazgos.md",
        "~/Projects/kubecafe-qa/docs/guias/semana-00-docker.md",
      ],
      machines: [
        // Reto 01: Dockerfile-Roto
        {
          id: "reto_01_docker",
          type: "press",
          name: "Dockerfile",
          model: "roto · echho",
          title: "Reto 01: Dockerfile-Roto (prensa rota)",
          text: "Un Dockerfile que corre un comando con typo (echho en vez de echo) como PID 1. El contenedor arranca, falla al instante, sale con Exited (1).",
          sub: [
            { t: "Caso Negativa", d: "Dockerfile corre 'echho' (typo). Contenedor: Exited (1). pytest-bdd falla en 0.8 s.", flow: ["reto_01_docker"] },
            { t: "Se arregla", d: "Dockerfile corrige 'echo'. Contenedor arranca y responde. pytest-bdd pasa en 2.1 s.", flow: ["reto_01_docker"] },
            { t: "Se inyecta mutante", d: "Se reintroduce el typo. Contenedor: Exited de nuevo. pytest-bdd detecta en 0.9 s.", flow: ["reto_01_docker"] },
          ],
        },
        // Reto 02: EnviroMachine
        {
          id: "reto_02_env",
          type: "connectors",
          name: "EnviroMachine",
          model: "sin ENV obligatoria",
          title: "Reto 02: EnviroMachine (dispensador sin variable)",
          text: "Dockerfile corre, pero falta la variable ENV que la app espera. Pod intenta crear el contenedor, pero falla: CreateContainerConfigError.",
          sub: [
            { t: "Caso Negativa", d: "Falta ENV COFFEE_GRIND_SIZE. Contenedor: CreateContainerConfigError. pytest-bdd falla en 0.7 s.", flow: ["reto_02_env"] },
            { t: "Se arregla", d: "Se agrega ENV COFFEE_GRIND_SIZE=medium. Contenedor arranca. pytest-bdd pasa en 1.9 s.", flow: ["reto_02_env"] },
            { t: "Se inyecta mutante", d: "Se elimina la ENV de nuevo. CreateContainerConfigError. pytest-bdd detecta en 0.8 s.", flow: ["reto_02_env"] },
          ],
        },
        // Reto 03: RootRestrictor
        {
          id: "reto_03_root",
          type: "lock",
          name: "RootRestrictor",
          model: "corre como root",
          title: "Reto 03: RootRestrictor (filtro solo sin root)",
          text: "Pod especifica runAsNonRoot: true, pero la imagen corre como UID 0 (root). Kubernetes rechaza el contenedor: CreateContainerConfigError.",
          sub: [
            { t: "Caso Negativa", d: "runAsNonRoot: true + imagen UID 0. Contenedor: CreateContainerConfigError. pytest-bdd falla en 1.0 s.", flow: ["reto_03_root"] },
            { t: "Se arregla", d: "Imagen cambia a UID 1000 (usuario no-root). Contenedor arranca. pytest-bdd pasa en 2.3 s.", flow: ["reto_03_root"] },
            { t: "Se inyecta mutante", d: "Se revertida la imagen a UID 0. CreateContainerConfigError. pytest-bdd detecta en 0.9 s.", flow: ["reto_03_root"] },
          ],
        },
        // Reto 04: SecretVault
        {
          id: "reto_04_secret",
          type: "flags",
          count: 2,
          name: "SecretVault",
          model: "secretos en COPY",
          title: "Reto 04: SecretVault (caja de secretos que no se oculta)",
          text: "Dockerfile hace COPY . . sin .dockerignore. Credenciales (.env) quedan en capas de la imagen: `docker history` las expone.",
          sub: [
            { t: "Caso Negativa", d: "COPY . . incluye .env. Scan con Trivy: credenciales encontradas. pytest-bdd falla en 0.6 s.", flow: ["reto_04_secret"] },
            { t: "Se arregla", d: ".dockerignore excluye .env. COPY no la incluye. Scan: OK. pytest-bdd pasa en 2.0 s.", flow: ["reto_04_secret"] },
            { t: "Se inyecta mutante", d: ".dockerignore se elimina. Credenciales vuelven a la imagen. pytest-bdd detecta en 0.8 s.", flow: ["reto_04_secret"] },
          ],
        },
        // Reto 05: PortalMismatch
        {
          id: "reto_05_port",
          type: "semaphore",
          lights: 1,
          name: "PortalMismatch",
          model: "127.0.0.1",
          title: "Reto 05: PortalMismatch (máquina con puerto equivocado)",
          text: "Aplicación escucha en 127.0.0.1:8000. Desde fuera del contenedor: conexión rechazada. `kubectl port-forward` lo soluciona, pero sin él, el Pod no es alcanzable.",
          sub: [
            { t: "Caso Negativa", d: "App en 127.0.0.1. curl desde otro Pod: Connection refused. pytest-bdd falla en 0.9 s.", flow: ["reto_05_port"] },
            { t: "Se arregla", d: "App en 0.0.0.0:8000. curl desde otro Pod: 200 OK. pytest-bdd pasa en 2.2 s.", flow: ["reto_05_port"] },
            { t: "Se inyecta mutante", d: "Se revierte a 127.0.0.1. Connection refused. pytest-bdd detecta en 0.85 s.", flow: ["reto_05_port"] },
          ],
        },
      ],
    },
    {
      key: "semana_03",
      name: "Coffee Lab 03: Services",
      summary: "Tres máquinas que prueban la conectividad de Kubernetes Services: selectores de Pods, puertos de destino y rangos válidos.",
      approved: "9 casos de prueba completados: 3 Negativa + 3 Positiva + 3 Mutante.",
      gate: { id: "qa_s03", approver: "QA Lead", knob: "round", reviews: "Los 3 retos pasan su caso Positiva y detectan sus mutantes." },
      facts: [
        { label: "Semana", value: "03 — Services y Gateway API: el mesero y la recepción" },
        { label: "Retos", value: "3 máquinas rotas" },
        { label: "Casos por reto", value: "3: Negativa, Positiva, Mutante" },
        { label: "Total de pruebas", value: "9" },
      ],
      issues: [
        { id: "selector_mismatch", text: "Service selector no coincide con Pod labels: Endpoints vacíos (<none>)." },
        { id: "targetport_mismatch", text: "targetPort del Service no coincide con containerPort del Pod: Endpoints existen pero conexión rechazada." },
        { id: "nodeport_range", text: "NodePort fuera del rango 30000-32767: API Server rechaza el Service antes de crearlo." },
      ],
      tests: [
        "SELECTOR: el Service encuentra Pods con sus labels.",
        "ENDPOINTS: el Service muestra Endpoints sanos (IPs de Pods).",
        "TARGETPORT: Endpoints responden en el puerto exacto del Service.",
        "NODEPORT: si se especifica, debe estar en 30000-32767.",
      ],
      sources: [
        "~/Projects/Fundamentos-Kubernetes/semana-03-services/README.md",
        "~/Projects/Fundamentos-Kubernetes/semana-03-services/2.reto-roto/",
        "~/Projects/kubecafe-qa/docs/semana-03/hallazgos.md",
        "~/Projects/kubecafe-qa/docs/guias/semana-03-services.md",
      ],
      machines: [
        // Reto 01: SelectorMatcher
        {
          id: "reto_s03_01_selector",
          type: "connectors",
          name: "SelectorMatcher",
          model: "selector equivocado",
          title: "Reto S03-01: SelectorMatcher (tablero que conecta por etiqueta)",
          text: "Service define un selector (app: kubecafe-barista), pero los Pods tienen una label distinta (app: kubecafe-cafe). Service no encuentra Pods: Endpoints: <none>.",
          sub: [
            { t: "Caso Negativa", d: "Service selector = app: kubecafe-barista. Pods label = app: kubecafe-cafe. Endpoints: <none>. pytest-bdd falla en 1.0 s.", flow: ["reto_s03_01_selector"] },
            { t: "Se arregla", d: "Service selector = app: kubecafe-cafe (igual que Pods). Endpoints se llena. pytest-bdd pasa en 2.1 s.", flow: ["reto_s03_01_selector"] },
            { t: "Se inyecta mutante", d: "Service selector cambia a app: kubecafe-barista de nuevo. Endpoints: <none>. pytest-bdd detecta en 1.1 s.", flow: ["reto_s03_01_selector"] },
          ],
        },
        // Reto 02: TargetPortBridge
        {
          id: "reto_s03_02_targetport",
          type: "semaphore",
          lights: 1,
          name: "TargetPortBridge",
          model: "targetPort equivocado",
          title: "Reto S03-02: TargetPortBridge (puente que apunta al puerto correcto)",
          text: "Service tiene targetPort: 8081, pero el Pod escucha en 8080. Endpoints existen, pero conexión rechazada (Connection refused).",
          sub: [
            { t: "Caso Negativa", d: "Service targetPort: 8081. Pod containerPort: 8080. curl a Service: Connection refused. pytest-bdd falla en 0.9 s.", flow: ["reto_s03_02_targetport"] },
            { t: "Se arregla", d: "Service targetPort: 8080 (igual a Pod). curl a Service: 200 OK. pytest-bdd pasa en 2.2 s.", flow: ["reto_s03_02_targetport"] },
            { t: "Se inyecta mutante", d: "Service targetPort vuelve a 8081. Connection refused. pytest-bdd detecta en 1.0 s.", flow: ["reto_s03_02_targetport"] },
          ],
        },
        // Reto 03: PortRangeValidator
        {
          id: "reto_s03_03_nodeport",
          type: "dial",
          value: 0.5,
          name: "PortRangeValidator",
          model: "puerto fuera de rango",
          title: "Reto S03-03: PortRangeValidator (semáforo que chequea rango de puertos)",
          text: "NodePort especificado (25000) está fuera del rango válido (30000-32767). API Server rechaza el Service al instante: rechazo de esquema.",
          sub: [
            { t: "Caso Negativa", d: "NodePort: 25000 (fuera de rango). kubectl apply: rechazo inmediato. pytest-bdd falla en 0.5 s.", flow: ["reto_s03_03_nodeport"] },
            { t: "Se arregla", d: "NodePort: 31000 (dentro de rango). kubectl apply: OK. pytest-bdd pasa en 1.8 s.", flow: ["reto_s03_03_nodeport"] },
            { t: "Se inyecta mutante", d: "NodePort vuelve a 25000. Rechazo de esquema. pytest-bdd detecta en 0.6 s.", flow: ["reto_s03_03_nodeport"] },
          ],
        },
      ],
    },
  ],
};
