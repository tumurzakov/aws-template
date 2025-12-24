# Development Environment

Infrastructure configuration for development environment.

## Resources

- EventBridge bus: Platform event bus for inter-service communication
- DynamoDB tables: Service-specific tables (users, etc.)

## Free Tier Eligibility

- DynamoDB: 25 GB storage, 25 read/write units free
- EventBridge: 1M custom events/month free
- Lambda: 1M requests/month, 400,000 GB-seconds free
- CloudWatch Logs: 5 GB storage free

## Deployment

```bash
cd infra/envs/dev
terraform init
terraform plan
terraform apply
```

## Cleanup

⚠️ **Important**: Always destroy resources when not in use to avoid costs:

```bash
terraform destroy
```

