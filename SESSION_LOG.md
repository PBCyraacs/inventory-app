# Session log

_Last updated: 2026-12-24_

Branch `main`: the laptop version, no AWS. (The AWS version and its log are on `nondocker-aws`.)

Done 2026-12-23:
- Brought Docker Compose (app, database, Nginx), healthchecks and `/health` over from the `docker` branch, without its AWS parts. Replaces the all-in-one image and `start.sh`.
- Debugging exercise done: wrong password, found in the `db` logs.
- `.env` (laptop passwords only) is now in Git, and the GitHub repo is public, both at the user's choice.
- Containers and development services are stopped, autostart is off.
- Added checkpoint tests (`tests/`), Kubernetes on the laptop (`k8s/`, port 8081) and Jenkins (`jenkins/`, `Jenkinsfile`, port 8090). Tested: green and red builds, a build started by a new commit, no-downtime update, rollback, backup and restore, cluster off and on.
- Removed the Kubernetes scripts at the user's ask: they want to learn by typing the commands. `k8s/LEARN.md` is now a by-hand walkthrough (tested on a throwaway cluster), and the deploy steps are in the `Jenkinsfile`.

Done 2026-12-24:
- `k8s/manifests/backup.yaml`: a successful backup now also deletes `.sql.part` files left by failed tries. The user applies it to the cluster by hand.

Next: the user applies it and tries `backup-now`, then section 8 of `k8s/LEARN.md`.
