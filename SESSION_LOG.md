# Session log

_Last updated: 2026-12-23_

Branch `docker`. The user stopped using AWS on 2026-12-23: work is on the laptop only. (AWS history: SESSION_LOG.md on `nondocker-aws`.)

Done 2026-12-23:
- Written: `/health` in main.py, healthchecks for `app` and `web`, Nginx container `web` (`nginx/nginx.conf`), README. main.py no longer serves the page.

- Tested: all routes through Nginx, add/edit/delete, database stopped (app turns unhealthy, then recovers), app container recreated with a new address. The 100 items are unchanged.

Committed and pushed. `frontend/dist-amplify/` is a leftover Amplify build from `nondocker-aws`; do not commit it.

Next: the user tries it at http://localhost:8080 and picks the next step.
