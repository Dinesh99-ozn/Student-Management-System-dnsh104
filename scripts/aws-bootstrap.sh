#!/usr/bin/env bash
set -euo pipefail

: "${AWS_DEFAULT_REGION:?Example: export AWS_DEFAULT_REGION=eu-west-2}"
: "${CODECOMMIT_REPO:?Example: export CODECOMMIT_REPO=student-management}"
: "${ECR_PREFIX:=student-management}"

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
ECR_REGISTRY="${ACCOUNT_ID}.dkr.ecr.${AWS_DEFAULT_REGION}.amazonaws.com"

aws codecommit create-repository   --repository-name "$CODECOMMIT_REPO"   --repository-description "Student Management System DevOps assignment"   --region "$AWS_DEFAULT_REGION" || true

for service in auth student academic frontend; do
  aws ecr describe-repositories --repository-names "${ECR_PREFIX}-${service}" --region "$AWS_DEFAULT_REGION" >/dev/null 2>&1 ||     aws ecr create-repository --repository-name "${ECR_PREFIX}-${service}" --region "$AWS_DEFAULT_REGION"
done

echo "CodeCommit repository: $CODECOMMIT_REPO"
echo "ECR registry: $ECR_REGISTRY"
echo "Next: create CodeBuild project 'student-management-build' with privileged Docker enabled, then create the Elastic Beanstalk application/environment."
