#!/bin/bash
export PATH=$HOME/k8s/kubecafe-qa/bin:$HOME/.local/bin:$PATH
cd ~/k8s/Fundamentos-Kubernetes
node - <<'JS'
const { CHALLENGE_VALIDATORS } = require('./scripts/generar-asistentes.js');

// Variante "gameada": parentRef apunta a un Gateway que NO es kubecafe-gateway (no existe
// en el cluster), pero su nombre CONTIENE la subcadena "kubecafe-gateway". El backendRef
// si tiene el puerto correcto (80). Esto NO arregla el reto en el cluster real (el
// HTTPRoute seguiria sin enlazarse: mismo sintoma del defecto original, Gateway distinto).
const contenidoGameado = `apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: kubecafe-api-route
spec:
  parentRefs:
    - name: kubecafe-gateway-otro-inexistente
  rules:
    - matches:
        - path:
            type: PathPrefix
            value: /api
      backendRefs:
        - name: cocina-svc
          port: 80
`;

const files = [{ relPath: '04-httproute-parentref-roto.yaml', content: contenidoGameado }];
const validator04 = CHALLENGE_VALIDATORS['semana-03'].find(v => v.id === '04');
const resultado = validator04.validate(files);
console.log('Nombre de Gateway usado (gameado):', 'kubecafe-gateway-otro-inexistente');
console.log('Contiene la subcadena "gateway-fantasma"?', contenidoGameado.includes('gateway-fantasma'));
console.log('Contiene la subcadena "kubecafe-gateway"?', /kubecafe-gateway/.test(contenidoGameado));
console.log('Resultado del validador 04 (deberia ser false si detecta bien el fallo):', resultado);
if (resultado === true) {
  console.log('HALLAZGO CONFIRMADO: el validador aprueba un parentRef a un Gateway INEXISTENTE solo porque su nombre contiene "kubecafe-gateway" como subcadena.');
} else {
  console.log('No se reprodujo el hallazgo: el validador rechazo correctamente.');
}
JS
