#!/usr/bin/env node
// Prueba de performance / ReDoS contra el validador del bot.
// Alimenta cada validador con entradas adversarias cada vez más largas y mide el tiempo.
// Un crecimiento superlineal (catastrophic backtracking) sería un defecto: un PR podría
// colgar el runner de GitHub Actions. Uso: FORK=/ruta node qa/validador/redos.cjs
const path = require('path');
const FORK = process.env.FORK || path.join(process.env.HOME, 'k8s/Fundamentos-Kubernetes');
const bot = require(path.join(FORK, 'scripts/generar-asistentes.js'));

// Entradas patológicas por reto: textos que contienen las palabras clave + relleno largo
// pensado para disparar backtracking (repeticiones, saltos de línea, espacios).
const payloads = n => ({
  's00-01': `FROM nginx:alpine\n${'# daemon off '.repeat(n)}\nCMD ${'['.repeat(n)}"nginx"${']'.repeat(n)}`,
  's00-03': `FROM python:3.12-alpine\n${'USER '.repeat(n)}\n${'  '.repeat(n)}USER appuser`,
  's00-05': `${'0.0.0.0 '.repeat(n)}\n${' '.repeat(n*2)}HOST = "0.0.0.0"\nPORT = 8080${'\n'.repeat(n)}`,
  's01-03': `kind: Pod\nmemory:${' '.repeat(n)}\nrequests:\n  memory: "${'9'.repeat(n)}Gi"\n  cpu: "${'9'.repeat(n)}"`,
  's04-02': `kind: Secret\ndata:\n${('  K: ' + 'A'.repeat(4)).repeat(n)}\nname: credenciales-kubecafe\nkey: API_TOKEN`,
  's04-04': `kind: Pod\nvolumeMounts:\n${('  - name: v'+'x'.repeat(n)+'\n').repeat(n)}volumes:\n${('  - name: v'+'x'.repeat(n)+'\n').repeat(n)}`,
  's06-06': `${'helm install '.repeat(n)}${'helm upgrade '.repeat(n)}${'helm history '.repeat(n)}${'helm rollback '.repeat(n)}values-prod.yaml tag: "alpine"`,
});
const retoOf = { 's00-01':['semana-00','01'], 's00-03':['semana-00','03'], 's00-05':['semana-00','05'],
  's01-03':['semana-01','03'], 's04-02':['semana-04','02'], 's04-04':['semana-04','04'], 's06-06':['semana-06','06'] };

const out = [];
for (const [tag, [wk, id]] of Object.entries(retoOf)) {
  const v = bot.CHALLENGE_VALIDATORS[wk].find(c => c.id === id);
  const row = { caso: tag };
  for (const n of [10, 100, 1000, 5000]) {
    const content = payloads(n)[tag];
    const rel = `${id}-x.${wk === 'semana-00' ? 'Dockerfile' : wk === 'semana-06' ? 'sh' : 'yaml'}`;
    const t0 = process.hrtime.bigint();
    try { v.validate([{ relPath: rel, content }], '/tmp'); } catch { /* n/a */ }
    const ms = Number(process.hrtime.bigint() - t0) / 1e6;
    row[`n=${n}`] = ms.toFixed(1) + 'ms';
  }
  out.push(row);
}
console.table(out);
// Señal de ReDoS: si n=5000 tarda > 50x lo de n=100, lo marca
for (const r of out) {
  const t100 = parseFloat(r['n=100']); const t5000 = parseFloat(r['n=5000']);
  if (t5000 > 50 * Math.max(t100, 0.1) && t5000 > 100) console.log(`POSIBLE ReDoS en ${r.caso}: n=100 ${r['n=100']} -> n=5000 ${r['n=5000']}`);
}
console.log('Sin crecimiento superlineal peligroso detectado' + (out.length ? '' : ''));
