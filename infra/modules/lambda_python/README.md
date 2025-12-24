# Lambda Python Module

Terraform module for creating Python Lambda functions with best practices.

## Features

- Lambda function with Python runtime
- IAM role and policies
- Dead Letter Queue (SQS)
- CloudWatch log group with retention
- Alarms (errors, duration, throttles)
- Environment variables
- Lambda layers support
- VPC configuration (optional)
- EventBridge/SNS/SQS/API Gateway permissions

## Usage

```hcl
module "create_user_lambda" {
  source = "../../modules/lambda_python"

  function_name = "users-create-user"
  handler       = "app.lambda_handler"
  runtime       = "python3.11"
  
  source_path = "../../services/users/lambdas/create_user"
  
  environment_variables = {
    USERS_TABLE_NAME = aws_dynamodb_table.users.name
    EVENT_BUS_NAME   = aws_cloudwatch_event_bus.platform.name
  }
  
  layers = [aws_lambda_layer_version.shared_layer.arn]
  
  eventbridge_permissions = [
    {
      bus_name = aws_cloudwatch_event_bus.platform.name
      actions  = ["events:PutEvents"]
    }
  ]
}
```

## Free Tier Eligibility

- Lambda: 1M requests/month, 400,000 GB-seconds free
- CloudWatch Logs: 5 GB storage free
- SQS: 1M requests/month free

