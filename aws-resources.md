# AWS resources

Everything created in AWS for this project, so it can all be torn down later.
Every resource has the tag `Project=inventory-app`. Region: ap-southeast-2 (Sydney); Budgets live in us-east-1.
`ACCOUNT_ID` and `YOUR_IP` are placeholders; `aws-resources.local.md` (not in Git) has the real values.

Shared by both AWS branches:

| Resource | Name / ID | Costs | Console | Delete with |
|---|---|---|---|---|
| AWS Budget ($1/month, credits not counted; email alerts at $0.50, $1 and forecast over $1) | `inventory-app-monthly` | Free | Billing and Cost Management → Budgets | `aws budgets delete-budget --region us-east-1 --account-id ACCOUNT_ID --budget-name inventory-app-monthly` |
| EC2 key pair (private key in `~/.ssh/inventory-app.pem`, not in Git) | `inventory-app` | Free | EC2 → Key pairs | `aws ec2 delete-key-pair --key-name inventory-app` and `rm ~/.ssh/inventory-app.pem` |
| Security group: HTTP 80 from anywhere, SSH 22 from YOUR_IP | `inventory-app-web` / `sg-003a6b9a32325b370` | Free | EC2 → Security groups | `aws ec2 delete-security-group --group-id sg-003a6b9a32325b370` (after both servers are gone) |

This branch (`nondocker-aws`):

| Resource | Name / ID | Costs | Console | Delete with |
|---|---|---|---|---|
| EC2 server, t3.micro, Ubuntu 24.04, no Docker, stops itself after 30 min unused | `inventory-app-nondocker` / `i-0cee759a8f1619312` | $0.0132/h while running | EC2 → Instances | `aws ec2 terminate-instances --instance-ids i-0cee759a8f1619312` |
| Its 8 GB gp3 disk (encrypted; deleted with the server) | `inventory-app-nondocker-disk` | $0.77/month, even when stopped | EC2 → Volumes | deleted with the server |
| Elastic IP `3.24.112.135` | `inventory-app-nondocker-ip` / `eipalloc-08bb503e8e04969d7` | $0.005/h, even when the server is stopped | EC2 → Elastic IPs | `aws ec2 release-address --allocation-id eipalloc-08bb503e8e04969d7` (after the server is gone) |

The `docker` branch's server, Elastic IP, ECR repository and IAM role are listed in that branch's `aws-resources.md`.
All commands need `--region ap-southeast-2` unless your AWS CLI defaults to it.
