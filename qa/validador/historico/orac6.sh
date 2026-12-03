set -u; export PATH=$HOME/.local/bin:$PATH
D=/root/k8s/kubecafe-qa/val-oraculo2; T=$(date +%H%M%S)
k(){ kubectl --context kind-kubecafe "$@"; }
k create ns kcqa-n6$T >/dev/null
k -n kcqa-n6$T apply -f $D/N06/02-service-targetport-incorrecto.yaml >/dev/null
k -n kcqa-n6$T rollout status deploy/kubecafe-caja --timeout=70s >/dev/null 2>&1
sleep 3
echo "N06 | pod + endpoints + curl | pod=$(k -n kcqa-n6$T get pod -l app=kubecafe-caja -o jsonpath='{.items[0].status.phase}/{.items[0].status.containerStatuses[0].ready}') ep=[$(k -n kcqa-n6$T get endpoints caja-svc -o jsonpath='{.subsets[*].addresses[*].ip}:{.subsets[*].ports[*].port}')] http=$(k -n kcqa-n6$T run c --image=busybox:1.36 --restart=Never --rm -i --quiet --command -- wget -S -T5 -O- http://caja-svc 2>&1 | grep -m1 -oE 'HTTP/1.[01] [0-9]+' || echo sin-respuesta)"
k delete ns kcqa-n6$T --wait=false >/dev/null 2>&1
