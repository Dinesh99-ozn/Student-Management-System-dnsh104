#!/usr/bin/env bash
set -euo pipefail

: "${AWS_DEFAULT_REGION:?Set AWS_DEFAULT_REGION}"
: "${EB_APPLICATION:?Set EB_APPLICATION}"
: "${EB_ENVIRONMENT:?Set EB_ENVIRONMENT}"
: "${PREVIOUS_VERSION:?Set PREVIOUS_VERSION}"

aws elasticbeanstalk update-environment   --application-name "$EB_APPLICATION"   --environment-name "$EB_ENVIRONMENT"   --version-label "$PREVIOUS_VERSION"   --region "$AWS_DEFAULT_REGION"

echo "Rollback requested to version: $PREVIOUS_VERSION"
