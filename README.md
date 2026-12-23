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
- **Docker Hub**: hosted the image, `pbcyraacs/inventory-app`, before ECR; no longer updated
- **install.sh**: one-step setup on Ubuntu
- **ShellCheck**: checks the shell scripts (`install.sh`, `autostart.sh`, `aws/ec2-user-data.sh`)
- **.env** / **.env.example**: database logins (`DATABASE_URL` for this laptop, `POSTGRES_*` for the Compose database) and `APP_IMAGE` (the ECR address), kept out of Git
- **systemd** (`systemd/*.service`, `autostart.sh`): starts one copy of the API and page when the first Ubuntu terminal opens, and stops them about 10 seconds after the last one closes; this laptop only, not in the Docker image

### AWS
Not in use since 2026-12-23: this branch now runs on the laptop only. `aws/deploy.sh` and the ECR steps are from before the `web` (Nginx) container and do not include it.

This `docker` branch ran the app on EC2 with Docker Compose and ECR. The `nondocker-aws` branch runs it on EC2 without Docker, with systemd service files; `main` is the laptop version.
In the commands below, replace `ACCOUNT_ID` with your AWS account number (`aws sts get-caller-identity`) and `YOUR_IP` with your laptop's public IP. `aws-resources.local.md` (not in Git) has the real values.

- **AWS CLI** (`aws login`): signs in to AWS and runs the AWS commands
- **AWS Budgets** (`inventory-app-monthly`): emails an alert if usage passes $1 a month
- **EC2** (`inventory-app`, t3.micro, Ubuntu 24.04, Sydney): one server that runs the Compose setup, with the app on port 80; deleted when not needed and rebuilt with `aws/deploy.sh`
- **aws/deploy.sh**: builds the server from nothing in about 2 minutes (server, Elastic IP, first-boot setup, app from ECR, random database password), optionally loading items from a `pg_dump` file
- **aws/teardown.sh**: deletes the server, its disk and its Elastic IP; keeps the ECR repository, IAM role, security group and key pair
- **EC2 user data** (`aws/ec2-user-data.sh`): first-boot script that installs Docker, Compose and the ECR login helper, adds 1 GB swap, and sets up the idle auto-stop
- **Idle auto-stop** (systemd timer `idle-stop` on the server): stops the server when the app has had no `/items` requests for 30 minutes
- **Security group** (`inventory-app-web`): the server's firewall: HTTP from anywhere, SSH only from one IP address
- **Elastic IP** (`inventory-app-ip`): the server's fixed public address; a new one each time `deploy.sh` runs
- **ECR** (`inventory-app` repository): private store for the app image, scans it for known security holes on each push, keeps the 5 newest; `docker-compose.yml` pulls the app image from here
- **IAM role** (`inventory-app-ec2`, attached to the server as an instance profile): lets the server pull from the `inventory-app` ECR repository and nothing else
- **amazon-ecr-credential-helper** (on the server): logs Docker in to ECR with the IAM role, so no password is stored
- **Key pair** (`inventory-app`): SSH login; the private key is `~/.ssh/inventory-app.pem`, outside the project
- **aws-resources.md**: the list of everything created in AWS, tagged `Project=inventory-app`, and how to delete each one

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
.venv/bin/shellcheck *.sh aws/*.sh       # check the shell scripts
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

Docker (first time: `sudo apt-get install -y docker-compose-v2`, and add the `POSTGRES_*` lines from `.env.example` to `.env`):

```bash
docker compose up -d --build        # build the images and start the three containers: http://localhost:8080
docker compose ps                   # are they running and healthy?
docker compose logs -f app          # watch the API's logs (or: web, db)
docker compose down                 # stop and remove the containers; the items stay in the volume
docker compose down -v              # also delete the volume: the next start makes a fresh database from schema.sql and seed.sql
docker compose exec db psql -U inventory -d inventory     # open the database
curl localhost:8080/health          # can the API reach the database?
```

AWS:

```bash
aws login --remote --region ap-southeast-2     # sign in again when the 12-hour login runs out
aws sts get-caller-identity                    # which account and role am I using?
aws budgets describe-budgets --region us-east-1 --account-id ACCOUNT_ID   # see the budget
aws freetier get-account-plan-state --region us-east-1                      # credits left
```

Push the app image to ECR (the login lasts 12 hours):

```bash
ECR=ACCOUNT_ID.dkr.ecr.ap-southeast-2.amazonaws.com
aws ecr get-login-password --region ap-southeast-2 | docker login --username AWS --password-stdin $ECR
docker build --pull --provenance=false -t $ECR/inventory-app:latest -t $ECR/inventory-app:"$(git rev-parse --short HEAD)" .
docker push $ECR/inventory-app:latest && docker push $ECR/inventory-app:"$(git rev-parse --short HEAD)"
aws ecr describe-images --region ap-southeast-2 --repository-name inventory-app              # list the images
aws ecr describe-image-scan-findings --region ap-southeast-2 --repository-name inventory-app --image-id imageTag=latest   # security scan
```

EC2 server (deleted for now; `deploy.sh` prints the new address and instance ID):

```bash
./aws/deploy.sh                                                 # build it, with the 100 sample items
./aws/deploy.sh ~/inventory-app-backups/docker-server-2026-12-21.sql   # or with the saved items
./aws/teardown.sh                                               # delete it again (save the items first: see the script)

aws ec2 start-instances --region ap-southeast-2 --instance-ids INSTANCE_ID   # start it after an idle stop (about 1 minute)
aws ec2 stop-instances --region ap-southeast-2 --instance-ids INSTANCE_ID    # stop it now; the data stays
ssh -i ~/.ssh/inventory-app.pem ubuntu@IP                       # log in (only from the IP in the security group)

# on the server, in ~/inventory-app:
docker compose ps                                               # are they running?
docker compose logs -f app                                      # watch the API's logs
docker compose pull && docker compose up -d --no-build          # update to the newest image in ECR
journalctl -t idle-stop                                         # when the idle auto-stop stopped the server
```

Update the server's address in the SSH rule when your laptop's IP changes:

```bash
aws ec2 revoke-security-group-ingress --group-id sg-003a6b9a32325b370 --protocol tcp --port 22 --cidr OLD_IP/32
aws ec2 authorize-security-group-ingress --group-id sg-003a6b9a32325b370 --protocol tcp --port 22 --cidr "$(curl -s https://checkip.amazonaws.com)/32"
```

Run on another computer: copy the project folder, copy `.env.example` to `.env` and set `POSTGRES_PASSWORD`, then run `docker compose up -d --build`.

The `db-data` volume keeps its items and table. `schema.sql` and `seed.sql` only run on a new, empty volume.
