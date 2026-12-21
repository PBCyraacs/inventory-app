# Supermarket Inventory

A learning project. See `README.md` for the components used and how to run it.

## Keep README.md current

`README.md` is a plain list of the technical components used, grouped by area, plus an endpoint table and the commands to run it. It is not questions and answers, and it does not explain why things are used. When work adds, removes or changes a component, endpoint or command, update the list in the same work, without being asked, and update the "Last updated" date. Put the README change in the same commit as the work, when the user asks for a commit or push.

## How the user wants to work

- Go one step at a time. After each step, explain what was built and the concepts behind it, then stop so the user can try it.
- Keep code short and simple, with plain SQL through psycopg.
- Docker is only for packaging the finished app to run on another computer. Day-to-day work does not use it.
- The laptop can turn off at any moment. After every prompt, update the "Session log" below with what was done, what is half-done and the next step, so a new session can carry on. Keep it short; no secrets or account ID (this file is in Git).

## Session log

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

Open questions / next:
- Release the Elastic IP 3.24.112.135? It costs about $3.60 a month while the server is stopped. The user has not decided yet.
