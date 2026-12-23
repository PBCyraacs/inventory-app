# Learn Kubernetes with this app

You put the app on a cluster by hand, one part at a time. Run everything from the project folder (`cd ~/inventory-app`).

## The words

- **Cluster**: the computers Kubernetes runs on. Yours is one pretend computer inside Docker, made by `kind`.
- **Pod**: one running copy of something, usually one container.
- **Deployment**: keeps the number of pods you ask for running (`app`, `web`).
- **StatefulSet**: the same, for things that keep data (`db`).
- **Service**: a fixed name for pods that come and go. Nginx reaches the API as `app`.
- **ConfigMap** and **Secret**: settings and passwords, kept outside the image.
- **CronJob**: runs something on a schedule (`backup`).

You describe what you want in a file, `kubectl apply` hands it over, and Kubernetes keeps it that way.

# Part 1: Put the app on Kubernetes

## 1. Create the cluster

```bash
mkdir -p ~/inventory-app-backups/kubernetes
kind create cluster --config k8s/cluster.yaml
kubectl get nodes                        # your one pretend computer: Ready
```

## 2. Make a space for the app

A namespace is like a folder. The second command makes it the default, so you don't have to name it each time.

```bash
kubectl create namespace inventory
kubectl config set-context --current --namespace=inventory
```

## 3. Build the images and copy them in

The cluster can't see the images on your laptop until you load them. `v1` is the version name.

```bash
docker build --target app -t inventory-app:v1 .
docker build --target web -t inventory-web:v1 .
kind load docker-image --name inventory inventory-app:v1 inventory-web:v1
```

## 4. Start the database

It needs a password (a Secret) and the SQL files that fill it (a ConfigMap) first.

```bash
kubectl create secret generic db-login --from-literal=password=practice123
kubectl create configmap db-first-start --from-file=1-schema.sql=schema.sql --from-file=2-seed.sql=seed.sql

cat k8s/manifests/db.yaml                # read it first
kubectl apply -f k8s/manifests/db.yaml
kubectl get pods -w                      # wait for db-0 to be 1/1 Running, then press Ctrl+C
```

Look inside it:

```bash
kubectl exec -it db-0 -- psql -U inventory -c 'SELECT count(*) FROM items'
```

## 5. Start the API

```bash
cat k8s/manifests/app.yaml
kubectl apply -f k8s/manifests/app.yaml
kubectl get pods                         # two app pods, because the file says replicas: 2
kubectl logs deployment/app              # what is it saying?
```

## 6. Start Nginx

```bash
cat k8s/manifests/web-settings.yaml k8s/manifests/web.yaml
kubectl apply -f k8s/manifests/web-settings.yaml -f k8s/manifests/web.yaml
kubectl get services                     # web is a NodePort: the way in from outside
```

Open http://localhost:8081. That's your app, on Kubernetes.

## 7. Add the nightly backup

```bash
cat k8s/manifests/backup.yaml
kubectl apply -f k8s/manifests/backup.yaml
kubectl get cronjobs
```

# Part 2: Use it

## 8. Kill it and watch it come back

```bash
kubectl get pods -w                      # terminal 1: watch
kubectl delete pod -l app=app            # terminal 2: delete both app pods
```

You asked for 2 copies, so Kubernetes makes 2 new ones.

## 9. Run more copies

```bash
kubectl scale deployment/app --replicas=3
kubectl get pods
kubectl scale deployment/app --replicas=2
```

## 10. Update the app, then undo it

Change something you can see, such as a heading in `frontend/src/App.jsx`. Then:

```bash
docker build --target web -t inventory-web:v2 .
kind load docker-image --name inventory inventory-web:v2
```

In `k8s/manifests/web.yaml`, change `inventory-web:v1` to `inventory-web:v2`, then:

```bash
kubectl apply -f k8s/manifests/web.yaml
kubectl rollout status deployment/web    # the old version answers until the new one is ready
```

Reload the page. To go back:

```bash
kubectl rollout undo deployment/web
```

It prints a warning, because the cluster now differs from your file. Change the file back to `v1` to match.

## 11. Fix a broken update

```bash
kubectl set image deployment/app api=inventory-app:does-not-exist
kubectl get pods                         # which pod is in trouble? Does the page still work? Why?
kubectl describe pod -l app=app          # find the reason under Events
kubectl rollout undo deployment/app      # fix it
```

## 12. Switch the database off

```bash
kubectl scale statefulset/db --replicas=0
kubectl get pods                         # after about 20 seconds: the app pods run, but are 0/1 ready
kubectl scale statefulset/db --replicas=1
```

The app pods are not restarted, because that would not fix the database. They only get no requests until `/health` works again.

## 13. Back up and restore

```bash
kubectl create job --from=cronjob/backup backup-now      # run tonight's backup now
kubectl logs -f job/backup-now
kubectl delete job backup-now
ls -t ~/inventory-app-backups/kubernetes
```

Delete an item on the page, then bring it back. This replaces all items with the ones in the newest backup:

```bash
file=$(ls -t ~/inventory-app-backups/kubernetes/items-*.sql | head -1)
kubectl exec -i db-0 -- psql -q -U inventory < "$file"
```

# When something is wrong

Ask these three, in this order:

```bash
kubectl get pods                         # which pod is not 1/1 Running?
kubectl describe pod NAME                # why can't it start? Read Events at the end
kubectl logs NAME                        # it started: what does it say?
```

# Off, on and remove

```bash
docker stop inventory-control-plane      # off; everything is kept
docker start inventory-control-plane     # on; ready in about a minute
kind delete cluster --name inventory     # remove it and its database; the backups stay
```

If Jenkins has deployed since you last did, the cluster runs Jenkins' version. Applying the files by hand puts back the version written in them.
