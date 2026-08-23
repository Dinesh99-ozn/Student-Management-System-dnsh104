#!/usr/bin/env bash
# Brings up a local Jenkins, auto-provisioned (no setup wizard, admin
# user + plugins + pipeline job created automatically), triggers the
# "student-management-local" job, and streams the result.
#
# Run from the repo root: ./scripts/jenkins-local-up.sh
set -euo pipefail

JENKINS_URL="http://localhost:8080"
JOB_NAME="student-management-local"
USER="admin"
PASS="admin123"

cd "$(dirname "$0")/../jenkins"

echo "==> Building Jenkins image (Node, npm, zip, curl, awscli baked in)..."
docker compose build

echo "==> Starting Jenkins..."
docker compose up -d

echo "==> Waiting for Jenkins to come up..."
until curl -s -o /dev/null -u "$USER:$PASS" "$JENKINS_URL/api/json"; do
  sleep 3
  echo "    still waiting..."
done
echo "Jenkins is up at $JENKINS_URL (login: $USER / $PASS)"

echo "==> Waiting for the '$JOB_NAME' job to be provisioned by init.groovy.d..."
for i in $(seq 1 30); do
  if curl -s -u "$USER:$PASS" -o /dev/null -w "%{http_code}" \
       "$JENKINS_URL/job/$JOB_NAME/api/json" | grep -q "200"; then
    break
  fi
  sleep 2
done

echo "==> Fetching CSRF crumb..."
CRUMB=$(curl -s -u "$USER:$PASS" \
  "$JENKINS_URL/crumbIssuer/api/xml?xpath=concat(//crumbRequestField,\":\",//crumb)")

echo "==> Triggering build..."
curl -s -u "$USER:$PASS" -H "$CRUMB" -X POST "$JENKINS_URL/job/$JOB_NAME/build" -o /dev/null

echo "==> Waiting for build to start..."
sleep 5
BUILD_NUM=""
for i in $(seq 1 15); do
  BUILD_NUM=$(curl -s -u "$USER:$PASS" "$JENKINS_URL/job/$JOB_NAME/lastBuild/buildNumber" || true)
  if [[ -n "$BUILD_NUM" ]]; then break; fi
  sleep 2
done

if [[ -z "$BUILD_NUM" ]]; then
  echo "Could not detect a build number — open $JENKINS_URL/job/$JOB_NAME to check manually."
  exit 1
fi

echo "==> Build #$BUILD_NUM started. Streaming console output:"
echo "-----------------------------------------------------------"

# Poll until the build finishes, tailing progressive console output.
START=0
while true; do
  OUT=$(curl -s -u "$USER:$PASS" \
    "$JENKINS_URL/job/$JOB_NAME/$BUILD_NUM/logText/progressiveText?start=$START")
  HEADER=$(curl -s -I -u "$USER:$PASS" \
    "$JENKINS_URL/job/$JOB_NAME/$BUILD_NUM/logText/progressiveText?start=$START")
  echo -n "$OUT"
  NEW_START=$(echo "$HEADER" | grep -i "X-Text-Size" | tr -d '\r' | awk '{print $2}')
  MORE=$(echo "$HEADER" | grep -i "X-More-Data" | tr -d '\r' | awk '{print $2}')
  [[ -n "$NEW_START" ]] && START=$NEW_START
  if [[ "$MORE" != "true" ]]; then
    break
  fi
  sleep 2
done

echo "-----------------------------------------------------------"
RESULT=$(curl -s -u "$USER:$PASS" "$JENKINS_URL/job/$JOB_NAME/$BUILD_NUM/api/json" \
  | python3 -c "import sys,json; print(json.load(sys.stdin)['result'])")

echo "==> Build #$BUILD_NUM result: $RESULT"

if [[ "$RESULT" == "SUCCESS" ]]; then
  echo "Pipeline is green. View it at: $JENKINS_URL/job/$JOB_NAME/$BUILD_NUM/"
  exit 0
else
  echo "Pipeline did not succeed. View it at: $JENKINS_URL/job/$JOB_NAME/$BUILD_NUM/"
  exit 1
fi
