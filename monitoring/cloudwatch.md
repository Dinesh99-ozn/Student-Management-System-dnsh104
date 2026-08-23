# Monitoring and logging

Elastic Beanstalk should use enhanced health reporting and a load-balanced environment with at least two instances.

Monitor:
- Environment health: Green/Yellow/Red.
- HTTP 5xx count and latency.
- EC2 CPU and memory where available.
- Container/service health endpoints.
- Application logs from Nginx and Node.js services.

Recommended alarms:
1. Environment health changes from Green.
2. HTTP 5xx increases above the agreed threshold.
3. Request latency exceeds the agreed threshold.
4. EC2 CPU remains above 80% for 5 minutes.

For investigation:
- Use Elastic Beanstalk **Logs > Request Logs** or **Full Logs**.
- Use CloudWatch Logs for application/platform logs.
- Check `docker compose ps` and container logs on an instance only when direct instance access is required.

The application already uses Morgan request logging and exposes `/health` endpoints for the three backend services.
