#!/usr/bin/env bash
# Builds the Docker version's EC2 server from nothing, in about 4 minutes:
# server + fixed address + first-boot setup + the app from ECR, with a fresh random database password.
# Run from your laptop:  ./aws/deploy.sh                  (starts with the 100 sample items)
#                        ./aws/deploy.sh backup.sql       (or with the items from a pg_dump file)
# Remove it again with:  ./aws/teardown.sh
#
# Uses these, which stay in AWS when the server is deleted (see aws-resources.md):
# the ECR repository and its image, the IAM role inventory-app-ec2, the security group
# inventory-app-web and the key pair inventory-app (~/.ssh/inventory-app.pem).
set -euo pipefail
cd "$(dirname "$0")/.."
export AWS_REGION=ap-southeast-2
backup=${1:-}
key=~/.ssh/inventory-app.pem
ssh_opts=(-i "$key" -o StrictHostKeyChecking=accept-new -o ConnectTimeout=5)

account=$(aws sts get-caller-identity --query Account --output text)
registry="$account.dkr.ecr.$AWS_REGION.amazonaws.com"

existing=$(aws ec2 describe-instances --filters Name=tag:Name,Values=inventory-app \
  Name=instance-state-name,Values=pending,running,stopping,stopped --query 'Reservations[].Instances[].InstanceId' --output text)
[ -n "$existing" ] && { echo "The server already exists: $existing"; exit 1; }

sg=$(aws ec2 describe-security-groups --group-names inventory-app-web --query 'SecurityGroups[0].GroupId' --output text)
my_ip=$(curl -s https://checkip.amazonaws.com)
allowed=$(aws ec2 describe-security-groups --group-ids "$sg" --query 'SecurityGroups[0].IpPermissions[].IpRanges[].CidrIp' --output text)
if ! grep -qw "$my_ip/32" <<< "$allowed"; then
  echo "SSH is not allowed from your IP ($my_ip). Update the rule first: see README, 'Update the SSH rule'."; exit 1
fi

echo "==> 1/4 Launching the server"
ami=$(aws ssm get-parameter --name /aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id \
  --query Parameter.Value --output text)
id=$(aws ec2 run-instances --image-id "$ami" --instance-type t3.micro --key-name inventory-app \
  --security-group-ids "$sg" --iam-instance-profile Name=inventory-app-ec2 --metadata-options HttpTokens=required \
  --block-device-mappings '[{"DeviceName":"/dev/sda1","Ebs":{"VolumeSize":8,"VolumeType":"gp3","Encrypted":true,"DeleteOnTermination":true}}]' \
  --user-data "$(sed "s/ACCOUNT_ID/$account/" aws/ec2-user-data.sh)" \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=inventory-app},{Key=Project,Value=inventory-app}]' \
    'ResourceType=volume,Tags=[{Key=Name,Value=inventory-app-disk},{Key=Project,Value=inventory-app}]' \
  --query 'Instances[0].InstanceId' --output text)
aws ec2 wait instance-running --instance-ids "$id"
echo "    $id"

echo "==> 2/4 Fixed address"
read -r alloc ip < <(aws ec2 allocate-address --domain vpc \
  --tag-specifications 'ResourceType=elastic-ip,Tags=[{Key=Name,Value=inventory-app-ip},{Key=Project,Value=inventory-app}]' \
  --query '[AllocationId,PublicIp]' --output text)
aws ec2 associate-address --instance-id "$id" --allocation-id "$alloc" >/dev/null
echo "    $ip"

echo "==> 3/4 Waiting for the first-boot setup (Docker, swap, idle auto-stop)"
until ssh "${ssh_opts[@]}" "ubuntu@$ip" true 2>/dev/null; do sleep 5; done
ssh "${ssh_opts[@]}" "ubuntu@$ip" 'cloud-init status --wait >/dev/null; cloud-init status'

echo "==> 4/4 Copying the app's files and starting it"
scp -q "${ssh_opts[@]}" docker-compose.yml schema.sql seed.sql "ubuntu@$ip:inventory-app/"
# .env is made on the server, so the database password never leaves it. ($registry is filled in here.)
# shellcheck disable=SC2029
ssh "${ssh_opts[@]}" "ubuntu@$ip" "cd inventory-app && umask 077 && cat > .env <<ENV
POSTGRES_USER=inventory
POSTGRES_PASSWORD=\$(openssl rand -hex 16)
POSTGRES_DB=inventory
APP_PORT=80
APP_IMAGE=$registry/inventory-app
ENV
docker compose pull -q && docker compose up -d --no-build --wait"
if [ -n "$backup" ]; then
  echo "    loading the items from $backup"
  ssh "${ssh_opts[@]}" "ubuntu@$ip" 'cd inventory-app && docker compose exec -T db sh -c "psql -q -U \$POSTGRES_USER -d \$POSTGRES_DB -c \"DROP TABLE items CASCADE\" && psql -q -v ON_ERROR_STOP=1 -U \$POSTGRES_USER -d \$POSTGRES_DB"' < "$backup" >/dev/null
fi

echo
echo "Done: http://$ip   (server $id)"
echo "SSH:  ssh -i $key ubuntu@$ip"
