# VPC Module

⚠️ **COST WARNING**: VPC itself is free, but NAT Gateway and VPC endpoints are PAID services.

## Free Tier Considerations

- VPC: Free
- NAT Gateway: ~$32/month + data transfer (NOT free)
- VPC Endpoints: ~$7/month per endpoint + data transfer (NOT free)

## Recommendations

- Use Lambda without VPC when possible (free)
- Use Systems Manager (SSM) Session Manager for access (free)
- Avoid NAT Gateway unless explicitly approved
- Use IPv6 when possible to avoid Elastic IP costs

