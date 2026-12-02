#!/bin/bash
export PATH=$HOME/.local/bin:$PATH
NS=kcqa-s03-hallazgo-validador
kubectl delete ns "$NS" --ignore-not-found=true --wait=true --timeout=90s >/dev/null 2>&1
kubectl create ns "$NS"

kubectl apply -n "$NS" -f - > /dev/null 2>&1 <<'YAMLEOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: kubecafe-cocina
  labels:
    app: kubecafe-cocina
spec:
  replicas: 1
  selector:
    matchLabels:
      app: kubecafe-cocina
  template:
    metadata:
      labels:
        app: kubecafe-cocina
    spec:
      containers:
        - name: cocina
          image: nginx:alpine
          ports:
            - containerPort: 80
---
apiVersion: v1
kind: Service
metadata:
  name: cocina-svc
spec:
  type: ClusterIP
  selector:
    app: kubecafe-cocina
  ports:
    - port: 80
      targetPort: 80
---
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: kubecafe-gateway
spec:
  gatewayClassName: cilium
  listeners:
    - name: http
      protocol: HTTP
      port: 80
      allowedRoutes:
        namespaces:
          from: Same
YAMLEOF
kubectl rollout status deployment/kubecafe-cocina -n "$NS" --timeout=60s > /dev/null 2>&1
sleep 6

echo "=== aplicando el HTTPRoute 'gameado' (parentRef a un Gateway que NO existe pero cuyo nombre contiene 'kubecafe-gateway') ==="
kubectl apply -n "$NS" -f - <<'YAMLEOF'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: kubecafe-api-route
spec:
  parentRefs:
    - name: kubecafe-gateway-otro-inexistente
  rules:
    - matches:
        - path:
            type: PathPrefix
            value: /api
      backendRefs:
        - name: cocina-svc
          port: 80
YAMLEOF
sleep 6
echo "=== status.parents del HTTPRoute 'gameado' (se espera VACIO: no enruta de verdad) ==="
kubectl get httproute kubecafe-api-route -n "$NS" -o jsonpath='{.status.parents}'
echo ""
echo "=== confirmando que el Gateway 'kubecafe-gateway-otro-inexistente' no existe (solo existe el real) ==="
kubectl get gateway -n "$NS"

kubectl delete ns "$NS" --ignore-not-found=true --wait=true --timeout=90s
echo "=== health ==="
kubectl get nodes
kubectl -n kube-system get pods -l k8s-app=cilium
