#!/usr/bin/env bash
# Starts Jenkins: http://localhost:8090  (the cluster must exist first: k8s/up.sh)
# Stop it with:  docker compose -f jenkins/compose.yml stop
set -euo pipefail
cd "$(dirname "$0")"

docker network inspect kind >/dev/null 2>&1 || { echo "Run k8s/up.sh first: Jenkins deploys to that cluster."; exit 1; }
if [ ! -f .env ]; then
  umask 077                              # only you can read the file. It is not in Git.
  cat > .env <<ENV
JENKINS_ADMIN_PASSWORD=$(od -An -N12 -tx1 /dev/urandom | tr -d ' \n')
DOCKER_GID=$(stat -c %g /var/run/docker.sock)
ENV
fi
docker compose up -d --build
echo "Jenkins is starting: http://localhost:8090 (about a minute the first time)"
echo "Log in as admin. The password is in jenkins/.env"
