# Student Management System – Test Report

## 1. Test objective

The purpose of testing is to demonstrate that the microservices can be validated automatically before deployment and that the core application endpoints behave as expected.

## 2. Test environment

- Node.js application services
- Jest test runner
- Supertest HTTP testing
- PostgreSQL database mocked during unit/API tests
- Three backend microservices
- Test execution command: `npm test -- --runInBand`

## 3. Automated test results

| Service | Test suites | Tests | Result |
|---|---:|---:|---|
| Auth Service | 1 | 5 | PASS |
| Student Service | 1 | 13 | PASS |
| Academic Service | 1 | 10 | PASS |
| **Total** | **3** | **28** | **PASS** |

### Auth Service
Verified:
- `/health` returns HTTP 200.
- Missing login fields are rejected.
- Unknown users are rejected.
- Incorrect passwords are rejected.
- Correct credentials return a JWT and user role.

### Student Service
Verified:
- `/health` returns HTTP 200.
- Unauthenticated requests are rejected.
- Role-based authorization works.
- Admin and teacher listing works.
- Students can access their own profile but not another student's profile.
- Missing student returns 404.
- Admin can create a student.
- Non-admin users cannot create/delete students.
- Admin deletion returns 204.

### Academic Service
Verified:
- `/health` returns HTTP 200.
- Students cannot view another student's attendance.
- Students can view their own attendance.
- Students cannot mark attendance.
- Invalid attendance status is rejected.
- Teachers can mark attendance.
- Students can view their own grades.
- Missing grade fields are rejected.
- Teachers can create grades.
- Admin can list grades.

## 4. CI/CD acceptance tests

The following should be recorded from the Jenkins run used for final submission:

| Check | Expected | Evidence |
|---|---|---|
| CodeCommit checkout | Source checked out successfully | Jenkins console screenshot |
| Unit tests | 28/28 passing | Jenkins test/build log |
| CodeBuild | SUCCEEDED | CodeBuild build ID/screenshot |
| ECR push | Four images available | ECR screenshot |
| Elastic Beanstalk deployment | Environment Green | EB screenshot |
| Frontend health | HTTP 200 | Jenkins smoke-test log |
| Rollback | Previous version restored after simulated failure | Jenkins/EB event screenshot |
| Logs | Application/platform logs visible | CloudWatch/EB logs screenshot |

## 5. Result

The automated service test suites passed with **28/28 tests successful**. This provides evidence that the current application logic is suitable for the CI stage.

The AWS deployment stages should be demonstrated using the supplied Jenkinsfile and AWS configuration. The final submission should attach screenshots of the successful Jenkins run, CodeBuild run, ECR repositories, Elastic Beanstalk environment health and rollback test.

## 6. Limitations of this local verification

Docker was not available in the verification environment used to prepare this report, so Docker image builds and the actual AWS deployment were not executed here. The backend Jest/Supertest suites were executed successfully from the supplied project files.

This distinction should be preserved in the final academic submission: only claim AWS deployment/rollback as completed after the corresponding Jenkins/AWS screenshots and logs have been collected.
