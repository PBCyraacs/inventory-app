# Learn Jenkins with this app

Jenkins looks for new commits on GitHub's `main` every 3 minutes. It checks each one, and deploys it to Kubernetes only if every check passes.

Start it with `jenkins/up.sh` (the cluster must be on). Open http://localhost:8090 and log in as `admin`. See the password with:

```bash
grep PASSWORD jenkins/.env
```

## The words

- **Pipeline**: the list of steps, in the `Jenkinsfile`.
- **Stage**: one step. If it fails, the ones after it are skipped.
- **Build**: one run of the pipeline. Green is good, red failed.

`jenkins/jenkins.yaml` holds Jenkins' own settings, and `tests/run.sh` holds the checks.

## 1. Run a build

Open **inventory-app**, then **Build with Parameters**, then **Build**. Click the build's number and look at **Console Output**.

## 2. Break it on purpose

1. Run it again with **BREAK_ME** ticked. The build turns red.
2. Find the reason in **Console Output**. Search for `FAILED`.
3. Check that http://localhost:8081 still works. The broken build was never deployed.
4. Run it again without the tick. It is green.

## 3. Let Jenkins catch a real mistake

In `main.py`, change `price: float = Field(ge=0,` to `price: float = Field(ge=-100,`. Before pushing it, run the same check Jenkins runs:

```bash
tests/run.sh rules              # fails: a negative price is now allowed
```

Then put it back. For the full experience, commit and push the mistake, wait up to 3 minutes for the red build, then push the fix.

## 4. Deploy by pushing

1. Change some text on the page, commit it and push it to `main`.
2. Wait up to 3 minutes. A build starts by itself.
3. When it is green, reload http://localhost:8081.

## 5. Add your own checkpoint

Add a test to `tests/test_checkpoint2_database.py`, such as "asking for an item that doesn't exist gives 404". Run `tests/run.sh database`, then push it.

## Off and remove

```bash
docker compose -f jenkins/compose.yml stop       # off; builds are kept
docker compose -f jenkins/compose.yml down -v    # remove it and its builds
```

## Keep it safe

Jenkins can control the laptop's Docker, which is close to full control of the laptop. It listens on this computer only. Never open port 8090 to others, and never let it build other people's pull requests.
