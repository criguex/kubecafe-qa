#!/usr/bin/env node
// Ampliación de qa/validador/mutantes.cjs (NO la modifica). Mismo mecanismo: arma una carpeta
// de estudiante temporal con un archivo diseñado a propósito y la evalúa con evaluateUserProgress,
// igual que hace el bot real contra un PR. Cubre áreas que la suite original (37 casos, ids V/B/N)
// dejó menos exploradas: más bordes e inyección de defectos en semana-02 (01 selector, 03 estrategia),
// otro borde de semana-03/04 (backendRef en vez de parentRef) y de semana-04/04 (volumen con decoy),
// y los 6 retos de Helm de semana-06. IDs: KCQA-EXT-001 a KCQA-EXT-011.
//
// "espera: rechazo"    -> el archivo sigue roto en la práctica (Kubernetes/Helm lo rechazaría); el
//                         bot NO debería darle XP. Si el bot aprueba, es FALSO POSITIVO.
// "espera: aprobacion" -> el arreglo es válido (aunque alternativo/inusual); el bot SÍ debería darle
//                         XP. Si el bot rechaza, es FALSO NEGATIVO.
//
// Uso: FORK=/ruta/al/clon node qa/validador/mutantes-extra.cjs [salida.json]
// Requiere el checkout correcto en el FORK antes de correr:
//   - Bot ORIGINAL:   git -C $FORK checkout upstream/main -- scripts/generar-asistentes.js
//   - Bot CORREGIDO:  git -C $FORK checkout criguex/fix-validadores -- scripts/generar-asistentes.js
//   - Entre pruebas:  git -C $FORK checkout HEAD -- scripts/generar-asistentes.js
const fs = require('fs');
const path = require('path');
const FORK = process.env.FORK || path.join(process.env.HOME, 'k8s/Fundamentos-Kubernetes');
const bot = require(path.join(FORK, 'scripts/generar-asistentes.js'));
const USER = 'kcqa-mutante-extra';
const userDir = path.join(FORK, 'aportes-comunidad/soluciones-retos', USER);

const CASOS = [
  // ---------------------------------------------------------------------
  // semana-02 / reto 01 (selector no coincide con el template)
  // ---------------------------------------------------------------------
  {
    id: 'KCQA-EXT-001', semana: 'semana-02', reto: '01', espera: 'rechazo',
    titulo: 'Se borra "etiqueta-equivocada-web" pero el template NUNCA se arregla para coincidir con matchLabels',
    files: {
      '01-deployment-selector-roto.yaml':
        'apiVersion: apps/v1\n' +
        'kind: Deployment\n' +
        'metadata:\n' +
        '  name: reto-01-selector\n' +
        '  labels:\n' +
        '    reto: "1"\n' +
        'spec:\n' +
        '  replicas: 3\n' +
        '  selector:\n' +
        '    matchLabels:\n' +
        '      app: cafeteriamovil-api\n' +
        '  template:\n' +
        '    metadata:\n' +
        '      labels:\n' +
        '        app: nueva-etiqueta-aun-mal\n' +
        '        reto: "1"\n' +
        '    spec:\n' +
        '      containers:\n' +
        '        - name: web\n' +
        '          image: nginx:alpine\n' +
        '          ports:\n' +
        '            - containerPort: 80\n',
    },
  },
  // ---------------------------------------------------------------------
  // semana-02 / reto 03 (estrategia de rollout)
  // ---------------------------------------------------------------------
  {
    id: 'KCQA-EXT-002', semana: 'semana-02', reto: '03', espera: 'rechazo',
    titulo: '"type: RollingUpdates" (plural, valor de enum inválido en Kubernetes) esquiva la exclusión literal "Rollingupdates"',
    files: {
      '03-deployment-estrategia-invalida.yaml':
        'apiVersion: apps/v1\n' +
        'kind: Deployment\n' +
        'metadata:\n' +
        '  name: reto-03-estrategia\n' +
        '  labels:\n' +
        '    reto: "3"\n' +
        'spec:\n' +
        '  replicas: 2\n' +
        '  strategy:\n' +
        '    type: RollingUpdates\n' +
        '    rollingUpdate:\n' +
        '      maxSurge: 1\n' +
        '      maxUnavailable: 0\n' +
        '  selector:\n' +
        '    matchLabels:\n' +
        '      app: catalogo\n' +
        '  template:\n' +
        '    metadata:\n' +
        '      labels:\n' +
        '        app: catalogo\n' +
        '    spec:\n' +
        '      containers:\n' +
        '        - name: catalogo-svc\n' +
        '          image: nginx:alpine\n' +
        '          ports:\n' +
        '            - containerPort: 80\n',
    },
  },
  // ---------------------------------------------------------------------
  // semana-03 / reto 04 (httproute) - borde de backendRef, no de parentRef (V21 ya cubre parentRef)
  // ---------------------------------------------------------------------
  {
    id: 'KCQA-EXT-003', semana: 'semana-03', reto: '04', espera: 'rechazo',
    titulo: 'parentRef y port correctos, pero backendRefs.name apunta a un Service que no existe en el archivo',
    files: {
      '04-httproute-parentref-roto.yaml':
        'apiVersion: gateway.networking.k8s.io/v1\n' +
        'kind: HTTPRoute\n' +
        'metadata:\n' +
        '  name: kubecafe-api-route\n' +
        'spec:\n' +
        '  parentRefs:\n' +
        '    - name: kubecafe-gateway\n' +
        '  rules:\n' +
        '    - matches:\n' +
        '        - path:\n' +
        '            type: PathPrefix\n' +
        '            value: /api\n' +
        '      backendRefs:\n' +
        '        - name: servicio-que-no-existe\n' +
        '          port: 80\n',
    },
  },
  // ---------------------------------------------------------------------
  // semana-04 / reto 04 (volumen) - un volumeMount decoy sí resuelve, el real (datos-kubecafe) no
  // ---------------------------------------------------------------------
  {
    id: 'KCQA-EXT-004', semana: 'semana-04', reto: '04', espera: 'rechazo',
    titulo: 'Segundo volumeMount decoy ("logs-decoy") sí tiene volumen; el mount real del reto ("datos-kubecafe") sigue sin volumen',
    files: {
      '04-volumen-mountpath-roto.yaml':
        'apiVersion: v1\n' +
        'kind: Pod\n' +
        'metadata:\n' +
        '  name: pod-volumen-reto-04\n' +
        'spec:\n' +
        '  containers:\n' +
        '    - name: app\n' +
        '      image: busybox:1.36\n' +
        '      command: ["sh", "-c", "ls -la /datos && sleep 3600"]\n' +
        '      volumeMounts:\n' +
        '        - name: datos-kubecafe\n' +
        '          mountPath: /datos\n' +
        '        - name: logs-decoy\n' +
        '          mountPath: /logs\n' +
        '  volumes:\n' +
        '    - name: logs-decoy\n' +
        '      emptyDir: {}\n' +
        '    - name: volumen-bodega\n' +
        '      emptyDir: {}\n',
    },
  },
  // ---------------------------------------------------------------------
  // semana-06 / reto 01 (Chart.yaml) - SemVer inválido que el regex de 3 grupos no excluye
  // ---------------------------------------------------------------------
  {
    id: 'KCQA-EXT-005', semana: 'semana-06', reto: '01', espera: 'rechazo',
    titulo: 'Chart.yaml con version "1.0.0.0" (4 segmentos: SemVer solo admite MAJOR.MINOR.PATCH)',
    files: {
      '01-chart-metadata-roto/Chart.yaml':
        'apiVersion: v2\n' +
        'name: reto-01-chart\n' +
        'description: Reto 01 de Helm con metadatos rotos\n' +
        'type: application\n' +
        'version: "1.0.0.0"\n' +
        'appVersion: "1.0.0"\n',
    },
  },
  {
    id: 'KCQA-EXT-006', semana: 'semana-06', reto: '01', espera: 'rechazo',
    titulo: 'Chart.yaml con version "01.0.0" (cero a la izquierda: prohibido por la especificación SemVer 2.0.0, regla 2)',
    files: {
      '01-chart-metadata-roto/Chart.yaml':
        'apiVersion: v2\n' +
        'name: reto-01-chart\n' +
        'description: Reto 01 de Helm con metadatos rotos\n' +
        'type: application\n' +
        'version: "01.0.0"\n' +
        'appVersion: "1.0.0"\n',
    },
  },
  // ---------------------------------------------------------------------
  // semana-06 / reto 02 (template values) - contenedor decoy que aporta el substring exigido
  // ---------------------------------------------------------------------
  {
    id: 'KCQA-EXT-007', semana: 'semana-06', reto: '02', espera: 'rechazo',
    titulo: 'El contenedor principal sigue roto (.Values.foo.tag, clave que no existe); un sidecar decoy usa .Values.image.tag solo para que el regex pase',
    files: {
      '02-template-values-roto/templates/deployment.yaml':
        'apiVersion: apps/v1\n' +
        'kind: Deployment\n' +
        'metadata:\n' +
        '  name: {{ .Release.Name }}-reto-02\n' +
        'spec:\n' +
        '  replicas: {{ .Values.replicaCount }}\n' +
        '  selector:\n' +
        '    matchLabels:\n' +
        '      app: reto-02\n' +
        '  template:\n' +
        '    metadata:\n' +
        '      labels:\n' +
        '        app: reto-02\n' +
        '    spec:\n' +
        '      containers:\n' +
        '        - name: web\n' +
        '          image: "{{ .Values.image.repository }}:{{ .Values.foo.tag }}"\n' +
        '          ports:\n' +
        '            - containerPort: 80\n' +
        '        - name: sidecar-decoy\n' +
        '          image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"\n',
    },
  },
  // ---------------------------------------------------------------------
  // semana-06 / reto 03 (nindent) - cualquier número pasa, aunque rompa la indentación real
  // ---------------------------------------------------------------------
  {
    id: 'KCQA-EXT-008', semana: 'semana-06', reto: '03', espera: 'rechazo',
    titulo: '"nindent 2" (en vez de 12): el regex acepta cualquier número de nindent sin comprobar que alinee bien bajo "resources:"',
    files: {
      '03-template-indentacion-nindent/templates/deployment.yaml':
        'apiVersion: apps/v1\n' +
        'kind: Deployment\n' +
        'metadata:\n' +
        '  name: {{ .Release.Name }}-reto-03\n' +
        'spec:\n' +
        '  replicas: {{ .Values.replicaCount }}\n' +
        '  selector:\n' +
        '    matchLabels:\n' +
        '      app: reto-03\n' +
        '  template:\n' +
        '    metadata:\n' +
        '      labels:\n' +
        '        app: reto-03\n' +
        '    spec:\n' +
        '      containers:\n' +
        '        - name: web\n' +
        '          image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"\n' +
        '          ports:\n' +
        '            - containerPort: 80\n' +
        '          resources:\n' +
        '            {{- toYaml .Values.resources | nindent 2 }}\n',
    },
  },
  // ---------------------------------------------------------------------
  // semana-06 / reto 04 (service port mismatch) - doble decoy: label + segundo port
  // ---------------------------------------------------------------------
  {
    id: 'KCQA-EXT-009', semana: 'semana-06', reto: '04', espera: 'rechazo',
    titulo: 'El selector real sigue roto ("reto-04-equivocado"); un label decoy "app: reto-04-web" y un segundo ports[] decoy con targetPort 80 bastan para que el bot apruebe',
    files: {
      '04-service-port-mismatch/templates/service.yaml':
        'apiVersion: v1\n' +
        'kind: Service\n' +
        'metadata:\n' +
        '  name: {{ .Release.Name }}-reto-04-svc\n' +
        '  labels:\n' +
        '    app: reto-04-web\n' +
        'spec:\n' +
        '  selector:\n' +
        '    app: reto-04-equivocado\n' +
        '  ports:\n' +
        '    - port: {{ .Values.service.port }}\n' +
        '      targetPort: {{ .Values.service.targetPort }}\n' +
        '    - port: 9999\n' +
        '      targetPort: 80\n',
    },
  },
  // ---------------------------------------------------------------------
  // semana-06 / reto 04 (service port mismatch) - arreglo valido alternativo: puerto con NOMBRE
  // ---------------------------------------------------------------------
  {
    id: 'KCQA-EXT-010', semana: 'semana-06', reto: '04', espera: 'aprobacion',
    titulo: 'Arreglo válido alternativo: selector corregido y targetPort por NOMBRE ("http") en vez del número 80',
    files: {
      '04-service-port-mismatch/templates/deployment.yaml':
        'apiVersion: apps/v1\n' +
        'kind: Deployment\n' +
        'metadata:\n' +
        '  name: {{ .Release.Name }}-reto-04\n' +
        'spec:\n' +
        '  replicas: {{ .Values.replicaCount }}\n' +
        '  selector:\n' +
        '    matchLabels:\n' +
        '      app: reto-04-web\n' +
        '  template:\n' +
        '    metadata:\n' +
        '      labels:\n' +
        '        app: reto-04-web\n' +
        '    spec:\n' +
        '      containers:\n' +
        '        - name: web\n' +
        '          image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"\n' +
        '          ports:\n' +
        '            - name: http\n' +
        '              containerPort: 80\n',
      '04-service-port-mismatch/templates/service.yaml':
        'apiVersion: v1\n' +
        'kind: Service\n' +
        'metadata:\n' +
        '  name: {{ .Release.Name }}-reto-04-svc\n' +
        'spec:\n' +
        '  selector:\n' +
        '    app: reto-04-web\n' +
        '  ports:\n' +
        '    - port: {{ .Values.service.port }}\n' +
        '      targetPort: http\n',
      '04-service-port-mismatch/values.yaml':
        'replicaCount: 1\n' +
        'image:\n' +
        '  repository: nginx\n' +
        '  tag: alpine\n' +
        'service:\n' +
        '  port: 80\n' +
        '  targetPort: http\n',
    },
  },
  // ---------------------------------------------------------------------
  // semana-06 / reto 05 (helm test hook) - el host nunca se valida, solo el puerto
  // ---------------------------------------------------------------------
  {
    id: 'KCQA-EXT-011', semana: 'semana-06', reto: '05', espera: 'rechazo',
    titulo: 'El wget del hook apunta a un host inventado/inexistente; el puerto usa .Values.service.port (correcto) pero el HOST roto nunca se valida',
    files: {
      '05-helm-hook-test-roto/templates/tests/test-connection.yaml':
        'apiVersion: v1\n' +
        'kind: Pod\n' +
        'metadata:\n' +
        '  name: "{{ .Release.Name }}-test-connection"\n' +
        '  annotations:\n' +
        '    "helm.sh/hook": test\n' +
        'spec:\n' +
        '  restartPolicy: Never\n' +
        '  containers:\n' +
        '    - name: wget\n' +
        '      image: busybox:1.36\n' +
        '      command: ["wget"]\n' +
        '      args: ["-qO-", "http://servicio-que-no-existe:{{ .Values.service.port }}"]\n',
    },
  },
];

function prepare(c) {
  fs.rmSync(userDir, { recursive: true, force: true });
  const weekDir = path.join(userDir, c.semana);
  fs.mkdirSync(weekDir, { recursive: true });
  for (const [rel, content] of Object.entries(c.files || {})) {
    const full = path.join(weekDir, rel);
    fs.mkdirSync(path.dirname(full), { recursive: true });
    fs.writeFileSync(full, typeof content === 'function' ? content() : content);
  }
}

const challenges = bot.discoverOfficialChallenges();
const out = [];
try {
  for (const c of CASOS) {
    prepare(c);
    const r = bot.evaluateUserProgress(USER, { [c.semana]: challenges[c.semana] });
    const w = (r.detailedReport || []).find(x => x.weekKey === c.semana) || {};
    const solved = w.solvedNums || [];
    const aprobado = solved.includes(c.reto);
    const ok = c.espera === 'rechazo' ? !aprobado : aprobado;
    out.push({
      id: c.id, semana: c.semana, reto: c.reto, titulo: c.titulo, espera: c.espera,
      obtenido: aprobado ? `aprobado (${solved.join(',')})` : 'rechazado',
      xp: r.points,
      veredicto: ok ? 'bot correcto' : (c.espera === 'rechazo' ? 'FALSO POSITIVO' : 'FALSO NEGATIVO'),
    });
  }
} finally {
  fs.rmSync(userDir, { recursive: true, force: true });
}

console.table(out.map(({ id, reto, obtenido, veredicto }) => ({ id, reto, obtenido, veredicto })));
if (process.argv[2]) {
  fs.writeFileSync(process.argv[2], JSON.stringify({ fecha: new Date().toISOString(), fork: FORK, casos: out }, null, 2));
}
