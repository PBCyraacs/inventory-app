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
