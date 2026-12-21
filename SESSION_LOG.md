# Session log

_Last updated: 2026-12-21_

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

Open questions / next:
- None. Server is stopped; start it with the command in README.md when needed (it gets a new public IP each start).
