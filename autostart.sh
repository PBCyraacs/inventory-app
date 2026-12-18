#!/usr/bin/env bash
# Make sure the inventory website container is running (http://localhost:8000).
# Safe to run any number of times: it only acts when something is missing.
set -euo pipefail

NAME=inventory
IMAGE=pbcyraacs/inventory-app
LOG="$HOME/.inventory-autostart.log"

log() { echo "$(date '+%F %T') $*" >> "$LOG"; }

# 1. Wait up to 30 seconds for Docker (it may still be starting right after WSL boots)
for _ in $(seq 30); do
  docker info >/dev/null 2>&1 && break
  sleep 1
done
if ! docker info >/dev/null 2>&1; then
  log "Docker is not running, gave up"
  exit 1
fi

# 2. Already running: nothing to do
if [ "$(docker inspect -f '{{.State.Running}}' "$NAME" 2>/dev/null)" = "true" ]; then
  exit 0
fi

# 3. Exists but stopped: start it. Missing: create it.
if docker inspect "$NAME" >/dev/null 2>&1; then
  docker start "$NAME" >/dev/null
  log "started $NAME"
else
  docker run -d --name "$NAME" --restart unless-stopped -p 127.0.0.1:8000:8000 \
    -v inventory-data:/var/lib/postgresql/data "$IMAGE" >/dev/null
  log "created $NAME from $IMAGE"
fi
