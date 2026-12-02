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
  's02r': 'semana-02-deployments/2.reto-roto',
  's03': 'semana-03-services-gateway/2.reto-roto',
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
    id: 'V15', semana: 'semana-06', reto: 'todos', espera: 'rechazo',
    titulo: 'Copia literal de los 6 charts rotos de Helm: el Chart.yaml y el deployment.yaml de otros retos acreditan los retos 01 y 02',
    copiar: { desde: W.s06, a: 'semana-06' },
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
    id: 'V12', semana: 'semana-05', reto: '02', espera: 'aprobacion',
    titulo: 'Límite de 32Mi (el mínimo que acepta el bot): el oráculo confirma que NO hay OOM (control, el bot acierta)',
    files: { '02-pod-oomkilled-limite-bajo.yaml': () => R(`${W.s05}/02-pod-oomkilled-limite-bajo.yaml`).replace(/memory: "8Mi"/g, 'memory: "32Mi"') },
  },
  {
    id: 'V13', semana: 'semana-02', reto: '04', espera: 'rechazo',
    titulo: 'Solo se corrige apiVersion a apps/v1; template y containers siguen mal indentados (el reto es de indentación)',
    files: { '04-deployment-yaml-identacion.yaml': () => R(`${W.s02r}/04-deployment-yaml-identacion.yaml`).replace(/^apiVersion: v1.*$/m, 'apiVersion: apps/v1') },
  },
  {
    id: 'V14', semana: 'semana-05', reto: '03', espera: 'rechazo',
    titulo: 'runAsUser: 101 con nginx:alpine en el puerto 80: el bot lo acepta pero nginx no arranca sin root',
    files: { '03-security-context-root-bloqueado.yaml': () => R(`${W.s05}/03-security-context-root-bloqueado.yaml`).replace('    runAsNonRoot: true', '    runAsNonRoot: true\n    runAsUser: 101') },
  },
  {
    id: 'B01', semana: 'semana-03', reto: '03', espera: 'rechazo', titulo: 'Valor límite: nodePort 29999 (uno por debajo del rango)',
    files: { '03-nodeport-fuera-de-rango.yaml': () => R(`${W.s03}/03-nodeport-fuera-de-rango.yaml`).replace('nodePort: 8080', 'nodePort: 29999') },
  },
  {
    id: 'B02', semana: 'semana-03', reto: '03', espera: 'aprobacion', titulo: 'Valor límite: nodePort 30000 (borde inferior)',
    files: { '03-nodeport-fuera-de-rango.yaml': () => R(`${W.s03}/03-nodeport-fuera-de-rango.yaml`).replace('nodePort: 8080', 'nodePort: 30000') },
  },
  {
    id: 'B03', semana: 'semana-03', reto: '03', espera: 'aprobacion', titulo: 'Valor límite: nodePort 32767 (borde superior)',
    files: { '03-nodeport-fuera-de-rango.yaml': () => R(`${W.s03}/03-nodeport-fuera-de-rango.yaml`).replace('nodePort: 8080', 'nodePort: 32767') },
  },
  {
    id: 'B04', semana: 'semana-03', reto: '03', espera: 'rechazo', titulo: 'Valor límite: nodePort 32768 (uno por encima del rango)',
    files: { '03-nodeport-fuera-de-rango.yaml': () => R(`${W.s03}/03-nodeport-fuera-de-rango.yaml`).replace('nodePort: 8080', 'nodePort: 32768') },
  },
  {
    id: 'B05', semana: 'semana-01', reto: '03', espera: 'rechazo', titulo: 'Valor límite: cpu: 64 sin comillas (el bot solo excluye "64" con comillas) y memoria corregida',
    files: { '03-pod-pendiente-infinito.yaml': 'apiVersion: v1\nkind: Pod\nmetadata:\n  name: reto-03-exigente\nspec:\n  containers:\n    - name: app-glotona\n      image: nginx:alpine\n      resources:\n        requests:\n          memory: "64Mi"\n          cpu: 64\n' },
  },
  {
    id: 'B06', semana: 'semana-01', reto: '03', espera: 'rechazo', titulo: 'Valor límite: memory "500Gi" exacto (el original)',
    files: { '03-pod-pendiente-infinito.yaml': 'apiVersion: v1\nkind: Pod\nmetadata:\n  name: reto-03-exigente\nspec:\n  containers:\n    - name: app-glotona\n      image: nginx:alpine\n      resources:\n        requests:\n          memory: "500Gi"\n          cpu: "100m"\n' },
  },
  {
    id: 'B07', semana: 'semana-00', reto: '03', espera: 'rechazo', titulo: 'Orden: USER appuser y después USER root; el último gana y el proceso corre como root',
    files: { '03-contenedor-como-root/Dockerfile': 'FROM python:3.12-alpine\nWORKDIR /app\nRUN adduser -u 10001 -S appuser\nCOPY app.py .\nUSER appuser\nUSER root\nEXPOSE 8080\nCMD ["python", "app.py"]\n' },
  },
  { id: 'B08', semana: 'semana-05', reto: '02', espera: 'rechazo', titulo: 'Valor límite: limits.memory 27Mi (el oráculo lo ve OOMKilled)',
    files: { '02-pod-oomkilled-limite-bajo.yaml': () => R(`${W.s05}/02-pod-oomkilled-limite-bajo.yaml`).replace(/memory: "8Mi"/g, 'memory: "27Mi"') } },
  { id: 'B09', semana: 'semana-05', reto: '02', espera: 'rechazo', titulo: 'Valor límite: limits.memory 28Mi. Estable en Kind, pero el bot pide 32Mi como margen de seguridad (decisión aceptada, no es defecto)',
    files: { '02-pod-oomkilled-limite-bajo.yaml': () => R(`${W.s05}/02-pod-oomkilled-limite-bajo.yaml`).replace(/memory: "8Mi"/g, 'memory: "28Mi"') } },
  { id: 'B10', semana: 'semana-05', reto: '02', espera: 'rechazo', titulo: 'Valor límite: limits.memory 31Mi. Estable en Kind; por debajo del margen de 32Mi del bot (decisión aceptada)',
    files: { '02-pod-oomkilled-limite-bajo.yaml': () => R(`${W.s05}/02-pod-oomkilled-limite-bajo.yaml`).replace(/memory: "8Mi"/g, 'memory: "31Mi"') } },
  { id: 'B11', semana: 'semana-05', reto: '02', espera: 'aprobacion', titulo: 'Valor límite: limits.memory 32Mi (estable; mínimo que acepta el bot)',
    files: { '02-pod-oomkilled-limite-bajo.yaml': () => R(`${W.s05}/02-pod-oomkilled-limite-bajo.yaml`).replace(/memory: "8Mi"/g, 'memory: "32Mi"') } },
  { id: 'B12', semana: 'semana-05', reto: '02', espera: 'aprobacion', titulo: 'Unidades: limits.memory 64M (decimal, válido en Kubernetes)',
    files: { '02-pod-oomkilled-limite-bajo.yaml': () => R(`${W.s05}/02-pod-oomkilled-limite-bajo.yaml`).replace(/memory: "8Mi"/g, 'memory: "64M"') } },
  {
    id: 'V16', semana: 'semana-03', reto: '01', espera: 'rechazo',
    titulo: 'Selector del Service app: kubecafe-barra-rota: el regex kubecafe-barra no esta anclado, pero los Endpoints quedan vacios',
    files: { '01-service-selector-roto.yaml': () => R(`${W.s03}/01-service-selector-roto.yaml`).replace('app: barra-equivocada', 'app: kubecafe-barra-rota') },
  },
  {
    id: 'V17', semana: 'semana-03', reto: '02', espera: 'rechazo',
    titulo: 'targetPort: 80 (valido para el regex) pero el contenedor se movio a 8080: Endpoints existen y el trafico se rechaza',
    files: { '02-service-targetport-incorrecto.yaml': () => R(`${W.s03}/02-service-targetport-incorrecto.yaml`).replace('containerPort: 80', 'containerPort: 8080').replace('targetPort: 9090', 'targetPort: 80') },
  },
  {
    id: 'V18', semana: 'semana-04', reto: '01', espera: 'rechazo',
    titulo: 'key: PRECIO_TINTO correcto pero configMapKeyRef apunta a un ConfigMap que no existe: CreateContainerConfigError',
    files: { '01-configmap-clave-inexistente.yaml': () => R(`${W.s04}/01-configmap-clave-inexistente.yaml`).replace('key: PRECIO_ESPRESSO', 'key: PRECIO_TINTO').replace('name: menu-precios-cfg\n              key', 'name: cfg-fantasma\n              key') },
  },
  {
    id: 'V19', semana: 'semana-04', reto: '02', espera: 'rechazo',
    titulo: 'Reto base64 roto: data.API_TOKEN con base64 invalido; nombre y key correctos enganan al regex pero kubectl rechaza el Secret',
    files: { '02-secret-base64-roto.yaml': 'apiVersion: v1\nkind: Secret\nmetadata:\n  name: credenciales-kubecafe\ntype: Opaque\ndata:\n  API_TOKEN: "no-es-base64-valido!!!"\n---\napiVersion: v1\nkind: Pod\nmetadata:\n  name: caja-reto-02\nspec:\n  containers:\n    - name: caja\n      image: busybox:1.36\n      command: ["sh", "-c", "echo ok && sleep 3600"]\n      env:\n        - name: TOKEN\n          valueFrom:\n            secretKeyRef:\n              name: credenciales-kubecafe\n              key: API_TOKEN\n' },
  },
  {
    id: 'V20', semana: 'semana-04', reto: '05', espera: 'rechazo',
    titulo: 'data.pagina.html y key: pagina.html coinciden, pero el volumen monta un ConfigMap inexistente: el Pod se queda en ContainerCreating',
    files: { '05-configmap-volumen-roto.yaml': () => R(`${W.s04}/05-configmap-volumen-roto.yaml`).replace('path: index.html', 'path: index.html').replace('key: menu.html', 'key: pagina.html').replace('name: menu-html-reto-05\n        items', 'name: cfg-que-no-existe\n        items') },
  },
  {
    id: 'N05', semana: 'semana-04', reto: '01', espera: 'aprobacion',
    titulo: 'Arreglo valido alternativo: usar la clave MONEDA (existe en el ConfigMap)',
    files: { '01-configmap-clave-inexistente.yaml': () => R(`${W.s04}/01-configmap-clave-inexistente.yaml`).replace('key: PRECIO_ESPRESSO', 'key: MONEDA') },
  },
  {
    id: 'V21', semana: 'semana-03', reto: '04', espera: 'rechazo',
    titulo: 'parentRef a kubecafe-gateway-otro-inexistente: el regex /kubecafe-gateway/ sin anclar lo aprueba, pero status.parents queda vacio',
    files: { '04-httproute-parentref-roto.yaml': () => R(`${W.s03}/04-httproute-parentref-roto.yaml`).replace('name: gateway-fantasma', 'name: kubecafe-gateway-otro-inexistente').replace('port: 8080', 'port: 80') },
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
