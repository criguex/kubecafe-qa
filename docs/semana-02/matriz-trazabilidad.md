# Matriz de trazabilidad - Semana 02 (Deployments, Replicas y Autorreparacion) - criguex

Generado automaticamente por `qa/semana-02/run.sh` en la corrida `20261202-122143`.
Evidencia completa de esta corrida: `evidencias/semana-02/20261202-122143/`

| REQ-ID | Reto | Caso | Comando | Esperado | Obtenido | Evidencia | Estado |
|---|---|---|---|---|---|---|---|
| Validador del bot (generar-asistentes.js) debe reportar 4/4 en semana-02 | validador-oficial | oficial | `bash scripts/verificar-reto.sh criguex semana-02 && node evaluateUserProgress + test-validadores.js` | exit 0 en los 3 (4/4) | verif=0 eval=0 smoke=0 | `evidencias/semana-02/20261202-122143/{validador-oficial.log,evaluateUserProgress.log,test-validadores.log}` | PASA |
| Los 4 YAML corregidos deben pasar kubectl apply --dry-run=server y yamllint -c .yamllint.yml | estaticos | dry-run+yamllint | `kubectl apply --dry-run=server -f <archivo>; yamllint -c .yamllint.yml <archivo>` | exit 0 en todos | ver logs (ok=1) | `evidencias/semana-02/20261202-122143/00-estaticos/{dry-run-server.log,yamllint.log}` | PASA |
| REQ-01 | 01-deployment-selector-roto | negativa | `kubectl apply -f 01-deployment-selector-roto.yaml (original) -n kcqa-s02-r01-deploy-selector` | NO CUMPLE (el API server rechaza el Deployment: selector no coincide con template.labels) | NO CUMPLE (exit=1) | `evidencias/semana-02/20261202-122143/01-deployment-selector-roto/negativa.log` | PASA |
| REQ-01 | 01-deployment-selector-roto | positiva | `kubectl apply -f 01-deployment-selector-roto.yaml (criguex) -n kcqa-s02-r01-deploy-selector; kubectl rollout status --timeout=60s` | CUMPLE (rollout completo, 3/3 Ready) | NO CUMPLE (rollout_rc=1 ready=) | `evidencias/semana-02/20261202-122143/01-deployment-selector-roto/positiva.log` | FALLA |
| REQ-01 | 01-deployment-selector-roto | mutante | `revertir template.metadata.labels.app a 'etiqueta-equivocada-web' en copia temporal; kubectl apply` | NO CUMPLE (mutante debe quedar MUERTO/detectado: rechazo del API server por selector) | NO CUMPLE (exit=1) | `evidencias/semana-02/20261202-122143/01-deployment-selector-roto/mutante.log` | PASA |
| REQ-02 | 02-deployment-imagen-caida-rollback | negativa | `kubectl apply -f 02-deployment-imagen-caida-rollback.yaml (original) -n kcqa-s02-r02-deploy-rollback; sleep 15; readyReplicas` | NO CUMPLE (0/3 Ready, Pods en ImagePullBackOff) | NO CUMPLE (ready=) | `evidencias/semana-02/20261202-122143/02-deployment-imagen-caida-rollback/negativa.log` | PASA |
| REQ-02 | 02-deployment-imagen-caida-rollback | positiva | `kubectl apply -f 02-deployment-imagen-caida-rollback.yaml (criguex) -n kcqa-s02-r02-deploy-rollback; kubectl rollout status --timeout=60s` | CUMPLE (rollout completo, 3/3 Ready) | NO CUMPLE (rollout_rc=1 ready=) | `evidencias/semana-02/20261202-122143/02-deployment-imagen-caida-rollback/positiva.log` | FALLA |
| REQ-02 | 02-deployment-imagen-caida-rollback | rollback-update-no-tumba-sanas | `kubectl set image deployment/reto-02-imagen app=nginx:version-fantasma-prod-999 -n kcqa-s02-r02-deploy-rollback; sleep 6; contar Pods Running` | CUMPLE (las 3 replicas sanas de la revision 1 siguen Running mientras entra la revision 2 rota) | NO CUMPLE (running=0) | `evidencias/semana-02/20261202-122143/02-deployment-imagen-caida-rollback/rollback-01-set-image.log` | FALLA |
| REQ-02 | 02-deployment-imagen-caida-rollback | rollback-stuck | `kubectl rollout status deployment/reto-02-imagen -n kcqa-s02-r02-deploy-rollback --timeout=15s` | CUMPLE (el rollout NO completa: timeout, el Deployment queda atascado por la imagen rota) | CUMPLE (exit=1, availableReplicas=) | `evidencias/semana-02/20261202-122143/02-deployment-imagen-caida-rollback/rollback-02-stuck.log` | PASA |
| REQ-02 | 02-deployment-imagen-caida-rollback | rollback-history | `kubectl rollout history deployment/reto-02-imagen -n kcqa-s02-r02-deploy-rollback` | 2 revisiones (1=buena, 2=rota) | ver evidencias/semana-02/20261202-122143/02-deployment-imagen-caida-rollback/rollback-03-history.log | `evidencias/semana-02/20261202-122143/02-deployment-imagen-caida-rollback/rollback-03-history.log` | INFO |
| REQ-02 | 02-deployment-imagen-caida-rollback | rollback-undo | `kubectl rollout undo deployment/reto-02-imagen -n kcqa-s02-r02-deploy-rollback; kubectl rollout status --timeout=60s` | CUMPLE (tras el rollback vuelve a 3/3 Ready con la imagen buena) | NO CUMPLE (rollout_rc=1 ready=) | `evidencias/semana-02/20261202-122143/02-deployment-imagen-caida-rollback/rollback-04-undo.log` | FALLA |
| REQ-02 | 02-deployment-imagen-caida-rollback | mutante | `revertir image a nginx:version-fantasma-prod-999 en copia temporal; kubectl apply; kubectl rollout status --timeout=15s` | NO CUMPLE (mutante debe quedar MUERTO/detectado: el rollout no completa) | CUMPLE (rollout_rc=1) | `evidencias/semana-02/20261202-122143/02-deployment-imagen-caida-rollback/mutante.log` | FALLA |
| REQ-03 | 03-deployment-estrategia-invalida | negativa | `kubectl apply -f 03-deployment-estrategia-invalida.yaml (original) -n kcqa-s02-r03-deploy-estrategia` | NO CUMPLE (el API server rechaza el Deployment: campos de estrategia mal anidados) | NO CUMPLE (exit=1) | `evidencias/semana-02/20261202-122143/03-deployment-estrategia-invalida/negativa.log` | PASA |
| REQ-03 | 03-deployment-estrategia-invalida | positiva | `kubectl apply -f 03-...yaml (criguex) -n kcqa-s02-r03-deploy-estrategia; rollout status; kubectl set image (tag valido); rollout status de nuevo` | CUMPLE (2/2 Ready, strategy=RollingUpdate maxSurge=1/maxUnavailable=0, y el rolling update posterior completa) | NO CUMPLE (rollout1_rc=1 ready1= strategy_ok=NO rollout2_rc=1 ready2=) | `evidencias/semana-02/20261202-122143/03-deployment-estrategia-invalida/positiva.log` | FALLA |
| REQ-03 | 03-deployment-estrategia-invalida | mutante | `revertir strategy.type a 'Rollingupdates' en copia temporal; kubectl apply` | NO CUMPLE (mutante debe quedar MUERTO/detectado: valor de enum invalido) | NO CUMPLE (exit=1) | `evidencias/semana-02/20261202-122143/03-deployment-estrategia-invalida/mutante.log` | PASA |
| REQ-04 | 04-deployment-yaml-identacion | negativa | `kubectl apply -f 04-deployment-yaml-identacion.yaml (original) -n kcqa-s02-r04-deploy-yaml` | NO CUMPLE (el API server rechaza el manifiesto: apiVersion/indentacion invalidos) | NO CUMPLE (exit=1) | `evidencias/semana-02/20261202-122143/04-deployment-yaml-identacion/negativa.log` | PASA |
| REQ-04 | 04-deployment-yaml-identacion | positiva | `kubectl apply -f 04-deployment-yaml-identacion.yaml (criguex) -n kcqa-s02-r04-deploy-yaml; kubectl rollout status --timeout=60s` | CUMPLE (rollout completo, 2/2 Ready) | NO CUMPLE (rollout_rc=1 ready=) | `evidencias/semana-02/20261202-122143/04-deployment-yaml-identacion/positiva.log` | FALLA |
| REQ-04 | 04-deployment-yaml-identacion | mutante | `revertir apiVersion a v1 en copia temporal; kubectl apply` | NO CUMPLE (mutante debe quedar MUERTO/detectado: rechazo del API server) | NO CUMPLE (exit=1) | `evidencias/semana-02/20261202-122143/04-deployment-yaml-identacion/mutante.log` | PASA |

## Resumen

- Pasadas: **10**
- Falladas: **7**
- Informativas: **1**
- Total de casos: 18

Una fila `negativa` en PASA significa que la prueba detecto correctamente que el reto 
ORIGINAL no cumple el comportamiento esperado. Las filas `rollback-*` del reto 02 documentan 
el flujo completo de rollback (actualizar a una imagen rota, comprobar que el rollout queda 
atascado sin tumbar las replicas sanas, y deshacer con 'rollout undo'). Una fila `mutante` en 
PASA significa que el mutante quedo MUERTO (detectado). Una fila en FALLA es una alarma real.

