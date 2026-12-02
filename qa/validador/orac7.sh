set -u; export PATH=$HOME/.local/bin:$PATH
D=/root/k8s/kubecafe-qa/val-oraculo2; T=$(date +%H%M%S)
k(){ kubectl --context kind-kubecafe "$@"; }
k create ns kcqa-n7$T >/dev/null
k -n kcqa-n7$T apply -f $D/N06/02-service-targetport-incorrecto.yaml >/dev/null
sleep 20
echo "evento: $(k -n kcqa-n7$T get events --field-selector reason=FailedScheduling -o jsonpath='{.items[-1:].message}' 2>/dev/null | cut -c1-120)"
echo "pods caja total: $(k -n kcqa-n7$T get pods -l app=kubecafe-caja --no-headers 2>/dev/null | wc -l)"
echo "describe: $(k -n kcqa-n7$T get pod -l app=kubecafe-caja -o jsonpath='{.items[0].status.conditions[?(@.type==\"PodScheduled\")].message}' 2>/dev/null | cut -c1-120)"
k delete ns kcqa-n7$T --wait=false >/dev/null 2>&1
