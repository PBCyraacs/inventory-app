#!/usr/bin/env bash
# Runs the checks inside Docker. Jenkins runs this same script.
#   tests/run.sh            everything
#   tests/run.sh lint       code style only
#   tests/run.sh rules      checkpoint 1 (no database)
#   tests/run.sh database   checkpoint 2 (starts a temporary Postgres, then deletes it)
#   tests/run.sh practice   checkpoint 3 (BREAK_ME=true tests/run.sh practice makes it fail)
set -euo pipefail
cd "$(dirname "$0")/.."
what=${1:-all}

docker build -q -f tests/Dockerfile -t inventory-tests . >/dev/null

lint() {
  docker run --rm inventory-tests sh -c \
    'ruff check . && shellcheck *.sh tests/*.sh k8s/*.sh jenkins/*.sh && sqlfluff lint'
}

rules() { docker run --rm inventory-tests pytest -v --disable-warnings tests/test_checkpoint1_rules.py; }

database() {
  # $$ is this script's process number: it keeps two runs at the same time apart.
  local name=inventory-tests-$$
  docker network create "$name" >/dev/null
  # shellcheck disable=SC2064
  trap "docker rm -f $name >/dev/null 2>&1; docker network rm $name >/dev/null" EXIT
  docker run -d --name "$name" --network "$name" --tmpfs /var/lib/postgresql/data \
    -e POSTGRES_PASSWORD=test postgres:16 >/dev/null
  for _ in $(seq 30); do
    docker exec "$name" pg_isready -q -h 127.0.0.1 -U postgres && break
    sleep 1
  done
  docker run --rm --network "$name" -e TEST_DATABASE_URL="host=$name user=postgres password=test" \
    inventory-tests pytest -v --disable-warnings tests/test_checkpoint2_database.py
}

practice() { docker run --rm -e BREAK_ME="${BREAK_ME:-false}" inventory-tests pytest -v --disable-warnings tests/test_checkpoint3_practice.py; }

case $what in
  all) lint; rules; practice; database ;;
  lint | rules | database | practice) "$what" ;;
  *) echo "Unknown check: $what (use lint, rules, database, practice or nothing)"; exit 2 ;;
esac
