set -u
export PATH=$HOME/.local/bin:$PATH
D=/root/k8s/kubecafe-qa/val-oraculo; rm -rf $D/V13 $D/V14 $D/B05 $D/B07 $D/B12; tar -xzf /mnt/c/Users/criguex/dump.tgz -C $D ./V13 ./V14 ./B05 ./B07 ./B12 2>/dev/null
OUT=$D/resultados.txt; F=/root/k8s/Fundamentos-Kubernetes/semana-00-fundamentos-docker/2.reto-roto
k(){ kubectl --context kind-kubecafe "$@"; }
r(){ echo "$1 | $2 | $3" | tee -a $OUT; }
for n in v13 v14 b05 b12; do k create ns kcqa-val-$n >/dev/null; done
r V13 "roto si kubectl no lo acepta" "$(k -n kcqa-val-v13 apply --dry-run=server -f $D/V13/04-deployment-yaml-identacion.yaml 2>&1 | tail -1 | cut -c1-160)"
k -n kcqa-val-v14 apply -f $D/V14/03-security-context-root-bloqueado.yaml >/dev/null
k -n kcqa-val-b05 apply -f $D/B05/03-pod-pendiente-infinito.yaml >/dev/null
k -n kcqa-val-b12 apply -f $D/B12/02-pod-oomkilled-limite-bajo.yaml >/dev/null
c=$D/ctx-B07; rm -rf $c; cp -r $F/03-contenedor-como-root $c; cp -r $D/B07/03-contenedor-como-root/. $c/
docker build -q -t kcqa-val-b07 $c >/dev/null 2>&1; r B07 "roto si corre como root" "id -u = $(docker run --rm kcqa-val-b07 id -u)"
docker rmi -f kcqa-val-b07 >/dev/null 2>&1
sleep 60
w(){ k -n kcqa-val-$1 get pod -o jsonpath='{range .items[*]}{.metadata.name}: phase={.status.phase} ready={.status.containerStatuses[0].ready} restarts={.status.containerStatuses[0].restartCount} waiting={.status.containerStatuses[0].state.waiting.reason} last={.status.containerStatuses[0].lastState.terminated.reason}{"; "}{end}'; }
r V14 "roto si no queda Ready" "$(w v14) log=$(k -n kcqa-val-v14 logs reto-03-nonroot --previous 2>/dev/null | grep -m1 -iE 'emerg|denied' | cut -c1-140)"
r B05 "roto si queda Pending" "$(w b05) evento=$(k -n kcqa-val-b05 get events --field-selector reason=FailedScheduling -o jsonpath='{.items[0].message}' | cut -c1-110)"
r B12 "valido si queda estable" "$(w b12)"
for n in v13 v14 b05 b12; do k delete ns kcqa-val-$n --wait=false >/dev/null; done
