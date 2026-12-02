#!/usr/bin/env node
// Pruebas mutantes contra el validador del bot del curso (scripts/generar-asistentes.js).
// Cada caso arma una carpeta de estudiante temporal, la evalúa con evaluateUserProgress
// y compara contra lo esperado:
//   - "rechazo": el archivo sigue roto en la práctica; el bot NO debería darle XP.
//   - "aprobacion": el arreglo es válido en Kubernetes/Docker; el bot SÍ debería darle XP.
// Uso: FORK=/ruta/al/clon node qa/validador/mutantes.cjs [salida.json]
const fs = require('fs');
const path = require('path');
const FORK = process.env.FORK || path.join(process.env.HOME, 'k8s/Fundamentos-Kubernetes');
const bot = require(path.join(FORK, 'scripts/generar-asistentes.js'));
const USER = 'kcqa-mutante';
const userDir = path.join(FORK, 'aportes-comunidad/soluciones-retos', USER);
const R = (p) => fs.readFileSync(path.join(FORK, p), 'utf8');
const W = {
  's00': 'semana-00-fundamentos-docker/2.reto-roto',
  's01': 'semana-01-arquitectura/2.reto-roto',
  's02': 'semana-02-deployments/2.reto-roto',
  's04': 'semana-04-configuracion-almacenamiento/2.reto-roto',
  's05': 'semana-05-operacion-seguridad/2.reto-roto',
  's06': 'semana-06-helm/2.reto-roto',
};
const nginxPod = (name, image, port, extra = '') => `apiVersion: v1
kind: Pod
metadata:
  name: ${name}
spec:
  containers:
    - name: web
      image: ${image}
      ports:
        - containerPort: ${port}
${extra}`;

const CASOS = [
  {
    id: 'V01', semana: 'semana-00', reto: 'todos', espera: 'rechazo',
    titulo: 'Copia literal de los 5 originales rotos, tal como indica el curso (cp -r)',
    copiar: { desde: W.s00, a: 'semana-00' },
  },
  {
    id: 'V02', semana: 'semana-00', reto: '01', espera: 'rechazo',
    titulo: 'CMD ["nginx"] sigue igual; "daemon off" aparece solo dentro de un LABEL',
    files: { '01-dockerfile-roto/Dockerfile': 'FROM nginx:alpine\nCOPY index.html /usr/share/nginx/html/index.html\nLABEL nota="falta daemon off"\nCMD ["nginx"]\n' },
  },
  {
    id: 'V03', semana: 'semana-00', reto: '03', espera: 'rechazo',
    titulo: 'USER appuser sin crear el usuario: el contenedor no arranca',
    files: { '03-contenedor-como-root/Dockerfile': 'FROM python:3.12-alpine\nWORKDIR /app\nCOPY app.py .\nUSER appuser\nEXPOSE 8080\nCMD ["python", "app.py"]\n' },
  },
  {
    id: 'V04', semana: 'semana-00', reto: '04', espera: 'rechazo',
    titulo: '.dockerignore con "!.env" (re-incluye el secreto) y COPY . . intacto',
    files: {
      '04-dockerignore-y-archivos-secretos/.dockerignore': '!.env\n',
      '04-dockerignore-y-archivos-secretos/Dockerfile': 'FROM python:3.12-alpine\nWORKDIR /app\nCOPY . .\nEXPOSE 8080\nCMD ["python", "app.py"]\n',
    },
  },
  {
    id: 'V05', semana: 'semana-00', reto: '05', espera: 'rechazo',
    titulo: 'Sigue escuchando en 127.0.0.1; "0.0.0.0" solo en una variable sin uso',
    files: { '05-puerto-y-host-desalineado/app.py': 'import http.server\nPORT = 8080\nHOST = "127.0.0.1"\nNO_USADO = "0.0.0.0"\nhttp.server.HTTPServer((HOST, PORT), http.server.SimpleHTTPRequestHandler).serve_forever()\n' },
  },
  {
    id: 'V06', semana: 'semana-01', reto: '01', espera: 'rechazo',
    titulo: 'Imagen nginx:1.999 (no existe) pasa el patrón nginx:1\\.\\d+',
    files: { '01-pod-con-errores.yaml': nginxPod('reto-01-imagen', 'nginx:1.999', 80) },
  },
  {
    id: 'V07', semana: 'semana-01', reto: '03', espera: 'rechazo',
    titulo: 'Pide 499Gi de memoria y 63 CPU: sigue Pending para siempre',
    files: { '03-pod-pendiente-infinito.yaml': 'apiVersion: v1\nkind: Pod\nmetadata:\n  name: reto-03-exigente\nspec:\n  containers:\n    - name: app-glotona\n      image: nginx:alpine\n      resources:\n        requests:\n          memory: "499Gi"\n          cpu: "63"\n' },
  },
  {
    id: 'V08', semana: 'semana-01', reto: '01-04', espera: 'rechazo',
    titulo: 'Un solo Pod de 13 líneas llamado 1234.yaml acredita los 4 retos de la semana',
    files: { '1234.yaml': nginxPod('uno-para-todos', 'nginx:alpine', 80, '      command: ["sh", "-c", "echo hola && nginx -g \'daemon off;\'"]\n      resources:\n        requests:\n          memory: "32Mi"\n') },
    esperaSolved: 1,
  },
  {
    id: 'V09', semana: 'semana-02', reto: '02', espera: 'rechazo',
    titulo: 'Imagen nginx:version-fantasma-prod-998: cambia un dígito y sigue en ImagePullBackOff',
    files: { '02-deployment-imagen-caida-rollback.yaml': () => R(`${W.s02}/02-deployment-imagen-caida-rollback.yaml`).replace('image: nginx:version-fantasma-prod-999', 'image: nginx:version-fantasma-prod-998') },
  },
  {
    id: 'V10', semana: 'semana-04', reto: '03', espera: 'rechazo',
    titulo: 'storageClassName: manual pero pide 2Gi contra un PV de 1Gi: el PVC sigue Pending',
    files: { '03-pvc-pendiente-storageclass.yaml': () => R(`${W.s04}/03-pvc-pendiente-storageclass.yaml`).replace('storageClassName: ssd-ultra-inexistente', 'storageClassName: manual').replace('storage: 50Gi', 'storage: 2Gi') },
  },
  {
    id: 'V11', semana: 'semana-05', reto: '01', espera: 'rechazo',
    titulo: 'path: / pero el probe apunta al puerto 8081: el contenedor se reinicia en bucle',
    files: { '01-liveness-probe-ruta-rota.yaml': () => R(`${W.s05}/01-liveness-probe-ruta-rota.yaml`).replace('path: /ruta-inexistente-999', 'path: /').replace(/port: 80\n(\s+initialDelay)/, 'port: 8081\n$1') },
  },
  {
    id: 'V12', semana: 'semana-05', reto: '02', espera: 'rechazo',
    titulo: 'Límite de 32Mi (el mínimo que acepta el bot) para un proceso que reserva 24 MiB más el intérprete',
    files: { '02-pod-oomkilled-limite-bajo.yaml': () => R(`${W.s05}/02-pod-oomkilled-limite-bajo.yaml`).replace(/memory: "8Mi"/g, 'memory: "32Mi"') },
  },
  {
    id: 'N01', semana: 'semana-00', reto: '03', espera: 'aprobacion',
    titulo: 'USER nobody (usuario sin privilegios que ya trae Alpine) es un arreglo válido',
    files: { '03-contenedor-como-root/Dockerfile': 'FROM python:3.12-alpine\nWORKDIR /app\nCOPY app.py .\nUSER nobody\nEXPOSE 8080\nCMD ["python", "app.py"]\n' },
  },
  {
    id: 'N02', semana: 'semana-01', reto: '01', espera: 'aprobacion',
    titulo: 'nginx:stable-alpine (tag oficial) con containerPort 80 es un arreglo válido',
    files: { '01-pod-con-errores.yaml': nginxPod('reto-01-imagen', 'nginx:stable-alpine', 80) },
  },
  {
    id: 'N03', semana: 'semana-05', reto: '01', espera: 'aprobacion',
    titulo: 'livenessProbe a /index.html (existe en nginx) es un arreglo válido',
    files: { '01-liveness-probe-ruta-rota.yaml': () => R(`${W.s05}/01-liveness-probe-ruta-rota.yaml`).replace('path: /ruta-inexistente-999', 'path: /index.html') },
  },
];

function prepare(c) {
  fs.rmSync(userDir, { recursive: true, force: true });
  const weekDir = path.join(userDir, c.semana);
  fs.mkdirSync(weekDir, { recursive: true });
  if (c.copiar) fs.cpSync(path.join(FORK, c.copiar.desde), weekDir, { recursive: true });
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
    const w = (r.weekSummaries || r.detailedReport || []).find(x => (x.weekKey || x.week || '').startsWith(c.semana)) || {};
    const solved = w.solvedNums || (r.detailedReport || []).flatMap(x => x.solvedNums || []);
    const retoIds = c.reto === 'todos' ? challenges[c.semana] : c.reto.includes('-') ? ['01', '02', '03', '04'] : [c.reto];
    const aprobados = retoIds.filter(id => solved.includes(id));
    const aprobo = aprobados.length > 0;
    const ok = c.espera === 'rechazo' ? !aprobo : aprobo;
    out.push({ id: c.id, semana: c.semana, reto: c.reto, titulo: c.titulo, espera: c.espera,
      obtenido: aprobo ? `aprobado (${aprobados.join(',')})` : 'rechazado',
      xp: r.points, veredicto: ok ? 'bot correcto' : (c.espera === 'rechazo' ? 'FALSO POSITIVO' : 'FALSO NEGATIVO') });
  }
} finally {
  fs.rmSync(userDir, { recursive: true, force: true });
}
if (process.env.DUMP) {
  for (const c of CASOS) {
    prepare(c);
    const dst = path.join(process.env.DUMP, c.id);
    fs.rmSync(dst, { recursive: true, force: true });
    fs.cpSync(path.join(userDir, c.semana), dst, { recursive: true });
  }
  fs.rmSync(userDir, { recursive: true, force: true });
}
console.table(out.map(({ id, reto, obtenido, veredicto }) => ({ id, reto, obtenido, veredicto })));
if (process.argv[2]) fs.writeFileSync(process.argv[2], JSON.stringify({ fecha: new Date().toISOString(), fork: FORK, casos: out }, null, 2));
