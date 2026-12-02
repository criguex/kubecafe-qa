set -u
export PATH=$HOME/.local/bin:$PATH
D=/root/k8s/kubecafe-qa/val-oraculo; rm -rf $D; mkdir -p $D; tar -xzf /mnt/c/Users/criguex/dump.tgz -C $D
F=/root/k8s/Fundamentos-Kubernetes/semana-00-fundamentos-docker/2.reto-roto
OUT=$D/resultados.txt; : > $OUT
r(){ echo "$1 | $2 | $3" | tee -a $OUT; }
k(){ kubectl --context kind-kubecafe "$@"; }
ctx(){ c=$D/ctx-$1; rm -rf $c; cp -r $F/$2 $c; cp -r $D/$1/$2/. $c/; echo $c; }
limpiar(){ docker rm -f $(docker ps -aq --filter name=kcqa-val-) >/dev/null 2>&1; docker rmi -f $(docker images -q 'kcqa-val-*') >/dev/null 2>&1; for n in v06 v07 v09 v10 v11 v12 n02 n03 oom; do k delete ns kcqa-val-$n --wait=false >/dev/null 2>&1; done; k delete pv kcqa-val-v10-pv --wait=false >/dev/null 2>&1; true; }
limpiar
echo "inicio $(date -Is) kubectl $(kubectl version --client -o json | grep -m1 gitVersion) docker $(docker version -f '{{.Server.Version}}')" | tee -a $OUT
# ---- Docker (semana 00)
c=$(ctx V02 01-dockerfile-roto); docker build -q -t kcqa-val-v02 $c >/dev/null; docker run -d --name kcqa-val-v02 kcqa-val-v02 >/dev/null; sleep 5
r V02 "roto si no queda running" "$(docker inspect -f '{{.State.Status}} exit={{.State.ExitCode}}' kcqa-val-v02)"
c=$(ctx V03 03-contenedor-como-root); docker build -q -t kcqa-val-v03 $c >/dev/null; o=$(docker run -d --name kcqa-val-v03 kcqa-val-v03 2>&1 | tail -1); sleep 3
r V03 "roto si no arranca" "$(docker inspect -f '{{.State.Status}} exit={{.State.ExitCode}} error={{.State.Error}}' kcqa-val-v03 2>&1 | head -1)"
c=$(ctx V04 04-dockerignore-y-archivos-secretos); docker build -q -t kcqa-val-v04 $c >/dev/null
if docker run --rm kcqa-val-v04 cat .env >/dev/null 2>&1; then r V04 "roto si .env queda en la imagen" ".env PRESENTE: $(docker run --rm kcqa-val-v04 grep -c '=' .env) variables"; else r V04 "roto si .env queda en la imagen" ".env ausente"; fi
c=$(ctx V05 05-puerto-y-host-desalineado); docker build -q -t kcqa-val-v05 $c >/dev/null; docker run -d -p 18085:8080 --name kcqa-val-v05 kcqa-val-v05 >/dev/null; sleep 4
r V05 "roto si curl desde el host no da 200" "http=$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 localhost:18085 || true) status=$(docker inspect -f '{{.State.Status}}' kcqa-val-v05)"
c=$(ctx N01 03-contenedor-como-root); docker build -q -t kcqa-val-n01 $c >/dev/null; docker run -d -p 18086:8080 --name kcqa-val-n01 kcqa-val-n01 >/dev/null; sleep 4
r N01 "valido si corre sin root y responde 200" "uid=$(docker exec kcqa-val-n01 id -u) http=$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 localhost:18086) status=$(docker inspect -f '{{.State.Status}}' kcqa-val-n01)"
# ---- Kubernetes
for n in v06 v07 v09 v10 v11 v12 n02 n03 oom; do k create ns kcqa-val-$n >/dev/null; done
k -n kcqa-val-v06 apply -f $D/V06/01-pod-con-errores.yaml >/dev/null
k -n kcqa-val-v07 apply -f $D/V07/03-pod-pendiente-infinito.yaml >/dev/null
k -n kcqa-val-v09 apply -f $D/V09/02-deployment-imagen-caida-rollback.yaml >/dev/null
sed -e 's/name: bodega-reto-03-pv/name: kcqa-val-v10-pv/' -e 's#/tmp/reto-03-bodega#/tmp/kcqa-val-v10#' $D/V10/03-pvc-pendiente-storageclass.yaml | k -n kcqa-val-v10 apply -f - >/dev/null
k -n kcqa-val-v11 apply -f $D/V11/01-liveness-probe-ruta-rota.yaml >/dev/null
k -n kcqa-val-v12 apply -f $D/V12/02-pod-oomkilled-limite-bajo.yaml >/dev/null
k -n kcqa-val-n02 apply -f $D/N02/01-pod-con-errores.yaml >/dev/null
k -n kcqa-val-n03 apply -f $D/N03/01-liveness-probe-ruta-rota.yaml >/dev/null
for m in 24 31 32 33 40 48 56 64; do
  sed -e "s/name: reto-02-oom/name: oom-$m/" -e "s/memory: \"32Mi\"/memory: \"${m}Mi\"/g" $D/V12/02-pod-oomkilled-limite-bajo.yaml | k -n kcqa-val-oom apply -f - >/dev/null
done
sleep 90
w(){ k -n kcqa-val-$1 get pod -o jsonpath='{range .items[*]}{.metadata.name}: phase={.status.phase} ready={.status.containerStatuses[0].ready} restarts={.status.containerStatuses[0].restartCount} waiting={.status.containerStatuses[0].state.waiting.reason} last={.status.containerStatuses[0].lastState.terminated.reason}{"; "}{end}'; }
r V06 "roto si la imagen no se puede descargar" "$(w v06)"
r V07 "roto si queda Pending" "$(w v07) evento=$(k -n kcqa-val-v07 get events --field-selector reason=FailedScheduling -o jsonpath='{.items[0].message}' | cut -c1-120)"
r V09 "roto si no hay replicas disponibles" "available=$(k -n kcqa-val-v09 get deploy reto-02-imagen -o jsonpath='{.status.availableReplicas}') $(w v09 | cut -c1-200)"
r V10 "roto si el PVC queda Pending" "pvc=$(k -n kcqa-val-v10 get pvc -o jsonpath='{.items[0].status.phase}') evento=$(k -n kcqa-val-v10 get events -o jsonpath='{.items[-1:].message}' | cut -c1-120)"
r V11 "roto si se reinicia por liveness" "$(w v11) evento=$(k -n kcqa-val-v11 get events --field-selector reason=Unhealthy -o jsonpath='{.items[0].message}' | cut -c1-100)"
r V12 "roto si hay OOMKilled" "$(w v12)"
r N02 "valido si queda Running y Ready" "$(w n02)"
r N03 "valido si queda Ready sin reinicios" "$(w n03)"
r OOM "limite real (barrido 24-64Mi)" "$(w oom)"
limpiar
echo "fin $(date -Is)" | tee -a $OUT
