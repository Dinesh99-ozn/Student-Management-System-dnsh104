# Local Jenkins (stage 1 of 3: local → GitHub → AWS)

This spins up a real Jenkins, fully auto-provisioned — no setup wizard,
no manual plugin clicking, no manual job creation — and runs a pipeline
against your **local repo** (no GitHub yet). It executes:

1. `Checkout` — git checkout from your local working copy
2. `Validate` — confirms `buildspec.yml`, `deploy/docker-compose.aws.yml`,
   `.ebextensions/01-platform.config` exist
3. `Run unit tests` — real `npm ci && npm test` for auth-service,
   student-service, academic-service, in parallel

It intentionally stops there via `Jenkinsfile.local`. The full
`Jenkinsfile` (CodeBuild/S3/EB stages) needs real AWS resources, which
is the next phase — once that's ready we point the job at `Jenkinsfile`
instead of `Jenkinsfile.local`.

## Prerequisites

- Docker + Docker Compose installed and running
- Ports 8080 and 50000 free
- This is a **git repo** already (the zip you got back has `git init`
  + an initial commit already done). If you re-clone or copy this
  elsewhere, just make sure `git log` shows at least one commit before
  running the script — Jenkins clones from this working copy like a
  normal git remote.

## Run it

```bash
cd student-management
./scripts/jenkins-local-up.sh
```

This will:

1. Build a custom Jenkins image (Node 20, npm, zip/unzip, curl, awscli
   baked in — everything the Jenkinsfile shells out to)
2. Start Jenkins, wait for it to come up
3. Wait for `init.groovy.d` to create the admin user (`admin`/`admin123`)
   and the `student-management-local` pipeline job
4. Trigger a build and stream the console log to your terminal
5. Print `SUCCESS` or `FAILURE` and exit with the matching status code

Jenkins UI: http://localhost:8080 (admin / admin123)

## Re-running after you change code

Just commit your changes locally (`git add -A && git commit -m ...`)
and re-run the script, or trigger a build from the Jenkins UI — it
reads whatever's currently committed in your working copy.

## Tearing down

```bash
./scripts/jenkins-local-down.sh          # stop, keep history
./scripts/jenkins-local-down.sh --wipe   # stop and wipe jenkins_home
```

## Troubleshooting

- **Script hangs on "still waiting..."** — check `docker compose logs -f`
  in `jenkins/`; first boot can take 30–60s while plugins install.
- **`npm ci` fails in a stage** — that's a real failure of your service
  code/lockfile, not a Jenkins problem; the console log will show which
  service and why.
- **Job doesn't appear** — check
  `docker exec sm-jenkins cat /var/jenkins_home/jenkins.log` for
  `init.groovy.d` errors (usually a plugin version mismatch).

## Next steps

Once this is green, we move to:
1. Push this repo to GitHub, repoint the Jenkins job's SCM at the
   GitHub URL instead of the local path.
2. Wire up the real AWS stages (CodeCommit/ECR/RDS/CodeBuild/EB) and
   switch the job from `Jenkinsfile.local` to `Jenkinsfile`.
