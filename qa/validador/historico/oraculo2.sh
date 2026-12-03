set -u
export PATH=$HOME/.local/bin:$PATH
D=/root/k8s/kubecafe-qa/val-oraculo; OUT=$D/resultados.txt
k(){ kubectl --context kind-kubecafe "$@"; }
r(){ echo "$1 | $2 | $3" | tee -a $OUT; }
k create ns kcqa-val-oom2 >/dev/null; k create ns kcqa-val-v10c >/dev/null
for m in 25 26 27 28 29 30; do sed -e "s/name: reto-02-oom/name: oom-$m/" -e "s/memory: \"32Mi\"/memory: \"${m}Mi\"/g" $D/V12/02-pod-oomkilled-limite-bajo.yaml | k -n kcqa-val-oom2 apply -f - >/dev/null; done
sed -e 's/name: bodega-reto-03-pv/name: kcqa-val-v10c-pv/' -e 's#/tmp/reto-03-bodega#/tmp/kcqa-val-v10c#' -e 's/storage: 2Gi/storage: 1Gi/' $D/V10/03-pvc-pendiente-storageclass.yaml | k -n kcqa-val-v10c apply -f - >/dev/null
sleep 60
r OOM2 "barrido fino 25-30Mi" "$(k -n kcqa-val-oom2 get pod -o jsonpath='{range .items[*]}{.metadata.name}: restarts={.status.containerStatuses[0].restartCount} last={.status.containerStatuses[0].lastState.terminated.reason}{"; "}{end}')"
r V10-control "mismo archivo con 1Gi: debe quedar Bound" "pvc=$(k -n kcqa-val-v10c get pvc -o jsonpath='{.items[0].status.phase}')"
k delete ns kcqa-val-oom2 kcqa-val-v10c --wait=false >/dev/null; k delete pv kcqa-val-v10c-pv --wait=false >/dev/null
