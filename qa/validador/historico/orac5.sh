set -u; export PATH=$HOME/.local/bin:$PATH
D=/root/k8s/kubecafe-qa/val-oraculo2; T=$(date +%H%M%S)
k(){ kubectl --context kind-kubecafe "$@"; }
r(){ echo "$1 | $2 | $3"; }
for n in v18 v20 n06; do k create ns kcqa-p$T-$n >/dev/null; done
k -n kcqa-p$T-v18 apply -f $D/V18/01-configmap-clave-inexistente.yaml >/dev/null 2>&1
k -n kcqa-p$T-v20 apply -f $D/V20/05-configmap-volumen-roto.yaml >/dev/null 2>&1
k -n kcqa-p$T-n06 apply -f $D/N06/02-service-targetport-incorrecto.yaml >/dev/null
sleep 55
r V18 "roto si el Pod no arranca" "$(k -n kcqa-p$T-v18 get pod barista-reto-01 -o jsonpath='{.status.phase} reason={.status.containerStatuses[0].state.waiting.reason}' 2>/dev/null)"
r V20 "roto si el Pod no llega a Running" "$(k -n kcqa-p$T-v20 get pod web-reto-05 -o jsonpath='{.status.phase} reason={.status.containerStatuses[0].state.waiting.reason}' 2>/dev/null)"
r N06 "valido si curl al Service responde 200" "endpoints=[$(k -n kcqa-p$T-n06 get endpoints caja-svc -o jsonpath='{.subsets[*].ports[*].port}' 2>/dev/null)] http=$(k -n kcqa-p$T-n06 run c --image=busybox:1.36 --restart=Never --rm -i --quiet --command -- wget -S -T4 -O- http://caja-svc 2>&1 | grep -m1 -oE 'HTTP/1.[01] [0-9]+' || echo sin-respuesta)"
for n in v18 v20 n06; do k delete ns kcqa-p$T-$n --wait=false >/dev/null 2>&1; done
