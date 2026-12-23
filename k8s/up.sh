#!/usr/bin/env bash
# Creates the practice cluster and puts the app on it: http://localhost:8081
# Remove it all again with:  kind delete cluster --name inventory   (the backups stay)
set -euo pipefail
cd "$(dirname "$0")/.."

backups=$HOME/inventory-app-backups/kubernetes
mkdir -p "$backups"
if ! grep -qx inventory <<< "$(kind get clusters 2>/dev/null)"; then
  sed "s|BACKUP_DIR|$backups|" k8s/cluster.yaml | kind create cluster --config - --wait 120s
fi
k8s/deploy.sh
