# Matriz de trazabilidad - Semana 01 (Arquitectura de Kubernetes y Pods) - criguex

Generado automaticamente por `qa/semana-01/run.sh` en la corrida `20261202-121020`.
Evidencia completa de esta corrida: `evidencias/semana-01/20261202-121020/`

| REQ-ID | Reto | Caso | Comando | Esperado | Obtenido | Evidencia | Estado |
|---|---|---|---|---|---|---|---|
| Validador del bot (generar-asistentes.js) debe reportar 4/4 en semana-01 | validador-oficial | oficial | `bash scripts/verificar-reto.sh criguex semana-01 && node evaluateUserProgress + test-validadores.js` | exit 0 en los 3 (4/4) | verif=0 eval=0 smoke=0 | `evidencias/semana-01/20261202-121020/{validador-oficial.log,evaluateUserProgress.log,test-validadores.log}` | PASA |
| Los 4 YAML corregidos deben pasar kubectl apply --dry-run=server y yamllint -c .yamllint.yml | estaticos | dry-run+yamllint | `kubectl apply --dry-run=server -f <archivo>; yamllint -c .yamllint.yml <archivo>` | exit 0 en todos | ver logs (ok=1) | `evidencias/semana-01/20261202-121020/00-estaticos/{dry-run-server.log,yamllint.log}` | PASA |
| REQ-01 | 01-pod-con-errores | negativa | `kubectl apply -f 01-pod-con-errores.yaml (original) -n kcqa-s01-r01-pod-errores; kubectl get pod reto-01-imagen` | NO CUMPLE (el Pod original ni siquiera llega a crearse: containerPort fuera de rango) | NO CUMPLE (pod_existe=false) | `evidencias/semana-01/20261202-121020/01-pod-con-errores/negativa.log` | PASA |
| REQ-01 | 01-pod-con-errores | positiva | `kubectl apply -f 01-pod-con-errores.yaml (criguex) -n kcqa-s01-r01-pod-errores; medir phase+restarts a los 10s y a los 30s` | CUMPLE (Running, 0 reinicios, en ambas mediciones) | CUMPLE (t10=Running/0 t30=Running/0) | `evidencias/semana-01/20261202-121020/01-pod-con-errores/positiva.log` | PASA |
| REQ-01 | 01-pod-con-errores | mutante-imagen | `revertir image a nginx:version-fantasma-999 en copia temporal; kubectl apply; medir phase` | NO CUMPLE (mutante debe quedar MUERTO/detectado) | NO CUMPLE (phase=Pending) | `evidencias/semana-01/20261202-121020/01-pod-con-errores/mutante-imagen.log` | PASA |
| REQ-01 | 01-pod-con-errores | mutante-puerto | `revertir containerPort a 80809 en copia temporal; kubectl apply; verificar si el Pod se crea` | NO CUMPLE (mutante debe quedar MUERTO/detectado: el API server rechaza el manifiesto) | NO CUMPLE (pod_existe=false) | `evidencias/semana-01/20261202-121020/01-pod-con-errores/mutante-puerto.log` | PASA |
| REQ-02 | 02-pod-crashloop | negativa | `kubectl apply -f 02-pod-crashloop.yaml (original) -n kcqa-s01-r02-pod-crashloop; sleep 10; kubectl get pod + logs` | NO CUMPLE (se espera CrashLoopBackOff con reinicios) | NO CUMPLE (phase=Running restarts=1) | `evidencias/semana-01/20261202-121020/02-pod-crashloop/negativa.log` | PASA |
| REQ-02 | 02-pod-crashloop | positiva | `kubectl apply -f 02-pod-crashloop.yaml (criguex) -n kcqa-s01-r02-pod-crashloop; medir phase+restarts a los 5s y a los 25s` | CUMPLE (Running, 0 reinicios, en ambas mediciones) | CUMPLE (t5=Running/0 t25=Running/0) | `evidencias/semana-01/20261202-121020/02-pod-crashloop/positiva.log` | PASA |
| REQ-02 | 02-pod-crashloop | mutante | `revertir 'echo' a 'echho' en copia temporal; kubectl apply; medir restarts` | NO CUMPLE (mutante debe quedar MUERTO/detectado, vuelven los reinicios) | NO CUMPLE (restarts=1) | `evidencias/semana-01/20261202-121020/02-pod-crashloop/mutante.log` | PASA |
| REQ-03 | 03-pod-pendiente-infinito | negativa | `kubectl apply -f 03-pod-pendiente-infinito.yaml (original) -n kcqa-s01-r03-pod-pendiente; sleep 8; kubectl describe pod (Events)` | NO CUMPLE (se espera Pending indefinido por falta de recursos) | NO CUMPLE (phase=Pending) | `evidencias/semana-01/20261202-121020/03-pod-pendiente-infinito/negativa.log` | PASA |
| REQ-03 | 03-pod-pendiente-infinito | positiva | `kubectl apply -f 03-pod-pendiente-infinito.yaml (criguex) -n kcqa-s01-r03-pod-pendiente; medir phase a los 10s y a los 30s` | CUMPLE (Running en ambas mediciones) | CUMPLE (t10=Running t30=Running) | `evidencias/semana-01/20261202-121020/03-pod-pendiente-infinito/positiva.log` | PASA |
| REQ-03 | 03-pod-pendiente-infinito | mutante-memory | `revertir memory a 500Gi en copia temporal; kubectl apply; medir phase` | NO CUMPLE (mutante debe quedar MUERTO/detectado: vuelve Pending) | NO CUMPLE (phase=Pending) | `evidencias/semana-01/20261202-121020/03-pod-pendiente-infinito/mutante-memory.log` | PASA |
| REQ-03 | 03-pod-pendiente-infinito | mutante-cpu | `revertir cpu a 64 en copia temporal; kubectl apply; medir phase` | NO CUMPLE (mutante debe quedar MUERTO/detectado: vuelve Pending) | NO CUMPLE (phase=Pending) | `evidencias/semana-01/20261202-121020/03-pod-pendiente-infinito/mutante-cpu.log` | PASA |
| REQ-04 | 04-pod-yaml-molesto | negativa | `kubectl apply -f 04-pod-yaml-molesto.yaml (original) -n kcqa-s01-r04-pod-yaml` | NO CUMPLE (el API server rechaza el manifiesto de inmediato) | NO CUMPLE (exit=1) | `evidencias/semana-01/20261202-121020/04-pod-yaml-molesto/negativa.log` | PASA |
| REQ-04 | 04-pod-yaml-molesto | positiva | `kubectl apply -f 04-pod-yaml-molesto.yaml (criguex) -n kcqa-s01-r04-pod-yaml; medir phase a los 10s y a los 30s` | CUMPLE (apply acepta el manifiesto y el Pod llega a Running) | CUMPLE (t10=Running t30=Running) | `evidencias/semana-01/20261202-121020/04-pod-yaml-molesto/positiva.log` | PASA |
| REQ-04 | 04-pod-yaml-molesto | mutante-apiversion | `revertir apiVersion a v2 en copia temporal; kubectl apply` | NO CUMPLE (mutante debe quedar MUERTO/detectado: rechazo del API server) | NO CUMPLE (exit=1) | `evidencias/semana-01/20261202-121020/04-pod-yaml-molesto/mutante-apiversion.log` | PASA |
| REQ-04 | 04-pod-yaml-molesto | mutante-imaeg | `revertir 'image' a 'imaeg' en copia temporal; kubectl apply` | NO CUMPLE (mutante debe quedar MUERTO/detectado: campo desconocido) | NO CUMPLE (exit=1) | `evidencias/semana-01/20261202-121020/04-pod-yaml-molesto/mutante-imaeg.log` | PASA |
| REQ-04 | 04-pod-yaml-molesto | mutante-port | `revertir 'containerPort' a 'port' en copia temporal; kubectl apply` | NO CUMPLE (mutante debe quedar MUERTO/detectado: campo desconocido) | NO CUMPLE (exit=1) | `evidencias/semana-01/20261202-121020/04-pod-yaml-molesto/mutante-port.log` | PASA |

## Resumen

- Pasadas: **18**
- Falladas: **0**
- Informativas: **0**
- Total de casos: 18

Una fila `negativa` en PASA significa que la prueba detecto correctamente que el reto 
ORIGINAL no cumple el comportamiento esperado. Una fila `mutante*` en PASA significa que 
el mutante quedo MUERTO (detectado). Una fila en FALLA es una alarma real.

