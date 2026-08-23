# Student Management System – Cloud-Native DevOps Design

## 1. Project overview

The application is a simple Student Management System implemented as a web application with a React frontend and three Node.js/Express microservices:

- **Auth Service** – authentication, JWT tokens and user roles.
- **Student Service** – student and teacher CRUD.
- **Academic Service** – attendance and grades.
- **Frontend** – React/Vite UI served by Nginx.
- **PostgreSQL** – persistent relational data store.

The solution is intentionally small so that the DevOps architecture can be demonstrated clearly.

## 2. Target architecture

```text
Developer
   |
   v
AWS CodeCommit (Git)
   |
   v
Jenkins CI/CD Controller
   |                            | start/poll               \ pipeline status
   v                           v
AWS CodeBuild  ----------->  Jenkins
   |
   +--> npm test (3 services)
   +--> frontend build
   +--> Docker build x4
   +--> push images
          |
          v
       Amazon ECR
          |
          v
Elastic Beanstalk (Docker / Docker Compose)
   |
   +--> Frontend/Nginx
   +--> Auth Service
   +--> Student Service
   +--> Academic Service
   |
   v
Amazon RDS PostgreSQL

Monitoring:
Elastic Beanstalk Enhanced Health + CloudWatch Logs/Alarms
```

AWS Elastic Beanstalk's current Docker platform supports Docker Compose and multi-container applications, making it suitable for this assignment. AWS documentation also distinguishes a single multi-container environment from separate Elastic Beanstalk environments for each service. This design uses one load-balanced environment for the small academic project while keeping the services as separate containers. 

## 3. CI/CD stages

### Stage 1 – Source control
The source repository is stored in AWS CodeCommit. Jenkins is configured as the CI/CD controller and obtains the repository through Jenkins SCM integration.

### Stage 2 – Validation
Jenkins checks that the required build and deployment files exist.

### Stage 3 – Automated testing
The three backend services run Jest/Supertest tests. The tests cover health endpoints, authentication, role-based authorization, CRUD behaviour, attendance and grades.

### Stage 4 – AWS CodeBuild
Jenkins starts the CodeBuild project. CodeBuild:
1. installs dependencies with `npm ci`;
2. runs all service tests;
3. builds the React frontend;
4. builds four Docker images;
5. pushes the images to Amazon ECR;
6. publishes deployment metadata.

AWS CodeBuild uses a `buildspec.yml` file for these phases and supports Docker image publishing to ECR.

### Stage 5 – Deployment
Jenkins deploys the Docker Compose application to Elastic Beanstalk. The environment is load balanced with at least two instances. This supports rolling/managed deployment behaviour and reduces service interruption.

### Stage 6 – Smoke testing
Jenkins obtains the Elastic Beanstalk environment hostname and checks the frontend `/health` endpoint. A failed smoke test causes the pipeline to enter the failure path.

### Stage 7 – Rollback
Before deployment, Jenkins records the currently running Elastic Beanstalk version. If deployment or smoke testing fails, Jenkins calls the Elastic Beanstalk `update-environment` API with the previous version label.

## 4. Multiple microservices

The pipeline handles four Docker images:

| Image | Responsibility |
|---|---|
| student-management-auth | Authentication |
| student-management-student | Student/teacher management |
| student-management-academic | Attendance/grades |
| student-management-frontend | Web UI and reverse proxy |

All backend services have independent Dockerfiles, package files and test suites.

## 5. Data storage

PostgreSQL is used by the services. For local development Docker Compose provides PostgreSQL. For AWS deployment, the recommended target is Amazon RDS PostgreSQL so that application containers remain stateless and database data is not tied to a container lifecycle.

## 6. Availability and minimal downtime

The production Elastic Beanstalk environment is configured as load balanced with a minimum of two instances. The application has health endpoints and container health checks. The deployment should therefore keep healthy instances serving traffic while the new version is rolled out.

A failed release is rolled back to the version recorded before deployment.

## 7. Security

- Passwords are stored as bcrypt hashes.
- JWT is used for authenticated requests.
- Production secrets must not be committed to Git.
- Database credentials and `JWT_SECRET` should be configured through Elastic Beanstalk environment properties or an approved secrets-management solution.
- AWS IAM should grant Jenkins/CodeBuild only the permissions required for CodeCommit, CodeBuild, ECR and Elastic Beanstalk operations.
- HTTPS should be enabled on the Elastic Beanstalk load balancer for the final demonstration environment.

## 8. Monitoring and logging

Node services use Morgan request logging and expose `/health` endpoints. Elastic Beanstalk enhanced health reporting and CloudWatch should be used for environment health, logs, HTTP errors and latency. Alarms should be configured for sustained unhealthy status, high 5xx rates and high latency.

## 9. Rollback procedure

1. Jenkins records the current Elastic Beanstalk version.
2. New images are built and pushed to ECR.
3. Elastic Beanstalk receives the new application version.
4. Smoke testing is performed.
5. If any deployment stage fails, Jenkins calls `update-environment` using the saved previous version.
6. The event log is retained for investigation.

## 10. Maintainability

The repository contains:
- `buildspec.yml` – CodeBuild CI/build definition.
- `Jenkinsfile` – orchestration pipeline.
- `deploy/docker-compose.aws.yml` – AWS container deployment definition.
- `.ebextensions/` – Elastic Beanstalk configuration.
- `scripts/` – bootstrap and rollback automation.
- `monitoring/` – monitoring/logging guidance.
- service-specific tests.

AWS CodeBuild expects a root `buildspec.yml` by default, which matches this structure.

## 11. Requirement mapping

| Assignment requirement | Implementation |
|---|---|
| Git/Jenkins/Docker/AWS tools | Git + CodeCommit + Jenkins + Docker + CodeBuild + ECR + Elastic Beanstalk |
| Multiple microservices | Auth, Student, Academic and Frontend containers |
| Automated testing | Jest + Supertest in Jenkins/CodeBuild |
| Minimal downtime | Load-balanced EB environment with multiple instances and health checks |
| Monitoring/logging | Morgan + EB enhanced health + CloudWatch |
| Rollback | Previous EB version captured and restored automatically |
| Documentation | This design, README, scripts and test report |

## 12. AWS implementation references

- AWS CodeBuild buildspec reference.
- AWS CodeBuild Docker/ECR sample.
- AWS Elastic Beanstalk Docker Compose quickstart.
- AWS Elastic Beanstalk supported Docker platforms.

These references should be included in the academic report as official technical references.
