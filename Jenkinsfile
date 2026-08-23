pipeline {
    agent any

    environment {
        AWS_DEFAULT_REGION = 'eu-west-2'
        CODEBUILD_PROJECT  = 'student-management-build'
        EB_APPLICATION      = 'student-management'
        EB_ENVIRONMENT      = 'student-management-prod'
        ECR_REPOSITORY_PREFIX = 'student-management'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Validate') {
            steps {
                sh 'test -f buildspec.yml'
                sh 'test -f deploy/docker-compose.aws.yml'
                sh 'test -f .ebextensions/01-platform.config'
            }
        }

        stage('Run unit tests') {
            parallel {
                stage('Auth') {
                    steps { sh 'cd services/auth-service && npm ci && npm test -- --runInBand' }
                }
                stage('Student') {
                    steps { sh 'cd services/student-service && npm ci && npm test -- --runInBand' }
                }
                stage('Academic') {
                    steps { sh 'cd services/academic-service && npm ci && npm test -- --runInBand' }
                }
            }
        }

        stage('Determine image tag') {
            steps {
                sh '''
                    IMAGE_TAG=$(echo "$GIT_COMMIT" | cut -c1-12)
                    echo "$IMAGE_TAG" > image-tag.txt
                    echo "Resolved IMAGE_TAG=$IMAGE_TAG"
                '''
            }
        }

        stage('CodeBuild - build, test and push images') {
            steps {
                sh '''
                    BUILD_ID=$(aws codebuild start-build \
                      --project-name "$CODEBUILD_PROJECT" \
                      --source-version "$GIT_COMMIT" \
                      --region "$AWS_DEFAULT_REGION" \
                      --query 'build.id' --output text)

                    echo "Started CodeBuild: $BUILD_ID"

                    while true; do
                      STATUS=$(aws codebuild batch-get-builds \
                        --ids "$BUILD_ID" \
                        --region "$AWS_DEFAULT_REGION" \
                        --query 'builds[0].buildStatus' --output text)
                      echo "CodeBuild status: $STATUS"
                      case "$STATUS" in
                        SUCCEEDED) break ;;
                        FAILED|FAULT|STOPPED|TIMED_OUT) exit 1 ;;
                        *) sleep 10 ;;
                      esac
                    done
                '''
            }
        }

        stage('Capture current EB state') {
            steps {
                sh '''
                    aws elasticbeanstalk describe-environments \
                      --application-name "$EB_APPLICATION" \
                      --environment-names "$EB_ENVIRONMENT" \
                      --region "$AWS_DEFAULT_REGION" \
                      --query 'Environments[0].VersionLabel' \
                      --output text > previous-version.txt
                    echo "Previous version: $(cat previous-version.txt)"

                    aws elasticbeanstalk describe-configuration-settings \
                      --application-name "$EB_APPLICATION" \
                      --environment-name "$EB_ENVIRONMENT" \
                      --region "$AWS_DEFAULT_REGION" \
                      --query "ConfigurationSettings[0].OptionSettings[?OptionName=='IMAGE_TAG'].Value | [0]" \
                      --output text > previous-image-tag.txt
                    echo "Previous IMAGE_TAG: $(cat previous-image-tag.txt)"
                '''
                archiveArtifacts artifacts: 'previous-version.txt,previous-image-tag.txt', fingerprint: true
            }
        }

        stage('Build Elastic Beanstalk bundle') {
            // Must run on the Jenkins Linux agent (zip, bash, aws cli).
            steps {
                sh '''
                    rm -rf eb-bundle eb-bundle.zip
                    mkdir -p eb-bundle
                    cp deploy/docker-compose.aws.yml eb-bundle/docker-compose.yml
                    cp -r .ebextensions eb-bundle/.ebextensions
                    cd eb-bundle
                    zip -r ../eb-bundle.zip . -x '*.DS_Store'
                    cd ..
                    echo "Bundle contents:"
                    unzip -l eb-bundle.zip
                '''
            }
        }

        stage('Upload bundle and create application version') {
            steps {
                sh '''
                    IMAGE_TAG=$(cat image-tag.txt)
                    AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
                    EB_S3_BUCKET="elasticbeanstalk-${AWS_DEFAULT_REGION}-${AWS_ACCOUNT_ID}"
                    S3_KEY="student-management/${IMAGE_TAG}.zip"

                    aws s3 cp eb-bundle.zip "s3://${EB_S3_BUCKET}/${S3_KEY}" --region "$AWS_DEFAULT_REGION"

                    aws elasticbeanstalk create-application-version \
                      --application-name "$EB_APPLICATION" \
                      --version-label "$IMAGE_TAG" \
                      --source-bundle S3Bucket="$EB_S3_BUCKET",S3Key="$S3_KEY" \
                      --region "$AWS_DEFAULT_REGION"
                '''
            }
        }

        stage('Deploy to Elastic Beanstalk') {
            steps {
                sh '''
                    IMAGE_TAG=$(cat image-tag.txt)
                    AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
                    ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_DEFAULT_REGION}.amazonaws.com"

                    aws elasticbeanstalk update-environment \
                      --application-name "$EB_APPLICATION" \
                      --environment-name "$EB_ENVIRONMENT" \
                      --version-label "$IMAGE_TAG" \
                      --option-settings \
                        Namespace=aws:elasticbeanstalk:application:environment,OptionName=IMAGE_TAG,Value="$IMAGE_TAG" \
                        Namespace=aws:elasticbeanstalk:application:environment,OptionName=ECR_REGISTRY,Value="$ECR_REGISTRY" \
                        Namespace=aws:elasticbeanstalk:application:environment,OptionName=ECR_REPOSITORY_PREFIX,Value="$ECR_REPOSITORY_PREFIX" \
                      --region "$AWS_DEFAULT_REGION"

                    aws elasticbeanstalk wait environment-updated \
                      --application-name "$EB_APPLICATION" \
                      --environment-names "$EB_ENVIRONMENT" \
                      --region "$AWS_DEFAULT_REGION"
                '''
            }
        }

        stage('Smoke test') {
            steps {
                sh '''
                    URL=$(aws elasticbeanstalk describe-environments \
                      --application-name "$EB_APPLICATION" \
                      --environment-names "$EB_ENVIRONMENT" \
                      --region "$AWS_DEFAULT_REGION" \
                      --query 'Environments[0].CNAME' --output text)

                    curl --fail --retry 10 --retry-delay 5 "http://$URL/health"
                '''
            }
        }
    }

    post {
        always {
            sh '''
              aws elasticbeanstalk describe-events \
                --application-name "$EB_APPLICATION" \
                --environment-name "$EB_ENVIRONMENT" \
                --region "$AWS_DEFAULT_REGION" \
                --max-items 20 || true
            '''
        }
        failure {
            sh '''
              if [ -s previous-version.txt ]; then
                PREVIOUS_VERSION=$(cat previous-version.txt)
                PREVIOUS_IMAGE_TAG=$(cat previous-image-tag.txt 2>/dev/null || echo "")
                if [ "$PREVIOUS_VERSION" != "None" ] && [ -n "$PREVIOUS_VERSION" ]; then
                  echo "Rolling back Elastic Beanstalk to $PREVIOUS_VERSION (IMAGE_TAG=$PREVIOUS_IMAGE_TAG)"
                  if [ -n "$PREVIOUS_IMAGE_TAG" ] && [ "$PREVIOUS_IMAGE_TAG" != "None" ]; then
                    aws elasticbeanstalk update-environment \
                      --application-name "$EB_APPLICATION" \
                      --environment-name "$EB_ENVIRONMENT" \
                      --version-label "$PREVIOUS_VERSION" \
                      --option-settings Namespace=aws:elasticbeanstalk:application:environment,OptionName=IMAGE_TAG,Value="$PREVIOUS_IMAGE_TAG" \
                      --region "$AWS_DEFAULT_REGION"
                  else
                    aws elasticbeanstalk update-environment \
                      --application-name "$EB_APPLICATION" \
                      --environment-name "$EB_ENVIRONMENT" \
                      --version-label "$PREVIOUS_VERSION" \
                      --region "$AWS_DEFAULT_REGION"
                  fi
                  aws elasticbeanstalk wait environment-updated \
                    --application-name "$EB_APPLICATION" \
                    --environment-names "$EB_ENVIRONMENT" \
                    --region "$AWS_DEFAULT_REGION" || true
                fi
              fi
            '''
        }
    }
}