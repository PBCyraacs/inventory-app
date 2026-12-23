# Learn Kubernetes with this app

Start it with `k8s/up.sh`, then open http://localhost:8081. It has its own database, separate from the Docker Compose version on 8080.

Type this once in each new terminal. It shortens `kubectl` and points it at this app:

```bash
alias k='kubectl --context kind-inventory --namespace inventory'
```

## The words

- **Pod**: one running copy of something, usually one container.
- **Deployment**: keeps the number of pods you ask for running (`app`, `web`).
- **StatefulSet**: the same, for things that keep data (`db`).
- **Service**: a fixed name for pods that come and go. Nginx reaches the API as `app`.
- **ConfigMap** and **Secret**: settings and passwords, kept outside the image.
- **CronJob**: runs something on a schedule (`backup`).

The files are in `k8s/manifests/`. Read them in this order: `db`, `app`, `web`, `backup`.

## 1. Look around

```bash
k get pods                      # what is running?
k logs deploy/app --tail 20     # one app pod's logs
k describe pod db-0             # everything about one pod; "Events" at the end is the useful part
```

## 2. Kill it and watch it come back

```bash
k get pods -w                   # terminal 1: watch (Ctrl+C to stop)
k delete pod -l app=app         # terminal 2: delete both app pods
```

You asked for 2 copies, so Kubernetes makes 2 new ones.

## 3. Run more copies

```bash
k scale deploy/app --replicas=3
k get pods
k scale deploy/app --replicas=2
```

## 4. Update the app, then undo it

Change something you can see, such as a heading in `frontend/src/App.jsx`. Then:

```bash
k8s/deploy.sh                   # build and update; the old version answers until the new one is ready
k rollout undo deploy/web       # go back to the version before
```

`undo` prints a warning about `kubectl apply`. It is safe here: the next `deploy.sh` sets everything again.

## 5. Fix a broken update

```bash
k set image deploy/app api=inventory-app:does-not-exist
k get pods                      # which pod is in trouble? Does the page still work? Why?
k describe pod -l app=app       # find the reason under Events
k rollout undo deploy/app       # fix it
```

## 6. Switch the database off

```bash
k scale statefulset/db --replicas=0
k get pods                      # after about 20 seconds: the app pods run, but are 0/1 ready
k scale statefulset/db --replicas=1
```

The app pods are not restarted, because restarting them would not fix the database. They are only taken out of use until `/health` works again.

## 7. Back up and restore

The backup runs at 2:00 every night. Run it now:

```bash
k create job --from=cronjob/backup backup-now
k logs -f job/backup-now
k delete job backup-now
ls -t ~/inventory-app-backups/kubernetes
```

Delete an item on the page, then bring it back. This replaces all items with the ones in the newest backup:

```bash
file=$(ls -t ~/inventory-app-backups/kubernetes/items-*.sql | head -1)
k exec -i db-0 -- psql -q -U inventory < "$file"
```

## Off, on and remove

```bash
docker stop inventory-control-plane     # off; everything is kept
docker start inventory-control-plane    # on; ready in about a minute
kind delete cluster --name inventory    # remove it and its database; the backups stay
```
