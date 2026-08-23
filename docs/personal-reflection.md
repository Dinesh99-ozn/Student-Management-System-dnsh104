# Personal Reflection

My role in the group project focused on the practical development and DevOps preparation of the Student Management System. I contributed to the implementation of the application as a microservices-based system and worked on preparing the project for automated testing, containerisation and continuous delivery.

A major part of my learning was understanding how an ordinary web application can be divided into independent services. The project uses separate authentication, student-management and academic services, which helped me understand service boundaries, REST APIs, JWT-based authentication and communication between application components. I also gained practical experience with Docker and Docker Compose, particularly the importance of defining repeatable environments rather than relying only on software installed directly on a development computer.

I also learned how automated testing fits into a DevOps workflow. The project uses Jest and Supertest to test health endpoints, authentication, authorization and core CRUD operations. Running these tests before deployment provides an early quality gate and reduces the risk of deploying a broken service.

The DevOps part of the project improved my understanding of CI/CD. I learned that source control, automated testing, Docker image creation, image storage, deployment, health checking and rollback are connected stages rather than separate tasks. Working with Jenkins and AWS services helped me understand how a pipeline can automate repetitive deployment work and provide evidence of each stage.

One important lesson was the difference between a local Docker environment and a cloud production environment. Locally, PostgreSQL can run as a Docker container, but a cloud deployment benefits from separating persistent data from application containers. This led me to plan Amazon RDS PostgreSQL for the AWS environment and Amazon ECR for container images.

I also learned that deployment success cannot be judged only by whether a deployment command finishes. Health checks, monitoring and rollback are important because a new release can technically deploy while still producing an unhealthy application. The rollback stage therefore gives the team a recovery mechanism when a release fails.

Overall, this project improved my practical knowledge of microservices, Docker, automated testing, Jenkins and AWS deployment. It also showed me the importance of documentation and reproducibility in DevOps. In future projects, I would improve the solution further by introducing stronger secrets management, HTTPS from the start, more comprehensive integration tests and infrastructure-as-code for the AWS environment.
