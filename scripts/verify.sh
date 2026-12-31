#!/usr/bin/env bash
# TaleemPlus DevOps verification script
cd "$(dirname "$0")/.." || exit 1
fail=0
check() {
  if eval "$2" >/dev/null 2>&1; then echo "[PASS] $1"; else echo "[FAIL] $1"; fail=1; fi
}

echo "== Files =="
for f in taleemplus_backend/Dockerfile ml_service/Dockerfile Dockerfile.web \
         docker-compose.yml k8s/app.yml jmeter/test.jmx .github/workflows/devops.yml; do
  check "$f" "test -f $f"
done

echo "== Git =="
git fetch -q origin
check "All changes committed" '[ -z "$(git status --porcelain)" ]'
check "Local and GitHub match" '[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ]'

echo "== Docker =="
pkill -f "kubectl port-forward"
docker compose --env-file .env.docker up -d
sleep 20
docker compose --env-file .env.docker ps
check "Backend and database" 'docker compose --env-file .env.docker ps --status running --services | grep -qx backend && curl -s http://localhost:5000/health | grep -q "\"connected\""'
check "Web page" 'curl -sf http://localhost:8080'
docker compose --env-file .env.docker stop

echo "== Kubernetes =="
minikube start
sleep 90
for d in db backend ml web; do
  check "Deployment $d" "kubectl wait --for=condition=Ready pod -l app=$d --timeout=180s"
done
check "Kubernetes backend and database" "kubectl exec deployment/backend -c backend -- node -e \"fetch('http://localhost:5000/health').then(r=>r.json()).then(j=>process.exit(j.database==='connected'?0:1))\""
kubectl get pods,svc,hpa

echo
if [ "$fail" = 0 ]; then echo "ALL CHECKS PASSED"; else echo "SOME CHECKS FAILED"; fi
exit $fail
