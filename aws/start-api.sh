#!/usr/bin/env bash
# Started by inventory-app.service on the AWS server. Fetches the database password from
# Parameter Store, using the server's IAM role, and starts the app with it.
# The password is never written to a file: it lives only in this process's memory.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="/snap/bin:$PATH"            # the AWS CLI is a snap; systemd's PATH leaves /snap/bin out

password=$(aws ssm get-parameter --region ap-southeast-2 --name /inventory-app/db-password \
  --with-decryption --query Parameter.Value --output text)
export DATABASE_URL="host=localhost dbname=inventory user=inventory password=$password"

# exec: uvicorn takes over this process, so systemd watches and restarts uvicorn itself.
exec .venv/bin/uvicorn main:app --host 0.0.0.0 --port 80
