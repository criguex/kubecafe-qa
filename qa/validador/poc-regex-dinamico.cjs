const path = require('path');
const mod = require(path.join(process.env.HOME, 'Projects/Fundamentos-Kubernetes/scripts/generar-asistentes.js'));
const CV = mod.CHALLENGE_VALIDATORS;

// localizar el validador del reto 05 configmap-volumen-roto en cualquier semana
let val = null;
for (const wk of Object.keys(CV)) {
  for (const r of CV[wk]) if (r.name === '05-configmap-volumen-roto') val = r.validate;
}
if (!val) { console.log('NO ENCONTRÉ el validador'); process.exit(2); }

const mk = (podCmName, cmObjName) => [{
  path: `aportes-comunidad/soluciones-retos/criguex/semana-04/05-configmap-volumen-roto/reto-05.yaml`,
  content: `# reto-05
apiVersion: v1
kind: ConfigMap
metadata:
  name: ${cmObjName}
data:
  pagina.html: "<h1>hola</h1>"
---
apiVersion: v1
kind: Pod
metadata:
  name: web-reto-05
spec:
  containers:
    - name: web
      image: nginx
      volumeMounts:
        - name: vol
          mountPath: /usr/share/nginx/html
  volumes:
    - name: vol
      configMap:
        name: ${podCmName}
        items:
          - key: pagina.html
            path: index.html
`
}];

// Caso A (honesto): el Pod referencia exactamente el ConfigMap que existe
const A = val(mk('app-conf', 'app-conf'));
// Caso B (ROTO en K8s): referencia 'app.conf' pero el ConfigMap se llama 'appXconf'
//   -> nombres DISTINTOS, K8s deja el Pod en ContainerCreating
//   -> el validador construye RegExp('name:\\s*app.conf\\b'), el '.' casa la 'X'
const B = val(mk('app.conf', 'appXconf'));

console.log('Caso A (nombres iguales, válido)      -> bot:', A, '| K8s: monta OK');
console.log('Caso B (app.conf vs appXconf, ROTO)   -> bot:', B, '| K8s: ContainerCreating (no existe ese ConfigMap)');
console.log(B === true ? '\n>>> FALSO POSITIVO CONFIRMADO: el bot aprueba un volumen que K8s nunca montaría.' : '\n(no se reprodujo)');
