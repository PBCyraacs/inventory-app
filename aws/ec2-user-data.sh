#!/usr/bin/env bash
# Runs once, as root, the first time the EC2 server starts ("user data").
# Installs Docker and Compose, adds swap, and sets up the idle auto-stop.
# Its output is in /var/log/cloud-init-output.log on the server.
set -euo pipefail

# 1. Docker and Compose, from Ubuntu's own packages.
apt-get update
apt-get install -y docker.io docker-compose-v2 amazon-ecr-credential-helper
usermod -aG docker ubuntu                # lets the "ubuntu" user run docker without sudo
# Docker logs in to ECR by itself, with the server's IAM role: no password stored.
# Replace ACCOUNT_ID with your AWS account number before using this script.
mkdir -p /home/ubuntu/.docker
echo '{"credHelpers":{"ACCOUNT_ID.dkr.ecr.ap-southeast-2.amazonaws.com":"ecr-login"}}' > /home/ubuntu/.docker/config.json
chown -R ubuntu:ubuntu /home/ubuntu/.docker
mkdir -p /home/ubuntu/inventory-app
chown ubuntu:ubuntu /home/ubuntu/inventory-app

# 2. 1 GB of swap: spare memory on disk, as the t3.micro has only 1 GB.
fallocate -l 1G /swapfile
chmod 600 /swapfile
mkswap /swapfile
swapon /swapfile
echo '/swapfile none swap sw 0 0' >> /etc/fstab

# 3. Idle auto-stop: every 5 minutes, check for app use in the last 30 minutes; if none, shut down.
#    On EC2, shutting down from inside "stops" the server: compute charges pause, the disk and data stay.
cat > /usr/local/bin/idle-stop <<'EOF'
#!/usr/bin/env bash
IDLE_MINUTES=30
uptime_s=$(cut -d. -f1 /proc/uptime)
[ "$uptime_s" -lt $((IDLE_MINUTES * 60)) ] && exit 0      # just started: give it time
who | grep -q . && exit 0                                 # someone is logged in over SSH
cd /home/ubuntu/inventory-app || exit 0
# The page asks for /items each time it is opened or changed. Internet scanners that try
# random paths (/.env, /wp-login.php) do not count, so they cannot keep the server awake.
uses=$(docker compose logs --since "${IDLE_MINUTES}m" app 2>/dev/null | grep -c '"[A-Z]* /items' || true)
if [ "$uses" -eq 0 ]; then
  logger -t idle-stop "no app use for ${IDLE_MINUTES} minutes: stopping the server"
  shutdown -h now
fi
EOF
chmod +x /usr/local/bin/idle-stop

cat > /etc/systemd/system/idle-stop.service <<'EOF'
[Unit]
Description=Stop this server if the app has not been used for 30 minutes

[Service]
Type=oneshot
ExecStart=/usr/local/bin/idle-stop
EOF

cat > /etc/systemd/system/idle-stop.timer <<'EOF'
[Unit]
Description=Run idle-stop every 5 minutes

[Timer]
OnBootSec=5min
OnUnitActiveSec=5min

[Install]
WantedBy=timers.target
EOF

systemctl daemon-reload
systemctl enable --now idle-stop.timer
