#!/usr/bin/env bash
# Stops and removes the local Jenkins container. Pass --wipe to also
# delete the jenkins_home volume (admin user, job, build history).
set -euo pipefail
cd "$(dirname "$0")/../jenkins"

docker compose down

if [[ "${1:-}" == "--wipe" ]]; then
  docker volume rm jenkins_jenkins_home 2>/dev/null || true
  echo "jenkins_home volume wiped."
fi
