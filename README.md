# Supermarket Inventory

A web app for tracking supermarket stock: a React page, a FastAPI backend and a PostgreSQL database.

_Last updated: 2026-12-18_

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

### Database
- **PostgreSQL**: stores the items
- **schema.sql**: creates the `items` table; safe to run again to add new columns to an existing database
- **seed.sql**: fills it with 100 real products and their barcodes (deletes existing items first)
- **SQLFluff** (`.sqlfluff`): checks the SQL files

### API endpoints
| Endpoint | Does |
|---|---|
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
- **Docker**: packages the app and database into one image (`Dockerfile`, `start.sh`, `.dockerignore`)
- **Docker Hub**: hosts the image, `pbcyraacs/inventory-app`
- **install.sh**: one-step setup on Ubuntu
- **ShellCheck**: checks the shell scripts (`install.sh`, `start.sh`)
- **.env** / **.env.example**: database login, kept out of Git
- **systemd** (`systemd/*.service`): starts the API and page when an Ubuntu terminal opens; this laptop only, not in the Docker image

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

Start automatically when an Ubuntu terminal opens (this laptop only):

```bash
mkdir -p ~/.config/systemd/user cp systemd/*.service ~/.config/systemd/user/              # first time, or after changing themcp systemd/*.service ~/.config/systemd/user/              # first time, or after changing them cp systemd/*.service ~/.config/systemd/user/  # first time, or after changing them
systemctl --user daemon-reload                            # make systemd read the files again
systemctl --user enable --now inventory-api inventory-web # start now and on every login

systemctl --user status inventory-api                     # is it running?
systemctl --user restart inventory-web                    # restart it
journalctl --user -u inventory-api -f                     # watch its logs
systemctl --user disable --now inventory-api inventory-web  # stop, and stop starting by itself
```

Docker:

```bash
docker build -t pbcyraacs/inventory-app . && docker push pbcyraacs/inventory-app
docker run -d --name inventory --restart unless-stopped -p 127.0.0.1:8000:8000 -v inventory-data:/var/lib/postgresql/data pbcyraacs/inventory-app
```

Update Docker on another computer:

```bash
docker pull pbcyraacs/inventory-app
docker rm -f inventory
docker volume rm inventory-data     # only if starting fresh: deletes the items stored there
docker run -d --name inventory --restart unless-stopped -p 127.0.0.1:8000:8000 -v inventory-data:/var/lib/postgresql/data pbcyraacs/inventory-app
```

An existing `inventory-data` volume keeps its old items and table. The sample data and table changes only apply to a new, empty volume.
