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
- **boto3**: the AWS SDK for Python; forces a CloudWatch alarm into ALARM for the test-alert buttons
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
| `POST /alerts/{cpu, memory, disk, status}` | Send a test alarm email (one a minute) |

### Outside APIs (free, no key)
- **Open Food Facts**: product name and category from a barcode
- **Open-Meteo**: weather forecast
- **Google's India holidays calendar** (iCal file): upcoming holidays
- **goqr.me**: QR code images
- **TheMealDB**: a dish's ingredients (called by the Lambda function below)

### Frontend
- **React**: the page, in components under `frontend/src/`
- **JSX**: React's HTML-like syntax
- **Vite**: development server and build tool, with a proxy to the API
- **Node.js** and **npm**: run Vite and install the packages
- **oxlint**: checks the JavaScript code
- **CSS** (`index.css`): light, dark and phone layouts
- **Browser `<dialog>`**: pop-ups for the forms, labels, delete question and test alerts
- **Test alerts** (`AlertTest.jsx`): a button per CloudWatch alarm that sends its real email
- **api.js**: where the API is (`VITE_API_URL`); empty for the server and the laptop, the API Gateway address for the Amplify copy
- **Dish ingredients** (`Recipe.jsx`): type a dish in the search box, such as chocolate cake, to list its ingredients and which products are in stock
- **Barcode scanner**: works as a keyboard, typing the number and pressing Enter

### Packaging and setup
- **Docker**: packages the app and database into one image (`Dockerfile`, `start.sh`, `.dockerignore`)
- **Docker Hub**: hosts the image, `pbcyraacs/inventory-app` (private: `docker login` first)
- **install.sh**: one-step setup on Ubuntu
- **ShellCheck**: checks the shell scripts (`install.sh`, `start.sh`, `autostart.sh`, `aws/ec2-user-data.sh`)
- **.env** / **.env.example**: database login, kept out of Git
- **systemd** (`systemd/*.service`, `autostart.sh`): starts one copy of the API and page when the first Ubuntu terminal opens, and stops them about 10 seconds after the last one closes; this laptop only, not in the Docker image

### AWS (no Docker)
This `nondocker-aws` branch runs the app on EC2 the same way as on the laptop, with no Docker. `main` is the laptop version. The old Docker Compose and ECR version for EC2 is saved as the Git tag `docker-aws-old`.
In the commands below, replace `YOUR_IP` with your laptop's public IP. `aws-resources.local.md` has the real values.
- **AWS CLI** (`aws login`): signs in to AWS and runs the AWS commands
- **AWS Budgets** (`inventory-app-monthly`): emails an alert if usage passes $1 a month
- **EC2** (`inventory-app-nondocker`, t3.micro, Ubuntu 24.04, Sydney): one server with Postgres, Python and Node installed directly, the app on port 80
- **EC2 user data** (`aws/ec2-user-data.sh`): first-boot script that adds 1 GB swap, clones this branch, runs `install.sh`, builds the page, sets the database password from Secrets Manager, installs the service and sets up the idle auto-stop
- **systemd system service** (`aws/inventory-app.service`): starts the app at boot after Postgres, restarts it if it crashes, and lets it use port 80 without root
- **aws/start-api.sh**: run by the service; fetches the database password and starts uvicorn with it
- **AWS Secrets Manager** (`inventory-app/db-password`, encrypted with the `aws/secretsmanager` key): the database password, kept out of every file
- **IAM role** (`inventory-app-nondocker-ec2`, attached to the server): lets the server read that one secret (`read-db-secret`), plus the monitoring permissions below
- **AWS CLI on the server** (snap `aws-cli`): used by `start-api.sh` to read the secret

### Monitoring
- **rsyslog** (`aws/rsyslog-inventory-app.conf`): copies the app's log lines to `/var/log/inventory-app.log` on the server
- **logrotate** (`aws/logrotate-inventory-app`): starts that file afresh each week, keeps 4
- **CloudWatch agent** (`aws/cloudwatch-agent.json`, service `amazon-cloudwatch-agent`): sends that file to CloudWatch Logs, and memory and disk use to CloudWatch every minute
- **CloudWatch Logs** (log group `/inventory-app/app`, kept 7 days): the app's logs, readable without logging in to the server
- **CloudWatch metrics**: `CPUUtilization` and `StatusCheckFailed` (sent by EC2), `mem_used_percent` and `disk_used_percent` (sent by the agent, namespace `CWAgent`)
- **CloudWatch alarms**: `inventory-app-cpu-high` (over 80% for 10 min), `inventory-app-memory-high` (over 90% for 10 min), `inventory-app-disk-high` (over 80% full), `inventory-app-status-check-failed` (AWS health check failing for 2 min); no data, such as after an idle stop, counts as OK
- **SNS topic** (`inventory-app-alerts`): emails the alarms, and when they are back to OK
- **EventBridge rule** (`inventory-app-power`): when the server reaches running or stopped, emails a one-line message through the SNS topic and saves the event to CloudWatch Logs
- **CloudWatch Logs** (log group `/aws/events/inventory-app-power`, kept 90 days): the history of every start and stop
- The server's IAM role also has `cloudwatch-agent`: write to that log group, and send metrics to `CWAgent` only; and `test-alarms`: `SetAlarmState` on the four alarms only
- **Idle auto-stop** (systemd timer `idle-stop` on the server): stops the server when the app has had no `/items` requests for 30 minutes
- **Security group** (`inventory-app-web`): HTTP only from the VPC link below, SSH only from one IP address
- **Public IP** (automatic, new on every start): for SSH and the server's own downloads; the app is not reachable on it
- **CloudFront** (distribution `E1MRI7NYAEAQ4R`): the app's main address, https://d3j4wkn14b38yy.cloudfront.net; caches the page's `/assets/*` files, passes everything else to API Gateway uncached, sends HTTP to HTTPS and adds security headers
- **API Gateway HTTP API** (`inventory-app-nondocker`): HTTPS address https://u3hx3p2n05.execute-api.ap-southeast-2.amazonaws.com with AWS's certificate, passing every request on to the server over HTTP inside AWS's private network; limited to 20 requests a second
- **API Gateway VPC link** (`inventory-app-nondocker`, security group `inventory-app-nondocker-vpclink`): API Gateway's way into the private network to reach the server
- **Cloud Map** (namespace `inventory-app`, service `nondocker-app`): tells the VPC link the server's private address, `172.31.37.199:80`
- **AWS Lambda** (`inventory-app-recipe`, Python 3.13, `lambda/recipe.py`): looks up a dish's ingredients; called straight from the page
- **Lambda function URL** (public, CORS allows only the app's addresses): https://gmxtzctaesiheszoryd2jblzk40xhdxz.lambda-url.ap-southeast-2.on.aws/?dish=chocolate%20cake
- **IAM role** (`inventory-app-recipe-lambda`): lets the function write its own logs (log group `/aws/lambda/inventory-app-recipe`, kept 7 days) and nothing else
- **AWS Amplify Gen 3** (app `inventory-app`, `frontend/amplify.jsonc`): hosts a second copy of the page at https://preview-g5xf--inventory-app-pm73kd.amplify.app, built with `VITE_API_URL` and uploaded prebuilt; it calls the API Gateway address
- **CORS**: API Gateway (and FastAPI's `CORSMiddleware`, for the browser's preflight check) allow the Amplify address; the Lambda function URL allows the app's addresses
- **DynamoDB table** (`inventory-app-recipes`, key `dish`, on-demand): made for saving recipe lookups; not used by the code yet (holds one test item)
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

Docker:

```bash
docker build -t pbcyraacs/inventory-app . && docker push pbcyraacs/inventory-app
docker run -d --name inventory --restart unless-stopped -p 127.0.0.1:8000:8000 -v inventory-data:/var/lib/postgresql/data pbcyraacs/inventory-app
```

Update Docker on another computer:

```bash
docker login                        # the image is private
docker pull pbcyraacs/inventory-app
docker rm -f inventory
docker volume rm inventory-data     # only if starting fresh: deletes the items stored there
docker run -d --name inventory --restart unless-stopped -p 127.0.0.1:8000:8000 -v inventory-data:/var/lib/postgresql/data pbcyraacs/inventory-app
```

An existing `inventory-data` volume keeps its old items and table. The sample data and table changes only apply to a new, empty volume.

EC2 server without Docker (app on https://d3j4wkn14b38yy.cloudfront.net, or directly on https://u3hx3p2n05.execute-api.ap-southeast-2.amazonaws.com):

```bash
aws login --remote --region ap-southeast-2                         # sign in again when the 12-hour login runs out
aws ec2 start-instances --region ap-southeast-2 --instance-ids i-0cee759a8f1619312   # start it after an idle stop
aws ec2 stop-instances --region ap-southeast-2 --instance-ids i-0cee759a8f1619312    # stop it now; the data stays
SERVER_IP=$(aws ec2 describe-instances --region ap-southeast-2 --instance-ids i-0cee759a8f1619312 --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)   # its public IP changes on every start
ssh -i ~/.ssh/inventory-app.pem ubuntu@"$SERVER_IP"                # log in (only from the IP in the security group)

# on the server:
systemctl status inventory-app                    # is it running?
journalctl -u inventory-app -f                    # watch its logs
sudo systemctl restart inventory-app              # restart it
sudo systemctl daemon-reload                      # after changing a .service file in /etc/systemd/system/
journalctl -t idle-stop                           # when the idle auto-stop stopped the server
sudo tail -f /var/log/cloud-init-output.log       # the first-boot setup's output

# update to the newest code on GitHub (install.sh is not run again: it expects the old default password):
cd ~/inventory-app && git pull && .venv/bin/pip install -r requirements.txt && (cd frontend && npm ci && npm run build) && sudo systemctl restart inventory-app

# open the database (the password comes from Secrets Manager):
PGPASSWORD=$(aws secretsmanager get-secret-value --region ap-southeast-2 --secret-id inventory-app/db-password --query SecretString --output text) psql -h localhost -U inventory -d inventory
```

The database password in Secrets Manager (from the laptop):

```bash
aws secretsmanager describe-secret --region ap-southeast-2 --secret-id inventory-app/db-password   # details, not the value
aws secretsmanager get-secret-value --region ap-southeast-2 --secret-id inventory-app/db-password --query SecretString --output text   # show it
```

CloudWatch (from the laptop):

```bash
aws logs tail /inventory-app/app --region ap-southeast-2 --follow                     # watch the app's logs live
aws logs tail /inventory-app/app --region ap-southeast-2 --since 1h --filter-pattern '" 500 "'   # errors in the last hour
aws cloudwatch describe-alarms --region ap-southeast-2 --alarm-name-prefix inventory-app --query 'MetricAlarms[].[AlarmName,StateValue]' --output table
aws cloudwatch set-alarm-state --region ap-southeast-2 --alarm-name inventory-app-cpu-high --state-value ALARM --state-reason "testing the email"   # send a test alert
aws logs tail /aws/events/inventory-app-power --region ap-southeast-2 --since 30d --format short   # when the server started and stopped
```

On the server: `systemctl status amazon-cloudwatch-agent` (is it running?), `sudo tail -f /var/log/inventory-app.log` (what it sends).

CloudFront (from the laptop):

```bash
curl -sI https://d3j4wkn14b38yy.cloudfront.net/ | grep -i x-cache     # did CloudFront answer from its cache (Hit) or ask the server (Miss)?
aws cloudfront get-distribution --id E1MRI7NYAEAQ4R --query 'Distribution.[Status,DomainName]' --output text
aws cloudfront create-invalidation --distribution-id E1MRI7NYAEAQ4R --paths '/*'   # empty the cache (rarely needed: asset names change with each build)
```

Publish the page to Amplify (from `frontend/`):

```bash
VITE_API_URL=https://u3hx3p2n05.execute-api.ap-southeast-2.amazonaws.com npx vite build --outDir dist-amplify --emptyOutDir
aws amplifygen3 deploy --prebuilt dist-amplify --region ap-southeast-2     # to the preview environment
```

Update the SSH rule when your laptop's IP changes:

```bash
aws ec2 revoke-security-group-ingress --region ap-southeast-2 --group-id sg-003a6b9a32325b370 --protocol tcp --port 22 --cidr OLD_IP/32
aws ec2 authorize-security-group-ingress --region ap-southeast-2 --group-id sg-003a6b9a32325b370 --protocol tcp --port 22 --cidr "$(curl -s https://checkip.amazonaws.com)/32"
```
