# Session log

_Last updated: 2026-12-22_

Branch `nondocker-aws`, AWS region ap-southeast-2 (Sydney). Every AWS resource is listed in `aws-resources.md`.

Current state:
- The EC2 server `inventory-app-nondocker` (i-0cee759a8f1619312) is **stopped**, with its data kept. Start it with the command in `README.md`.
- The app is reachable only at https://u3hx3p2n05.execute-api.ap-southeast-2.amazonaws.com: API Gateway, then VPC link `pojz94`, then Cloud Map, then the server's private address 172.31.37.199:80. Port 80 is closed to the public. SSH is allowed only from the laptop's IP.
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

Open questions / next:
- The GitHub repo is private, so `git pull` on the server (and the `git clone` in `aws/ec2-user-data.sh`) no longer works. Adding a read-only deploy key was blocked; the user has to allow it or pick another way. Until then, deploy by copying files over SSH; the server's Git checkout has these changes as uncommitted edits.
- Server is RUNNING (stops itself after 30 min with no /items requests).
