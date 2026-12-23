# Session log

_Last updated: 2026-12-23_

Branch `nondocker-aws`, AWS region ap-southeast-2 (Sydney). Every AWS resource is listed in `aws-resources.md`.

Current state:
- The EC2 server `inventory-app-nondocker` (i-0cee759a8f1619312) is **stopped**, with its data kept; when started, it stops itself after 30 unused minutes. Start it with the command in `README.md`.
- Main address: https://d3j4wkn14b38yy.cloudfront.net (CloudFront), which passes requests to API Gateway.
- API Gateway address: https://u3hx3p2n05.execute-api.ap-southeast-2.amazonaws.com: API Gateway, then VPC link `pojz94`, then Cloud Map, then the server's private address 172.31.37.199:80. Port 80 is closed to the public. SSH is allowed only from the laptop's IP.
- The Docker server is deleted (2026-12-21).

Done 2026-12-21:
- Closed public port 80 and deleted the old API Gateway integrations; documented the VPC link and Cloud Map.
- Stopped the server.
- Committed and pushed the docs and this log.
- Wrote a one-paragraph summary of the app for the user's progress report.
- Moved this log out of CLAUDE.md into SESSION_LOG.md.
- End of session: checked that no EC2 server is running.
- Committed and pushed CLAUDE.md and SESSION_LOG.md.
- Made the GitHub repo private, released the Elastic IP, and put aws-resources.local.md (real IDs) in Git.
- Made the Docker Hub image pbcyraacs/inventory-app private (README updated).

Done 2026-12-22:
- Confirmed the alerts email subscription is confirmed. User chose the HIGH help level.
- Added EventBridge rule `inventory-app-power`: emails when the server reaches running/stopped, and keeps the history in log group `/aws/events/inventory-app-power` (90 days). Tested: started and stopped the server; both events logged, 2 emails delivered by SNS, 0 failures; the app answered on HTTPS and the server got an automatic public IP. Committed and pushed.

- Started the server (running; public IP 16.178.224.171 this time).
- Added the "Test alerts" button: `POST /alerts/{cpu,memory,disk,status}` in main.py (boto3 SetAlarmState, 60 s cooldown), `frontend/src/AlertTest.jsx`, IAM policy `test-alarms`. Deployed by copying files over SSH and tested (CPU alarm email sent, back to OK in 23 s). Committed and pushed.
- Credits: $159.53 left (expire 2027-06-14). For the $20 Lambda and $20 Bedrock activities: Bedrock can't be called from code here (in-Region Nova quotas are 0 and can't be raised; Claude needs cross-Region profiles, which aren't allowed), so the Lambda function `inventory-app-recipe` (public function URL) looks dishes up on TheMealDB. The page's search box now shows "Ingredients for <dish>" and which products are stocked (`Recipe.jsx`). Lambda activity: COMPLETED, credits now $179.53. Deployed to the server by copying files. Committed and pushed.

- Published a public showcase copy: https://github.com/PBCyraacs/inventory-app-aws (one fresh commit of nondocker-aws, author = GitHub noreply email; left out aws-resources.local.md, SESSION_LOG.md, CLAUDE.md; live app and Lambda URLs shown, at the user's choice). It does not update by itself: re-copy and re-scan when sharing a newer version. This private repo stays private.

- Amplify activity: created Amplify Gen 3 app `inventory-app`; page copy live at https://preview-g5xf--inventory-app-pm73kd.amplify.app (prebuilt, `VITE_API_URL` = API Gateway). Added `frontend/src/api.js`, CORS on API Gateway + Lambda URL, and FastAPI `CORSMiddleware` (API Gateway's ANY route sends the browser preflight to FastAPI). Deployed backend + page to the server by copying. Amplify and DynamoDB activities COMPLETED; credits still $199.53, expect $239.53. All 7 activities done. Committed and pushed.

Done 2026-12-23:
- On the `docker` branch (laptop only): Nginx and healthchecks; committed and pushed there.
- CloudFront (account now verified): distribution `E1MRI7NYAEAQ4R` in front of API Gateway; address added to the recipe Lambda's CORS. Tested: page, API, add/edit/delete, caching, HTTP redirect. Docs updated, committed and pushed.
- Database password moved from Parameter Store to Secrets Manager (`inventory-app/db-password`, policy `read-db-secret`); scripts deployed by copying and tested with the old access removed. The old parameter is deleted.
- Server stopped again.
- Made the GitHub repo public, at the user's choice, knowing it shows aws-resources.local.md (account number, home IP) and commit emails. History scanned first: no keys or AWS password.
- Removed the `docker` branch; saved as the tag `docker-aws-old`. Its ECR repository and IAM role `inventory-app-ec2` are still in AWS, unused.
- Not added: CloudFront access logs, WAF (WAF costs money).

Open questions / next:
- Amplify made two roles with PowerUserAccess; a static prebuilt page doesn't use them. Could narrow them with `aws amplifygen3 env edit --role-arn`.
- Bedrock playground activity: COMPLETED despite the ThrottlingException; credits now $199.53. Activities left: Amplify and DynamoDB ($20 each).
- Created DynamoDB table `inventory-app-recipes` (key `dish`, on-demand) with one test item; DynamoDB activity COMPLETED (credit expected: $219.53). Not used by code yet; could become the Lambda's recipe cache. Only the Amplify activity is left.
- The server's Git checkout has uncommitted edits, because changes were deployed by copying files. The repo is public again, so `git pull` can work there once those edits are discarded.
