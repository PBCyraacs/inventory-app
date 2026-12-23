# AWS resources

Everything created in AWS for this project, so it can all be torn down later.
Every resource has the tag `Project=inventory-app`.

- Account: 648617468515
- Region: ap-southeast-2 (Sydney); Budgets live in us-east-1

| Stage | Resource | Name / ID | Region | Costs | Console | Delete with |
|---|---|---|---|---|---|---|
| 0 | AWS Budget ($1/month, credits not counted; email alerts at $0.50, $1 and forecast over $1) | `inventory-app-monthly` | us-east-1 (global) | Free | Billing and Cost Management → Budgets | `aws budgets delete-budget --region us-east-1 --account-id 648617468515 --budget-name inventory-app-monthly` |
| 2 | EC2 key pair (private key in `~/.ssh/inventory-app.pem`, not in Git) | `inventory-app` | ap-southeast-2 | Free | EC2 → Key pairs | `aws ec2 delete-key-pair --key-name inventory-app` and `rm ~/.ssh/inventory-app.pem` |
| 2 | Security group: HTTP 80 only from the VPC link SG sg-00925428dfc66baf0, SSH 22 from 115.246.208.43 | `inventory-app-web` / `sg-003a6b9a32325b370` | ap-southeast-2 | Free | EC2 → Security groups | `aws ec2 delete-security-group --group-id sg-003a6b9a32325b370` (after the server is gone) |
| 3 | ECR repository (private image store; scan on push; keeps the 5 newest images) | `inventory-app` / `648617468515.dkr.ecr.ap-southeast-2.amazonaws.com/inventory-app` | ap-southeast-2 | $0.10 per GB-month (image about 65 MB: under $0.01/month) | ECR → Private registry → Repositories | `aws ecr delete-repository --repository-name inventory-app --force` (also deletes its images) |
| 3 | IAM role + instance profile, attached to the server; inline policy `ecr-pull`: pull from the `inventory-app` repository only | `inventory-app-ec2` | global (IAM) | Free | IAM → Roles; EC2 → Instances → inventory-app → Security tab | `aws ec2 disassociate-iam-instance-profile --association-id $(aws ec2 describe-iam-instance-profile-associations --filters Name=instance-id,Values=i-08e3cd04f6865cc15 --query 'IamInstanceProfileAssociations[0].AssociationId' --output text)`, then `aws iam remove-role-from-instance-profile --instance-profile-name inventory-app-ec2 --role-name inventory-app-ec2`, `aws iam delete-instance-profile --instance-profile-name inventory-app-ec2`, `aws iam delete-role-policy --role-name inventory-app-ec2 --policy-name ecr-pull`, `aws iam delete-role --role-name inventory-app-ec2` |
| nondocker | EC2 server, t3.micro, no Docker | `inventory-app-nondocker` / `i-0cee759a8f1619312` | ap-southeast-2 | $0.0132/h while running | EC2 → Instances | `aws ec2 terminate-instances --instance-ids i-0cee759a8f1619312` |
| nondocker | Its 8 GB gp3 disk (deleted with the server) | `inventory-app-nondocker-disk` | ap-southeast-2 | $0.77/month | EC2 → Volumes | deleted with the server |
| nondocker | Public IPv4 (automatic, new on every start). Elastic IP 3.24.112.135 released 2026-12-21 | none | ap-southeast-2 | $0.005/h while running | EC2 → Instances | goes with the server |
| nondocker | Old SSM parameter: database password (no longer used) | `/inventory-app/db-password` | ap-southeast-2 | Free | Systems Manager → Parameter Store | `aws ssm delete-parameter --name /inventory-app/db-password` |
| nondocker | IAM role + instance profile: read the `inventory-app/db-password` secret | `inventory-app-nondocker-ec2` | global (IAM) | Free | IAM → Roles | see aws-resources.md on the nondocker-aws branch |

Docker server, its disk and Elastic IP 13.237.122.215: deleted 2026-12-21. Rebuild with ./aws/deploy.sh on the docker branch. Items saved in ~/inventory-app-backups/docker-server-2026-12-21.sql
| nondocker | CloudWatch log group (7 days) | `/inventory-app/app` | ap-southeast-2 | < $0.01/month | CloudWatch → Log groups | `aws logs delete-log-group --log-group-name /inventory-app/app` |
| nondocker | 4 CloudWatch alarms | `inventory-app-cpu-high`, `-memory-high`, `-disk-high`, `-status-check-failed` | ap-southeast-2 | $0.10 each/month | CloudWatch → Alarms | `aws cloudwatch delete-alarms --alarm-names inventory-app-cpu-high inventory-app-memory-high inventory-app-disk-high inventory-app-status-check-failed` |
| nondocker | SNS topic + Gmail subscription | `arn:aws:sns:ap-southeast-2:648617468515:inventory-app-alerts` | ap-southeast-2 | Free | SNS → Topics | `aws sns delete-topic --topic-arn arn:aws:sns:ap-southeast-2:648617468515:inventory-app-alerts` |
| nondocker | IAM inline policy `cloudwatch-agent` on `inventory-app-nondocker-ec2` | | global | Free | IAM → Roles | `aws iam delete-role-policy --role-name inventory-app-nondocker-ec2 --policy-name cloudwatch-agent` |
| nondocker | API Gateway HTTP API (HTTPS front door) | `inventory-app-nondocker` / `u3hx3p2n05`, https://u3hx3p2n05.execute-api.ap-southeast-2.amazonaws.com | ap-southeast-2 | $1.29/million requests | API Gateway → APIs | `aws apigatewayv2 delete-api --api-id u3hx3p2n05` |
| nondocker | API Gateway VPC link + its security group `inventory-app-nondocker-vpclink` | `pojz94`; `sg-00925428dfc66baf0` | ap-southeast-2 | Free | API Gateway → VPC links | see aws-resources.md |
| nondocker | Cloud Map namespace + service (server at 172.31.37.199:80) | `ns-rhnexbuqs4zii374`; `srv-mkq55kd3mjpeggd3` | ap-southeast-2 | $0.10/month | Cloud Map → Namespaces | see aws-resources.md |
| nondocker | EventBridge rule (server started/stopped → email + log) | `arn:aws:events:ap-southeast-2:648617468515:rule/inventory-app-power` | ap-southeast-2 | Free | EventBridge → Rules | see aws-resources.md |
| nondocker | Log group (90 days) + logs resource policy `inventory-app-eventbridge-to-logs` + SNS policy statement `EventBridgePowerAlerts` | `/aws/events/inventory-app-power` | ap-southeast-2 | < $0.01/month | CloudWatch → Log groups | see aws-resources.md |
| nondocker | IAM inline policy `test-alarms` on `inventory-app-nondocker-ec2` (SetAlarmState on the 4 alarms) | | global | Free | IAM → Roles | `aws iam delete-role-policy --role-name inventory-app-nondocker-ec2 --policy-name test-alarms` |
| nondocker | Lambda function + public URL https://gmxtzctaesiheszoryd2jblzk40xhdxz.lambda-url.ap-southeast-2.on.aws/ | `arn:aws:lambda:ap-southeast-2:648617468515:function:inventory-app-recipe` | ap-southeast-2 | Free tier | Lambda → Functions | see aws-resources.md |
| nondocker | IAM role `inventory-app-recipe-lambda` + log group `/aws/lambda/inventory-app-recipe` (7 days) | | ap-southeast-2 | Free | IAM → Roles | see aws-resources.md |
| nondocker | DynamoDB table (on-demand, key dish) | `arn:aws:dynamodb:ap-southeast-2:648617468515:table/inventory-app-recipes` | ap-southeast-2 | Free tier | DynamoDB → Tables | `aws dynamodb delete-table --table-name inventory-app-recipes` |
| nondocker | Amplify Gen 3 app `inventory-app` (preview: https://preview-g5xf--inventory-app-pm73kd.amplify.app) + roles Amplify-inventory-app-preview-role-b052aeec, Amplify-inventory-app-production-role-a3d0ed89 (PowerUserAccess) | | ap-southeast-2 | Free tier | Amplify Gen 3 → Apps | see aws-resources.md |
| nondocker | CloudFront distribution, https://d3j4wkn14b38yy.cloudfront.net | `E1MRI7NYAEAQ4R` | global | Free tier | CloudFront → Distributions | see aws-resources.md |
| nondocker | Secrets Manager secret: database password | `inventory-app/db-password` | ap-southeast-2 | $0.40/month | Secrets Manager → Secrets | see aws-resources.md |
