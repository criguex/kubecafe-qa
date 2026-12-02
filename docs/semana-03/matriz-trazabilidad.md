# Matriz de trazabilidad - Semana 03 (Services, CoreDNS y Gateway API) - criguex

Generado automaticamente por `qa/semana-03/run.sh` en la corrida `20261202-141345`.
Evidencia completa de esta corrida: `evidencias/semana-03/20261202-141345/`

| REQ-ID | Reto | Caso | Comando | Esperado | Obtenido | Evidencia | Estado |
|---|---|---|---|---|---|---|---|
| Validador del bot (generar-asistentes.js) debe reportar 4/4 en semana-03 | validador-oficial | oficial | `bash scripts/verificar-reto.sh criguex semana-03 && node evaluateUserProgress + test-validadores.js` | exit 0 en los 3 (4/4) | verif=0 eval=0 smoke=0 | `evidencias/semana-03/20261202-141345/{validador-oficial.log,evaluateUserProgress.log,test-validadores.log}` | PASA |
| Los 4 YAML corregidos deben pasar kubectl apply --dry-run=server y yamllint -c .yamllint.yml | estaticos | dry-run+yamllint | `kubectl apply --dry-run=server -f <archivo>; yamllint -c .yamllint.yml <archivo>` | exit 0 en todos | ver logs (ok=1) | `evidencias/semana-03/20261202-141345/00-estaticos/{dry-run-server.log,yamllint.log}` | PASA |
| REQ-01 | 01-service-selector-roto | negativa | `kubectl apply -f 01-service-selector-roto.yaml (original) -n kcqa-s03-r01-service-selector; kubectl get endpoints barra-svc -o jsonpath='{.subsets}'` | NO CUMPLE (Endpoints vacios: el selector no coincide con la etiqueta del Pod) | NO CUMPLE (subsets='') | `evidencias/semana-03/20261202-141345/01-service-selector-roto/negativa.log` | PASA |
| REQ-01 | 01-service-selector-roto | positiva | `kubectl apply -f 01-service-selector-roto.yaml (criguex) -n kcqa-s03-r01-service-selector; curl desde Pod cliente a http://barra-svc` | CUMPLE (Endpoints no vacios, curl 200) | CUMPLE (subsets_no_vacio=si http_code=200) | `evidencias/semana-03/20261202-141345/01-service-selector-roto/positiva.log` | PASA |
| REQ-01 | 01-service-selector-roto | mutante | `revertir selector del Service a 'app: barra-equivocada' en copia temporal (mutate_service_selector.py); kubectl apply` | NO CUMPLE (mutante debe quedar MUERTO/detectado: Endpoints vacios de nuevo) | NO CUMPLE (subsets='') | `evidencias/semana-03/20261202-141345/01-service-selector-roto/mutante.log` | PASA |
| REQ-02 | 02-service-targetport-incorrecto | negativa | `kubectl apply -f 02-service-targetport-incorrecto.yaml (original) -n kcqa-s03-r02-service-targetport; curl desde Pod cliente a http://caja-svc` | NO CUMPLE (connection refused: targetPort 9090 no coincide con containerPort 80) | NO CUMPLE (http_code=000) | `evidencias/semana-03/20261202-141345/02-service-targetport-incorrecto/negativa.log` | PASA |
| REQ-02 | 02-service-targetport-incorrecto | positiva | `kubectl apply -f 02-service-targetport-incorrecto.yaml (criguex) -n kcqa-s03-r02-service-targetport; curl desde Pod cliente a http://caja-svc` | CUMPLE (curl 200) | CUMPLE (http_code=200) | `evidencias/semana-03/20261202-141345/02-service-targetport-incorrecto/positiva.log` | PASA |
| REQ-02 | 02-service-targetport-incorrecto | mutante | `revertir targetPort a 9090 en copia temporal (mutate_line.py); kubectl apply; curl` | NO CUMPLE (mutante debe quedar MUERTO/detectado: connection refused de nuevo) | NO CUMPLE (http_code=000) | `evidencias/semana-03/20261202-141345/02-service-targetport-incorrecto/mutante.log` | PASA |
| REQ-03 | 03-nodeport-fuera-de-rango | negativa | `kubectl apply -f 03-nodeport-fuera-de-rango.yaml (original) -n kcqa-s03-r03-nodeport` | NO CUMPLE (el API Server rechaza el Service: nodePort 8080 fuera de 30000-32767) | NO CUMPLE (exit=1) | `evidencias/semana-03/20261202-141345/03-nodeport-fuera-de-rango/negativa.log` | PASA |
| REQ-03 | 03-nodeport-fuera-de-rango | positiva | `kubectl apply -f 03-nodeport-fuera-de-rango.yaml (criguex) -n kcqa-s03-r03-nodeport; curl http://<node-ip>:<nodePort> (backend kcqa-menu-backend del arnes)` | CUMPLE (Service creado, nodePort valido, curl 200) | CUMPLE (rc=0 nodePort=30090 http_code=200) | `evidencias/semana-03/20261202-141345/03-nodeport-fuera-de-rango/positiva.log` | PASA |
| REQ-03 | 03-nodeport-fuera-de-rango | mutante | `revertir nodePort a 8080 en copia temporal (mutate_line.py); kubectl apply` | NO CUMPLE (mutante debe quedar MUERTO/detectado: rechazo del API Server) | NO CUMPLE (exit=1) | `evidencias/semana-03/20261202-141345/03-nodeport-fuera-de-rango/mutante.log` | PASA |
| REQ-04 | 04-httproute-parentref-roto | negativa | `kubectl apply -f 04-httproute-parentref-roto.yaml (original) -n kcqa-s03-r04-httproute-gw; kubectl get httproute -o jsonpath='{.status.parents}'` | NO CUMPLE (status.parents vacio: el parentRef 'gateway-fantasma' no existe, el HTTPRoute nunca se enlaza) | NO CUMPLE (parents='') | `evidencias/semana-03/20261202-141345/04-httproute-parentref-roto/negativa.log` | PASA |
| REQ-04 | 04-httproute-parentref-roto | positiva | `kubectl apply -f 04-httproute-parentref-roto.yaml (criguex) -n kcqa-s03-r04-httproute-gw; status.parents[0].conditions Accepted/ResolvedRefs` | CUMPLE (Accepted=True, ResolvedRefs=True; el curl al Gateway llega al backend nginx real, body con firma nginx) | CUMPLE (accepted=True resolvedRefs=True) | `evidencias/semana-03/20261202-141345/04-httproute-parentref-roto/positiva.log` | PASA |
| REQ-04 | 04-httproute-parentref-roto | mutante | `revertir parentRefs.name a 'gateway-fantasma' en copia temporal (mutate_line.py); kubectl apply; status.parents` | NO CUMPLE (mutante debe quedar MUERTO/detectado: status.parents vacio de nuevo) | NO CUMPLE (parents='') | `evidencias/semana-03/20261202-141345/04-httproute-parentref-roto/mutante.log` | PASA |

## Resumen

- Pasadas: **14**
- Falladas: **0**
- Informativas: **0**
- Total de casos: 14

Una fila `negativa` en PASA significa que la prueba detecto correctamente que el reto 
ORIGINAL no cumple el comportamiento esperado (Endpoints vacios, connection refused, 
rechazo del API Server, o HTTPRoute sin status.parents segun el reto). Una fila `mutante` 
en PASA significa que el mutante quedo MUERTO (detectado). Una fila en FALLA es una alarma real.

