#!/usr/bin/env bash
# Runs inside the Docker container: starts Postgres, waits for it, then starts the API.

docker-entrypoint.sh postgres -c listen_addresses=localhost &
db=$!
api=

# On "docker stop": stop the API first, then let Postgres save and shut down cleanly.
stop() {
  trap '' TERM INT
  [ -n "$api" ] && kill -TERM "$api" 2>/dev/null && wait "$api"
  kill -INT "$db" 2>/dev/null && wait "$db"
  exit "${1:-0}"
}
trap stop TERM INT

until pg_isready -q -h localhost -U inventory -d inventory; do
  kill -0 "$db" 2>/dev/null || { echo "Postgres did not start"; exit 1; }
  sleep 0.5
done

.venv/bin/uvicorn main:app --host 0.0.0.0 --port 8000 &
api=$!
echo "Ready. Open http://localhost:PORT, where PORT is the first port number in your docker run -p option."

wait -n                # if either one stops by itself, stop the other too
stop 1
