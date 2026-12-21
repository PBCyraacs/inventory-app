#!/usr/bin/env bash
# Runs once, as root, the first time the EC2 server starts ("user data").
# Sets the server up the same way as the laptop (install.sh), with no Docker,
# then runs the app as a systemd service and sets up the idle auto-stop.
# Needs, before launch: the /inventory-app/db-password parameter, and the
# inventory-app-nondocker-ec2 IAM role attached to the server (see aws-resources.md).
# Its output is in /var/log/cloud-init-output.log on the server.
set -euo pipefail

# 1. 1 GB of swap: spare memory on disk, as the t3.micro has only 1 GB (npm and Vite need more).
fallocate -l 1G /swapfile
chmod 600 /swapfile
mkswap /swapfile
swapon /swapfile
echo '/swapfile none swap sw 0 0' >> /etc/fstab

# 2. The code and everything it needs, exactly as on the laptop, then build the page once.
apt-get update
apt-get install -y git
snap install aws-cli --classic           # to read the password from Parameter Store
sudo -u ubuntu -H bash -c '
  set -euo pipefail
  git clone --branch nondocker-aws https://github.com/PBCyraacs/inventory-app.git ~/inventory-app
  cd ~/inventory-app
  ./install.sh
  cd frontend && PATH="$HOME/.local/bin:$PATH" npm run build
'

# 3. Swap install.sh's default database password for the one in Parameter Store, and take it out
#    of .env: start-api.sh gives the app the password when it starts.
password=$(/snap/bin/aws ssm get-parameter --region ap-southeast-2 --name /inventory-app/db-password \
  --with-decryption --query Parameter.Value --output text)
echo "ALTER USER inventory PASSWORD '$password';" | (cd / && sudo -u postgres psql -q)
unset password
sed -i '/^DATABASE_URL=/d' /home/ubuntu/inventory-app/.env

# 4. The app as a service: start it now and at every boot.
cp /home/ubuntu/inventory-app/aws/inventory-app.service /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now postgresql inventory-app

# 5. Idle auto-stop: every 5 minutes, check for app use in the last 30 minutes; if none, shut down.
#    On EC2, shutting down from inside "stops" the server: compute charges pause, the disk and data stay.
cat > /usr/local/bin/idle-stop <<'SCRIPT'
#!/usr/bin/env bash
IDLE_MINUTES=30
uptime_s=$(cut -d. -f1 /proc/uptime)
[ "$uptime_s" -lt $((IDLE_MINUTES * 60)) ] && exit 0      # just started: give it time
who | grep -q . && exit 0                                 # someone is logged in over SSH
# The page asks for /items each time it is opened or changed. Internet scanners that try
# random paths (/.env, /wp-login.php) do not count, so they cannot keep the server awake.
uses=$(journalctl -u inventory-app --since "-${IDLE_MINUTES}min" -o cat | grep -c '"[A-Z]* /items' || true)
if [ "$uses" -eq 0 ]; then
  logger -t idle-stop "no app use for ${IDLE_MINUTES} minutes: stopping the server"
  shutdown -h now
fi
SCRIPT
chmod +x /usr/local/bin/idle-stop

cat > /etc/systemd/system/idle-stop.service <<'UNIT'
[Unit]
Description=Stop this server if the app has not been used for 30 minutes

[Service]
Type=oneshot
ExecStart=/usr/local/bin/idle-stop
UNIT

cat > /etc/systemd/system/idle-stop.timer <<'UNIT'
[Unit]
Description=Run idle-stop every 5 minutes

[Timer]
OnBootSec=5min
OnUnitActiveSec=5min

[Install]
WantedBy=timers.target
UNIT

systemctl daemon-reload
systemctl enable --now idle-stop.timer
