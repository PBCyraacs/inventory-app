# Session log

_Last updated: 2026-12-23_

Branch `main`: the laptop version, no AWS. (The AWS version and its log are on `nondocker-aws`.)

Done 2026-12-23:
- Brought Docker Compose (app, database, Nginx), healthchecks and `/health` over from the `docker` branch, without its AWS parts. Replaces the all-in-one image and `start.sh`.
- Debugging exercise done: wrong password, found in the `db` logs.
- `.env` (laptop passwords only) is now in Git, and the GitHub repo is public, both at the user's choice.
- Containers and development services are stopped, autostart is off.

Next: the user picks the next step.
