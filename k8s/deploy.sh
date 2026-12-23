#!/usr/bin/env bash
# Builds the two images from the code as it is now, and updates the app on the cluster. Jenkins runs this too.
#   k8s/deploy.sh             version name = the time
#   k8s/deploy.sh my-version  or choose one
set -euo pipefail
cd "$(dirname "$0")/.."
tag=${1:-$(date +%Y%m%d-%H%M%S)}

# Always this cluster, even if kubectl is set to another one.
kube() { kubectl --context kind-inventory --namespace inventory "$@"; }
# Create something, or update it if it is already there.
apply_new() { kube create "$@" --dry-run=client -o yaml | kube apply -f -; }

echo "==> 1/4 Building version $tag"
docker build -q --provenance=false --target app -t "inventory-app:$tag" .
docker build -q --provenance=false --target web -t "inventory-web:$tag" .

echo "==> 2/4 Copying the images into the cluster"
kind load docker-image --name inventory "inventory-app:$tag" "inventory-web:$tag"
docker rmi "inventory-app:$tag" "inventory-web:$tag" >/dev/null      # the cluster has its own copy now

echo "==> 3/4 Settings and password"
apply_new namespace inventory
# The password is made once, at random, and lives only in the cluster.
kube get secret db-login >/dev/null 2>&1 ||
  kube create secret generic db-login --from-literal=password="$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')"
apply_new configmap db-first-start --from-file=1-schema.sql=schema.sql --from-file=2-seed.sql=seed.sql
# The same Nginx settings as Docker Compose, without the two parts that need Docker's own DNS server:
# a Service's address doesn't change, so Nginx doesn't have to keep looking it up.
apply_new configmap web-settings --from-literal=default.conf="$(sed -e '/^resolver /d' -e 's/ resolve;/;/' nginx/nginx.conf)"

echo "==> 4/4 Updating the app"
for file in k8s/manifests/*.yaml; do
  sed "s/IMAGE_TAG/$tag/" "$file" | kube apply -f -
done
kube rollout status statefulset/db --timeout=180s
kube rollout status deployment/app --timeout=180s
kube rollout status deployment/web --timeout=120s
echo "Version $tag is running: http://localhost:8081"
