# AWS resources

Everything created in AWS for this project, so it can all be torn down later.
Every resource has the tag `Project=inventory-app`.

- Account: ACCOUNT_ID
- Region: ap-southeast-2 (Sydney); Budgets live in us-east-1

| Stage | Resource | Name / ID | Region | Costs | Console | Delete with |
|---|---|---|---|---|---|---|
| 0 | AWS Budget ($1/month, credits not counted; email alerts at $0.50, $1 and forecast over $1) | `inventory-app-monthly` | us-east-1 (global) | Free | Billing and Cost Management → Budgets | `aws budgets delete-budget --region us-east-1 --account-id ACCOUNT_ID --budget-name inventory-app-monthly` |
| 2 | EC2 key pair (private key in `~/.ssh/inventory-app.pem`, not in Git) | `inventory-app` | ap-southeast-2 | Free | EC2 → Key pairs | `aws ec2 delete-key-pair --key-name inventory-app` and `rm ~/.ssh/inventory-app.pem` |
| 2 | Security group: HTTP 80 from anywhere, SSH 22 from YOUR_IP | `inventory-app-web` / `sg-003a6b9a32325b370` | ap-southeast-2 | Free | EC2 → Security groups | `aws ec2 delete-security-group --group-id sg-003a6b9a32325b370` (after the server is gone) |
| 2 | EC2 server, t3.micro, Ubuntu 24.04, stops itself after 30 min unused | `inventory-app` / `i-08e3cd04f6865cc15` | ap-southeast-2 | $0.0132/h while running | EC2 → Instances | `aws ec2 terminate-instances --instance-ids i-08e3cd04f6865cc15` |
| 2 | Its 8 GB gp3 disk (encrypted; deleted with the server) | `inventory-app-disk` | ap-southeast-2 | $0.77/month, even when stopped | EC2 → Volumes | deleted with the server |
| 2 | Elastic IP `13.237.122.215` | `inventory-app-ip` / `eipalloc-09703651984dccfc6` | ap-southeast-2 | $0.005/h, even when the server is stopped | EC2 → Elastic IPs | `aws ec2 release-address --allocation-id eipalloc-09703651984dccfc6` (after the server is gone) |
| 3 | ECR repository (private image store; scan on push; keeps the 5 newest images) | `inventory-app` / `ACCOUNT_ID.dkr.ecr.ap-southeast-2.amazonaws.com/inventory-app` | ap-southeast-2 | $0.10 per GB-month (image about 65 MB: under $0.01/month) | ECR → Private registry → Repositories | `aws ecr delete-repository --repository-name inventory-app --force` (also deletes its images) |
| 3 | IAM role + instance profile, attached to the server; inline policy `ecr-pull`: pull from the `inventory-app` repository only | `inventory-app-ec2` | global (IAM) | Free | IAM → Roles; EC2 → Instances → inventory-app → Security tab | `aws ec2 disassociate-iam-instance-profile --association-id $(aws ec2 describe-iam-instance-profile-associations --filters Name=instance-id,Values=i-08e3cd04f6865cc15 --query 'IamInstanceProfileAssociations[0].AssociationId' --output text)`, then `aws iam remove-role-from-instance-profile --instance-profile-name inventory-app-ec2 --role-name inventory-app-ec2`, `aws iam delete-instance-profile --instance-profile-name inventory-app-ec2`, `aws iam delete-role-policy --role-name inventory-app-ec2 --policy-name ecr-pull`, `aws iam delete-role --role-name inventory-app-ec2` |
