set -u; export PATH=$HOME/.local/bin:$PATH
D=/root/k8s/kubecafe-qa/val-oraculo2; rm -rf $D; mkdir -p $D; tar -xzf /mnt/c/Users/criguex/dump2.tgz -C $D 2>/dev/null
k(){ kubectl --context kind-kubecafe "$@"; }
r(){ echo "$1 | $2 | $3"; }
for n in v16 v17 v18 v19 v20 n06; do k delete ns kcqa-o-$n --wait=false >/dev/null 2>&1; k create ns kcqa-o-$n >/dev/null; done
k -n kcqa-o-v16 apply -f $D/V16/01-service-selector-roto.yaml >/dev/null
k -n kcqa-o-v17 apply -f $D/V17/02-service-targetport-incorrecto.yaml >/dev/null
k -n kcqa-o-v18 apply -f $D/V18/01-configmap-clave-inexistente.yaml >/dev/null 2>&1
v19err=$(k -n kcqa-o-v19 apply -f $D/V19/02-secret-base64-roto.yaml 2>&1 | grep -i -m1 base64)
k -n kcqa-o-v20 apply -f $D/V20/05-configmap-volumen-roto.yaml >/dev/null 2>&1
k -n kcqa-o-n06 apply -f $D/N06/02-service-targetport-incorrecto.yaml >/dev/null
sleep 50
r V16 "roto si Endpoints del Service vacios" "endpoints=[$(k -n kcqa-o-v16 get endpoints barra-svc -o jsonpath='{.subsets[*].addresses[*].ip}' 2>/dev/null)]"
r V17 "roto si curl al Service no responde 200" "http=$(k -n kcqa-o-v17 run c --image=busybox:1.36 --restart=Never --rm -i --quiet --command -- wget -S -T4 -O- http://caja-svc 2>&1 | grep -m1 -oE 'HTTP/1.[01] [0-9]+' || echo sin-respuesta)"
r V18 "roto si el Pod no arranca" "$(k -n kcqa-o-v18 get pod barista-reto-01 -o jsonpath='{.status.phase} {.status.containerStatuses[0].state.waiting.reason}' 2>/dev/null)"
r V19 "roto si kubectl rechaza el Secret" "apply_error=[${v19err:-ninguno}]"
r V20 "roto si el Pod no llega a Running" "$(k -n kcqa-o-v20 get pod web-reto-05 -o jsonpath='{.status.phase} {.status.containerStatuses[0].state.waiting.reason}' 2>/dev/null)"
r N06 "valido si curl al Service responde 200" "http=$(k -n kcqa-o-n06 run c --image=busybox:1.36 --restart=Never --rm -i --quiet --command -- wget -S -T4 -O- http://caja-svc 2>&1 | grep -m1 -oE 'HTTP/1.[01] [0-9]+' || echo sin-respuesta)"
for n in v16 v17 v18 v19 v20 n06; do k delete ns kcqa-o-$n --wait=false >/dev/null 2>&1; done
