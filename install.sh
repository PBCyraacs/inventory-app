#!/usr/bin/env bash
# Installs everything this app needs on Ubuntu, and sets up the database.
# Run it with:  ./install.sh
# Safe to run again: it skips what is already there and never resets your items.

set -euo pipefail              # stop at the first error
cd "$(dirname "$0")"           # work from the project folder, wherever it is run from

NODE_VERSION="v26.15.0"        # Vite needs 20.19+ or 22.12+; Ubuntu's own package is only 18

echo "==> 1/5 System packages (asks for your Linux password)"
sudo apt-get update
sudo apt-get install -y postgresql python3-venv curl xz-utils libatomic1   # Node.js needs libatomic1

echo "==> 2/5 Node.js"
node_is_new_enough() {
  command -v node >/dev/null && command -v npm >/dev/null &&
    node -e 'const [a, b] = process.versions.node.split(".").map(Number);
             process.exit((a === 20 && b >= 19) || (a === 22 && b >= 12) || a > 22 ? 0 : 1)'
}
if node_is_new_enough; then
  echo "Already installed: $(node --version)"
else
  case "$(uname -m)" in
    x86_64)  arch=x64 ;;
    aarch64) arch=arm64 ;;
    *) echo "No Node.js download for $(uname -m)"; exit 1 ;;
  esac
  file="node-$NODE_VERSION-linux-$arch.tar.xz"
  tmp="$(mktemp -d)"
  curl -fsSL -o "$tmp/$file" "https://nodejs.org/dist/$NODE_VERSION/$file"
  curl -fsSL -o "$tmp/SHASUMS256.txt" "https://nodejs.org/dist/$NODE_VERSION/SHASUMS256.txt"
  (cd "$tmp" && grep " $file\$" SHASUMS256.txt | sha256sum -c -)    # check the download is intact

  # Goes in your home folder, so no sudo is needed.
  mkdir -p "$HOME/.local/node-$NODE_VERSION" "$HOME/.local/bin"
  tar -xJf "$tmp/$file" -C "$HOME/.local/node-$NODE_VERSION" --strip-components=1
  for tool in node npm npx; do
    ln -sf "$HOME/.local/node-$NODE_VERSION/bin/$tool" "$HOME/.local/bin/$tool"
  done
  rm -r "$tmp"
  export PATH="$HOME/.local/bin:$PATH"
  echo "Installed: $(node --version)"
fi

echo "==> 3/5 Python packages"
python3 -m venv .venv
.venv/bin/pip install -r requirements-dev.txt   # the app packages, plus the Ruff, ShellCheck and SQLFluff linters

echo "==> 4/5 Frontend packages"
(cd frontend && npm ci)

echo "==> 5/5 Database"
[ -f .env ] || cp .env.example .env      # where main.py finds the database password
sudo service postgresql start
as_postgres() { (cd / && sudo -u postgres psql -tAc "$1"); }
if [ -z "$(as_postgres "SELECT 1 FROM pg_roles WHERE rolname = 'inventory'")" ]; then
  as_postgres "CREATE USER inventory WITH PASSWORD 'inventory'"
fi
if [ -z "$(as_postgres "SELECT 1 FROM pg_database WHERE datname = 'inventory'")" ]; then
  as_postgres "CREATE DATABASE inventory OWNER inventory"
fi

export PGPASSWORD=inventory
db() { psql -h localhost -U inventory -d inventory -v ON_ERROR_STOP=1 "$@"; }
db -f schema.sql
if [ "$(db -tAc "SELECT count(*) FROM items")" = 0 ]; then
  db -f seed.sql               # only when the table is empty, because seed.sql deletes every item
fi

echo
echo "All done. Start the app with the commands under 'Every time' in README.md."
echo "If 'node' is not found, open a new terminal first."
