#!/usr/bin/env bash
# Deletes the Docker version's EC2 server and its fixed address, so they stop costing money.
# The items in its database are deleted with it: save them first if you want them, e.g.
#   ssh -i ~/.ssh/inventory-app.pem ubuntu@IP 'cd inventory-app && docker compose exec -T db sh -c "pg_dump -U \$POSTGRES_USER -d \$POSTGRES_DB"' > backup.sql
# Keeps the ECR repository, IAM role, security group and key pair, so ./aws/deploy.sh can rebuild it.
set -euo pipefail
export AWS_REGION=ap-southeast-2

id=$(aws ec2 describe-instances --filters Name=tag:Name,Values=inventory-app Name=tag:Project,Values=inventory-app \
  Name=instance-state-name,Values=pending,running,stopping,stopped --query 'Reservations[].Instances[].InstanceId' --output text)
if [ -n "$id" ]; then
  aws ec2 terminate-instances --instance-ids "$id" >/dev/null
  aws ec2 wait instance-terminated --instance-ids "$id"
  echo "Server $id deleted (and its disk)"
fi

alloc=$(aws ec2 describe-addresses --filters Name=tag:Name,Values=inventory-app-ip Name=tag:Project,Values=inventory-app \
  --query 'Addresses[].AllocationId' --output text)
if [ -n "$alloc" ]; then
  aws ec2 release-address --allocation-id "$alloc"
  echo "Fixed address $alloc released"
fi
