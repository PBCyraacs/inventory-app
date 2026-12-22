# AWS resources

Everything created in AWS for this project, so it can all be torn down later.
Every resource has the tag `Project=inventory-app`. Region: ap-southeast-2 (Sydney); Budgets live in us-east-1.
`ACCOUNT_ID` and `YOUR_IP` are placeholders; `aws-resources.local.md` has the real values (the GitHub repo is private).

Shared by both AWS branches:

| Resource | Name / ID | Costs | Console | Delete with |
|---|---|---|---|---|
| AWS Budget ($1/month, credits not counted; email alerts at $0.50, $1 and forecast over $1) | `inventory-app-monthly` | Free | Billing and Cost Management → Budgets | `aws budgets delete-budget --region us-east-1 --account-id ACCOUNT_ID --budget-name inventory-app-monthly` |
| EC2 key pair (private key in `~/.ssh/inventory-app.pem`, not in Git) | `inventory-app` | Free | EC2 → Key pairs | `aws ec2 delete-key-pair --key-name inventory-app` and `rm ~/.ssh/inventory-app.pem` |
| Security group: HTTP 80 only from the VPC link's security group, SSH 22 from YOUR_IP | `inventory-app-web` / `sg-003a6b9a32325b370` | Free | EC2 → Security groups | `aws ec2 delete-security-group --group-id sg-003a6b9a32325b370` (after the server is gone) |

This branch (`nondocker-aws`):

| Resource | Name / ID | Costs | Console | Delete with |
|---|---|---|---|---|
| EC2 server, t3.micro, Ubuntu 24.04, no Docker, stops itself after 30 min unused | `inventory-app-nondocker` / `i-0cee759a8f1619312` | $0.0132/h while running | EC2 → Instances | `aws ec2 terminate-instances --instance-ids i-0cee759a8f1619312` |
| Its 8 GB gp3 disk (encrypted; deleted with the server) | `inventory-app-nondocker-disk` | $0.77/month, even when stopped | EC2 → Volumes | deleted with the server |
| Public IPv4 address (automatic, changes on every start; Elastic IP 3.24.112.135 released 2026-12-21) | none | $0.005/h while running only | EC2 → Instances | goes with the server |
| SSM parameter (SecureString, standard tier, encrypted with the AWS-managed `aws/ssm` key): the database password | `/inventory-app/db-password` | Free | Systems Manager → Parameter Store | `aws ssm delete-parameter --name /inventory-app/db-password` |
| IAM role + instance profile, attached to the server; inline policy `read-db-password`: read that one parameter only | `inventory-app-nondocker-ec2` | Free | IAM → Roles; EC2 → Instances → inventory-app-nondocker → Security tab | `aws ec2 disassociate-iam-instance-profile --association-id $(aws ec2 describe-iam-instance-profile-associations --filters Name=instance-id,Values=i-0cee759a8f1619312 --query 'IamInstanceProfileAssociations[0].AssociationId' --output text)`, then `aws iam remove-role-from-instance-profile --instance-profile-name inventory-app-nondocker-ec2 --role-name inventory-app-nondocker-ec2`, `aws iam delete-instance-profile --instance-profile-name inventory-app-nondocker-ec2`, `aws iam delete-role-policy --role-name inventory-app-nondocker-ec2 --policy-name read-db-password`, `aws iam delete-role --role-name inventory-app-nondocker-ec2` |
| API Gateway HTTP API: HTTPS address, forwards everything to the server (routes `ANY /` and `ANY /{proxy+}`, stage `$default`, 20 requests/second limit) | `inventory-app-nondocker` / `u3hx3p2n05` | $1.29 per million requests (a few cents at most) | API Gateway → APIs | `aws apigatewayv2 delete-api --api-id u3hx3p2n05` |
| API Gateway VPC link (in the default VPC's 3 subnets), with its own security group `inventory-app-nondocker-vpclink` (no inbound rules) | `inventory-app-nondocker` / `pojz94`; `sg-00925428dfc66baf0` | Free | API Gateway → VPC links; EC2 → Security groups | after the API: `aws apigatewayv2 delete-vpc-link --vpc-link-id pojz94`, wait a few minutes, then `aws ec2 revoke-security-group-ingress --group-id sg-003a6b9a32325b370 --protocol tcp --port 80 --source-group sg-00925428dfc66baf0` and `aws ec2 delete-security-group --group-id sg-00925428dfc66baf0` |
| Cloud Map HTTP namespace + service, with the server registered as `172.31.37.199:80` (API Gateway's integration `herh58b` points at it) | `inventory-app` / `ns-rhnexbuqs4zii374`; `nondocker-app` / `srv-mkq55kd3mjpeggd3` | $0.10/month per registered server, $1 per million lookups | Cloud Map → Namespaces | after the API: `aws servicediscovery deregister-instance --service-id srv-mkq55kd3mjpeggd3 --instance-id i-0cee759a8f1619312`, then `aws servicediscovery delete-service --id srv-mkq55kd3mjpeggd3`, `aws servicediscovery delete-namespace --id ns-rhnexbuqs4zii374` |
| Lambda function (Python 3.13, arm64, 128 MB, 6 s timeout) with a public function URL: a dish's ingredients from TheMealDB | `inventory-app-recipe` | Free tier: 1 million requests a month | Lambda → Functions | `aws lambda delete-function --function-name inventory-app-recipe` (also deletes its URL) |
| IAM role for that function; inline policy `write-own-logs` | `inventory-app-recipe-lambda` | Free | IAM → Roles | `aws iam delete-role-policy --role-name inventory-app-recipe-lambda --policy-name write-own-logs`, then `aws iam delete-role --role-name inventory-app-recipe-lambda` |
| CloudWatch log group (kept 7 days): that function's logs | `/aws/lambda/inventory-app-recipe` | under $0.01/month | CloudWatch → Log groups | `aws logs delete-log-group --log-group-name /aws/lambda/inventory-app-recipe` |
| DynamoDB table (on-demand, key `dish`; one test item, not used by the code yet) | `inventory-app-recipes` | Free tier: 25 GB stored; reads/writes cost fractions of a cent | DynamoDB → Tables | `aws dynamodb delete-table --table-name inventory-app-recipes` |
| CloudWatch log group (kept 7 days) | `/inventory-app/app` | $0.67 per GB sent, $0.033 per GB-month kept (a few MB: under $0.01/month) | CloudWatch → Log groups | `aws logs delete-log-group --log-group-name /inventory-app/app` |
| CloudWatch agent metrics `mem_used_percent`, `disk_used_percent` (namespace `CWAgent`) | sent by the server | $0.30 each per month, only for hours reported | CloudWatch → Metrics → CWAgent | stop with the server; nothing to delete (unused metrics expire) |
| CloudWatch alarms (email on alarm and on OK) | `inventory-app-cpu-high`, `inventory-app-memory-high`, `inventory-app-disk-high`, `inventory-app-status-check-failed` | $0.10 each per month | CloudWatch → Alarms | `aws cloudwatch delete-alarms --alarm-names inventory-app-cpu-high inventory-app-memory-high inventory-app-disk-high inventory-app-status-check-failed` |
| SNS topic + email subscription (to your Gmail) | `inventory-app-alerts` | Free (first 1,000 emails a month) | Simple Notification Service → Topics | `aws sns delete-topic --topic-arn arn:aws:sns:ap-southeast-2:ACCOUNT_ID:inventory-app-alerts` |
| EventBridge rule: server `running` or `stopped` → email through the SNS topic + save to the log group below | `inventory-app-power` | Free (AWS service events) | Amazon EventBridge → Rules | `aws events remove-targets --rule inventory-app-power --ids email history`, then `aws events delete-rule --name inventory-app-power` |
| CloudWatch log group (kept 90 days): start/stop history | `/aws/events/inventory-app-power` | under $0.01/month | CloudWatch → Log groups | `aws logs delete-log-group --log-group-name /aws/events/inventory-app-power` |
| CloudWatch Logs resource policy: lets that rule write to that log group only | `inventory-app-eventbridge-to-logs` | Free | (CLI only) | `aws logs delete-resource-policy --policy-name inventory-app-eventbridge-to-logs` |
| SNS topic policy statement: lets that rule publish to `inventory-app-alerts` | `EventBridgePowerAlerts` | Free | SNS → Topics → inventory-app-alerts → Access policy | deleted with the topic |
| IAM inline policy on the server's role: `SetAlarmState` on the four alarms only, for the page's test-alert buttons | `test-alarms` on `inventory-app-nondocker-ec2` | Free | IAM → Roles → inventory-app-nondocker-ec2 | `aws iam delete-role-policy --role-name inventory-app-nondocker-ec2 --policy-name test-alarms` (before deleting the role) |
| IAM inline policy on the server's role: write to the log group, send `CWAgent` metrics | `cloudwatch-agent` on `inventory-app-nondocker-ec2` | Free | IAM → Roles → inventory-app-nondocker-ec2 | `aws iam delete-role-policy --role-name inventory-app-nondocker-ec2 --policy-name cloudwatch-agent` (before deleting the role) |

The alarms watch one server by its instance ID, and Cloud Map points at its private address: if the server is rebuilt, run the `put-metric-alarm` commands again with the new ID, and register the new server in Cloud Map (`aws servicediscovery register-instance --service-id srv-mkq55kd3mjpeggd3 --instance-id NEW_ID --attributes AWS_INSTANCE_IPV4=NEW_PRIVATE_IP,AWS_INSTANCE_PORT=80`) after deregistering the old one.

The `docker` branch's server, Elastic IP, ECR repository and IAM role are listed in that branch's `aws-resources.md`.
All commands need `--region ap-southeast-2` unless your AWS CLI defaults to it.
