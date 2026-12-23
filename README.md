# Supermarket Inventory

A web app for tracking supermarket stock: a React page, a FastAPI backend and a PostgreSQL database.

_Last updated: 2026-12-23_

## Technical components

### Backend
- **Python**: the backend language
- **FastAPI**: the API framework (`main.py`), with input checks and the `/docs` page
- **Pydantic**: the rules for incoming item data (`ItemIn`)
- **Uvicorn**: the web server that runs FastAPI
- **psycopg**: connects Python to PostgreSQL, using plain SQL
- **python-dotenv**: reads the database login from `.env`
- **httpx**: sends requests to the outside APIs (`outside.py`)
- **venv** (`.venv`) and **requirements.txt**: the project's own Python packages, with fixed versions
- **requirements-dev.txt**: the packages above, plus the tools used only while developing
- **Ruff**: checks the Python code
- **pytest** (`tests/`): three checkpoints: input rules, the API with a temporary database, and a practice test to break on purpose; `tests/run.sh` runs them in Docker

### Database
- **PostgreSQL**: stores the items
- **schema.sql**: creates the `items` table; safe to run again to add new columns to an existing database
- **seed.sql**: fills it with 100 real products and their barcodes (deletes existing items first)
- **SQLFluff** (`.sqlfluff`): checks the SQL files

### API endpoints
| Endpoint | Does |
|---|---|
| `GET /health` | Is the API up, and can it reach the database? (200 or 503) |
| `GET /items` | List all items |
| `GET /items?barcode=…` | Find an item by its barcode |
| `GET /items/{id}` | Get one item |
| `POST /items` | Add an item |
| `PUT /items/{id}` | Update an item |
| `DELETE /items/{id}` | Delete an item |
| `GET /barcode/{code}` | Look up a product on Open Food Facts |
| `GET /weather` | Weather for the next 3 days |
| `GET /holidays` | The next 2 holidays |
| `GET /items/{id}/label` | QR code shelf label |

### Outside APIs (free, no key)
- **Open Food Facts**: product name and category from a barcode
- **Open-Meteo**: weather forecast
- **Google's India holidays calendar** (iCal file): upcoming holidays
- **goqr.me**: QR code images

### Frontend
- **React**: the page, in components under `frontend/src/`
- **JSX**: React's HTML-like syntax
- **Vite**: development server and build tool, with a proxy to the API
- **Node.js** and **npm**: run Vite and install the packages
- **oxlint**: checks the JavaScript code
- **CSS** (`index.css`): light, dark and phone layouts
- **Browser `<dialog>`**: pop-ups for the forms, labels and delete question
- **Barcode scanner**: works as a keyboard, typing the number and pressing Enter

### Packaging and setup
- **Docker**: builds two images from one `Dockerfile` (with `.dockerignore`): `web` (Nginx and the built page) and `app` (the API), with no database or passwords inside
- **Docker Compose** (`docker-compose.yml`): runs three containers, `web`, `app` and `db` (the official `postgres:16` image), with a `db-data` volume for the items; only `web` has an open port
- **Nginx** (`nginx/nginx.conf`): serves the built page and passes API requests to `app` (reverse proxy)
- **Healthchecks**: `db` (`pg_isready`), `app` (`/health`) and `web` (the page); with `depends_on`, the containers start in the order `db`, `app`, `web`
- **Docker Hub**: hosted the old all-in-one image, `pbcyraacs/inventory-app`; no longer updated
- **Kubernetes** (`k8s/`, set up by hand with `k8s/LEARN.md`): a second way to run the app, on a practice cluster on the laptop: `db` (StatefulSet), `app` (2 copies) and `web` (Deployments), each with a Service
- **kind** and **kubectl** (in `~/.local/bin`): create the cluster inside Docker, and control it
- **Nightly backup** (Kubernetes CronJob, `k8s/manifests/backup.yaml`): saves the cluster's items to `~/inventory-app-backups/kubernetes`, keeps 7
- **Jenkins** (`Jenkinsfile`, `jenkins/`, exercises in `jenkins/LEARN.md`): runs the checks on each new commit on `main`, then deploys it to the cluster; its settings are in `jenkins/jenkins.yaml` (Configuration as Code)
- **install.sh**: one-step setup on Ubuntu
- **ShellCheck**: checks the shell scripts (`install.sh`, `autostart.sh`, and those in `tests/` and `jenkins/`)
- **.env** / **.env.example**: database logins (`DATABASE_URL` for this laptop, `POSTGRES_*` for the Compose database); in Git, for laptop use only
- **systemd** (`systemd/*.service`, `autostart.sh`): starts one copy of the API and page when the first Ubuntu terminal opens, and stops them about 10 seconds after the last one closes; this laptop only, not in the Docker image

### Tools
- **Git** and **GitHub**: version control and code hosting
- **Ubuntu on WSL**: the development machine
- **Claude Code** (`CLAUDE.md`): the coding assistant's instructions for this project

## Running it

```bash
./install.sh                              # first time only

.venv/bin/uvicorn main:app --reload       # terminal 1: API on http://localhost:8000/docs
cd frontend && npm run dev                # terminal 2: page on http://localhost:5173

.venv/bin/ruff check .                   # check the Python code
cd frontend && npm run lint              # check the JavaScript code
.venv/bin/shellcheck *.sh                # check the shell scripts
.venv/bin/sqlfluff lint                  # check the SQL files

psql -h localhost -U inventory -d inventory -f schema.sql # add new columns, keeping the data
psql -h localhost -U inventory -d inventory -f seed.sql   # reset to sample data (password: inventory)
```

Start automatically when the first Ubuntu terminal opens, and stop after the last one closes (this laptop only):

```bash
./autostart.sh                                            # first time only
systemctl --user daemon-reload                            # after changing a .service file

systemctl --user status inventory-api                     # is it running?
systemctl --user restart inventory-web                    # restart it
journalctl --user -u inventory-api -f                     # watch its logs
systemctl --user disable --now inventory-api inventory-web  # stop, and stop starting by itself
```

Docker (first time: `sudo apt-get install -y docker-compose-v2`):

```bash
docker compose up -d --build        # build the images and start the three containers: http://localhost:8080
docker compose ps                   # are they running and healthy?
docker compose logs -f app          # watch the API's logs (or: web, db)
docker compose down                 # stop and remove the containers; the items stay in the volume
docker compose down -v              # also delete the volume: the next start makes a fresh database from schema.sql and seed.sql
docker compose exec db psql -U inventory -d inventory     # open the database
curl localhost:8080/health          # can the API reach the database?
```

Checks, Kubernetes and Jenkins:

```bash
tests/run.sh                        # all checks (or one: lint, rules, database, practice)

# Kubernetes: follow k8s/LEARN.md to put the app on a cluster by hand (http://localhost:8081)
kind create cluster --config k8s/cluster.yaml         # create the cluster
kubectl apply -f k8s/manifests/     # create or update everything in the files
kubectl get pods                    # what is running?
docker stop inventory-control-plane     # switch the cluster off (docker start: on again)
kind delete cluster --name inventory    # remove it and its database; the backups stay

jenkins/up.sh                       # start Jenkins: http://localhost:8090 (user admin, password in jenkins/.env)
docker compose -f jenkins/compose.yml stop    # switch it off
```

Run on another computer: clone the repo, then run `docker compose up -d --build`.

The `db-data` volume keeps its items and table. `schema.sql` and `seed.sql` only run on a new, empty volume.
