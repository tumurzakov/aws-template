# ElastiCache Redis Module

⚠️ **COST WARNING**: ElastiCache is NOT free-tier eligible. This module is provided for reference but should only be used with explicit approval.

For free-tier alternatives, consider:
- DynamoDB with TTL for caching
- LocalStack for local development
- In-memory caching within Lambda (for small datasets)

## Cost Notes

ElastiCache is a paid service with no free tier. Minimum costs:
- cache.t3.micro: ~$15/month
- Data transfer: additional charges

