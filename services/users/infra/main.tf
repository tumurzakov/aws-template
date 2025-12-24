terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
  }
}

# Get platform resources from environment
data "terraform_remote_state" "platform" {
  backend = "local" # Change to "s3" for remote state

  config = {
    path = "${path.module}/../../../infra/envs/dev/terraform.tfstate"
  }
}

locals {
  # Get project_name from remote state, fallback to variable if not available
  project_name = try(
    data.terraform_remote_state.platform.outputs.project_name,
    var.project_name != null ? var.project_name : "aws-project"
  )
}

# Lambda Layer for shared code (common across all services)
module "shared_layer" {
  source = "../../../infra/modules/lambda_layer"

  layer_name = "${local.project_name}-shared-${var.environment}"
  source_paths = [
    "${path.module}/../../../shared/python"
  ]

  tags = var.tags
}

# Lambda Layer for domain code (service-specific)
module "users_domain_layer" {
  source = "../../../infra/modules/lambda_layer"

  layer_name = "${local.project_name}-users-domain-${var.environment}"
  source_paths = [
    "${path.module}/../domain"
  ]

  tags = var.tags
}

# Create user Lambda
module "create_user_lambda" {
  source = "../../../infra/modules/lambda_python"

  function_name = "${local.project_name}-users-create-user-${var.environment}"
  project_name  = local.project_name
  handler       = "app.lambda_handler"
  runtime       = "python3.11"
  timeout       = 30
  memory_size   = 128

  source_path = "${path.module}/../lambdas/create_user"
  s3_bucket_name = data.terraform_remote_state.platform.outputs.lambda_code_bucket_name

  layers = [
    module.shared_layer.layer_arn,
    module.users_domain_layer.layer_arn
  ]

  environment_variables = {
    USERS_TABLE_NAME = data.terraform_remote_state.platform.outputs.users_table_name
    EVENT_BUS_NAME   = data.terraform_remote_state.platform.outputs.platform_bus_name
    EMAIL_INDEX_NAME = "${local.project_name}-email-index"
  }

  dynamodb_table_arns = [
    data.terraform_remote_state.platform.outputs.users_table_arn
  ]

  eventbridge_permissions = [
    {
      bus_name = data.terraform_remote_state.platform.outputs.platform_bus_name
      actions  = ["events:PutEvents"]
    }
  ]

  tags = var.tags
}

# Sync from CRM Lambda
module "sync_from_crm_lambda" {
  source = "../../../infra/modules/lambda_python"

  function_name = "${local.project_name}-users-sync-from-crm-${var.environment}"
  project_name  = local.project_name
  handler       = "app.lambda_handler"
  runtime       = "python3.11"
  timeout       = 300 # 5 minutes for batch sync
  memory_size   = 256

  source_path = "${path.module}/../lambdas/sync_from_crm"
  s3_bucket_name = data.terraform_remote_state.platform.outputs.lambda_code_bucket_name

  layers = [
    module.shared_layer.layer_arn,
    module.users_domain_layer.layer_arn
  ]

  environment_variables = {
    USERS_TABLE_NAME = data.terraform_remote_state.platform.outputs.users_table_name
    PROJECT_NAME     = local.project_name
  }

  dynamodb_table_arns = [
    data.terraform_remote_state.platform.outputs.users_table_arn
  ]

  # Allow SSM access for CRM API URL
  ssm_parameter_arns = [
    "arn:aws:ssm:${var.region}:*:parameter/app/${local.project_name}/crm/*"
  ]

  tags = var.tags
}

# EventBridge rule for scheduled sync
resource "aws_cloudwatch_event_rule" "sync_schedule" {
  name                = "${local.project_name}-users-sync-schedule-${var.environment}"
  description         = "Trigger user sync from CRM daily"
  schedule_expression = "cron(0 2 * * ? *)" # Daily at 2 AM UTC
}

resource "aws_cloudwatch_event_target" "sync_target" {
  rule      = aws_cloudwatch_event_rule.sync_schedule.name
  target_id = "${local.project_name}-users-sync-from-crm-target"
  arn       = module.sync_from_crm_lambda.function_arn
}

resource "aws_lambda_permission" "sync_eventbridge" {
  statement_id  = "${local.project_name}-users-sync-AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = module.sync_from_crm_lambda.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.sync_schedule.arn
}

# Get user Lambda
module "get_user_lambda" {
  source = "../../../infra/modules/lambda_python"

  function_name = "${local.project_name}-users-get-user-${var.environment}"
  project_name  = local.project_name
  handler       = "app.lambda_handler"
  runtime       = "python3.11"
  timeout       = 30
  memory_size   = 128

  source_path = "${path.module}/../lambdas/get_user"
  s3_bucket_name = data.terraform_remote_state.platform.outputs.lambda_code_bucket_name

  layers = [
    module.shared_layer.layer_arn,
    module.users_domain_layer.layer_arn
  ]

  environment_variables = {
    USERS_TABLE_NAME = data.terraform_remote_state.platform.outputs.users_table_name
    EMAIL_INDEX_NAME = "${local.project_name}-email-index"
  }

  dynamodb_table_arns = [
    data.terraform_remote_state.platform.outputs.users_table_arn
  ]

  tags = var.tags
}

# Update user Lambda
module "update_user_lambda" {
  source = "../../../infra/modules/lambda_python"

  function_name = "${local.project_name}-users-update-user-${var.environment}"
  project_name  = local.project_name
  handler       = "app.lambda_handler"
  runtime       = "python3.11"
  timeout       = 30
  memory_size   = 128

  source_path = "${path.module}/../lambdas/update_user"
  s3_bucket_name = data.terraform_remote_state.platform.outputs.lambda_code_bucket_name

  layers = [
    module.shared_layer.layer_arn,
    module.users_domain_layer.layer_arn
  ]

  environment_variables = {
    USERS_TABLE_NAME = data.terraform_remote_state.platform.outputs.users_table_name
    EVENT_BUS_NAME   = data.terraform_remote_state.platform.outputs.platform_bus_name
    EMAIL_INDEX_NAME = "${local.project_name}-email-index"
  }

  dynamodb_table_arns = [
    data.terraform_remote_state.platform.outputs.users_table_arn
  ]

  eventbridge_permissions = [
    {
      bus_name = data.terraform_remote_state.platform.outputs.platform_bus_name
      actions  = ["events:PutEvents"]
    }
  ]

  tags = var.tags
}

# Delete user Lambda
module "delete_user_lambda" {
  source = "../../../infra/modules/lambda_python"

  function_name = "${local.project_name}-users-delete-user-${var.environment}"
  project_name  = local.project_name
  handler       = "app.lambda_handler"
  runtime       = "python3.11"
  timeout       = 30
  memory_size   = 128

  source_path = "${path.module}/../lambdas/delete_user"
  s3_bucket_name = data.terraform_remote_state.platform.outputs.lambda_code_bucket_name

  layers = [
    module.shared_layer.layer_arn,
    module.users_domain_layer.layer_arn
  ]

  environment_variables = {
    USERS_TABLE_NAME = data.terraform_remote_state.platform.outputs.users_table_name
    EVENT_BUS_NAME   = data.terraform_remote_state.platform.outputs.platform_bus_name
  }

  dynamodb_table_arns = [
    data.terraform_remote_state.platform.outputs.users_table_arn
  ]

  eventbridge_permissions = [
    {
      bus_name = data.terraform_remote_state.platform.outputs.platform_bus_name
      actions  = ["events:PutEvents"]
    }
  ]

  tags = var.tags
}

# List users Lambda
module "list_users_lambda" {
  source = "../../../infra/modules/lambda_python"

  function_name = "${local.project_name}-users-list-users-${var.environment}"
  project_name  = local.project_name
  handler       = "app.lambda_handler"
  runtime       = "python3.11"
  timeout       = 30
  memory_size   = 128

  source_path = "${path.module}/../lambdas/list_users"
  s3_bucket_name = data.terraform_remote_state.platform.outputs.lambda_code_bucket_name

  layers = [
    module.shared_layer.layer_arn,
    module.users_domain_layer.layer_arn
  ]

  environment_variables = {
    USERS_TABLE_NAME = data.terraform_remote_state.platform.outputs.users_table_name
  }

  dynamodb_table_arns = [
    data.terraform_remote_state.platform.outputs.users_table_arn
  ]

  tags = var.tags
}

# API Authorizer Lambda
module "api_authorizer_lambda" {
  source = "../../../infra/modules/lambda_python"

  function_name = "${local.project_name}-users-api-authorizer-${var.environment}"
  project_name  = local.project_name
  handler       = "app.lambda_handler"
  runtime       = "python3.11"
  timeout       = 5
  memory_size   = 128

  source_path = "${path.module}/../lambdas/authorizer"
  s3_bucket_name = data.terraform_remote_state.platform.outputs.lambda_code_bucket_name

  layers = [
    module.shared_layer.layer_arn
  ]

  environment_variables = {
    PROJECT_NAME = local.project_name
  }

  # Allow SSM access for API keys
  ssm_parameter_arns = [
    "arn:aws:ssm:${var.region}:*:parameter/app/${local.project_name}/api/*"
  ]

  # No DLQ for authorizer (fail fast)
  create_dlq = false

  tags = var.tags
}

# API Gateway HTTP API
resource "aws_apigatewayv2_api" "users_api" {
  name          = "${local.project_name}-users-api-${var.environment}"
  protocol_type = "HTTP"
  description   = "HTTP API for users service"

  cors_configuration {
    allow_origins = ["*"]
    allow_methods = ["GET", "POST", "PUT", "DELETE", "OPTIONS"]
    allow_headers = ["*"]
    max_age       = 300
  }

  tags = var.tags
}

# Lambda Authorizer
resource "aws_apigatewayv2_authorizer" "lambda" {
  api_id           = aws_apigatewayv2_api.users_api.id
  authorizer_type  = "REQUEST"
  authorizer_uri   = module.api_authorizer_lambda.function_invoke_arn
  identity_sources = ["$request.header.Authorization"]
  name             = "${local.project_name}-users-lambda-authorizer"
  authorizer_payload_format_version = "2.0"
  enable_simple_responses = true
}

# Integration для create_user
resource "aws_apigatewayv2_integration" "create_user" {
  api_id           = aws_apigatewayv2_api.users_api.id
  integration_type = "AWS_PROXY"
  integration_uri  = module.create_user_lambda.function_invoke_arn
  integration_method = "POST"
  payload_format_version = "2.0"
}

# Route для POST /{project_name}/users
resource "aws_apigatewayv2_route" "create_user" {
  api_id    = aws_apigatewayv2_api.users_api.id
  route_key = "POST /${local.project_name}/users"
  target    = "integrations/${aws_apigatewayv2_integration.create_user.id}"
  authorizer_id = aws_apigatewayv2_authorizer.lambda.id
  authorization_type = "CUSTOM"
}

# Integration для get_user
resource "aws_apigatewayv2_integration" "get_user" {
  api_id           = aws_apigatewayv2_api.users_api.id
  integration_type = "AWS_PROXY"
  integration_uri  = module.get_user_lambda.function_invoke_arn
  integration_method = "POST"
  payload_format_version = "2.0"
}

# Route для GET /{project_name}/users/{user_id}
resource "aws_apigatewayv2_route" "get_user" {
  api_id    = aws_apigatewayv2_api.users_api.id
  route_key = "GET /${local.project_name}/users/{user_id}"
  target    = "integrations/${aws_apigatewayv2_integration.get_user.id}"
  authorizer_id = aws_apigatewayv2_authorizer.lambda.id
  authorization_type = "CUSTOM"
}

# Integration для update_user
resource "aws_apigatewayv2_integration" "update_user" {
  api_id           = aws_apigatewayv2_api.users_api.id
  integration_type = "AWS_PROXY"
  integration_uri  = module.update_user_lambda.function_invoke_arn
  integration_method = "POST"
  payload_format_version = "2.0"
}

# Route для PUT /{project_name}/users/{user_id}
resource "aws_apigatewayv2_route" "update_user" {
  api_id    = aws_apigatewayv2_api.users_api.id
  route_key = "PUT /${local.project_name}/users/{user_id}"
  target    = "integrations/${aws_apigatewayv2_integration.update_user.id}"
  authorizer_id = aws_apigatewayv2_authorizer.lambda.id
  authorization_type = "CUSTOM"
}

# Integration для delete_user
resource "aws_apigatewayv2_integration" "delete_user" {
  api_id           = aws_apigatewayv2_api.users_api.id
  integration_type = "AWS_PROXY"
  integration_uri  = module.delete_user_lambda.function_invoke_arn
  integration_method = "POST"
  payload_format_version = "2.0"
}

# Route для DELETE /{project_name}/users/{user_id}
resource "aws_apigatewayv2_route" "delete_user" {
  api_id    = aws_apigatewayv2_api.users_api.id
  route_key = "DELETE /${local.project_name}/users/{user_id}"
  target    = "integrations/${aws_apigatewayv2_integration.delete_user.id}"
  authorizer_id = aws_apigatewayv2_authorizer.lambda.id
  authorization_type = "CUSTOM"
}

# Integration для list_users
resource "aws_apigatewayv2_integration" "list_users" {
  api_id           = aws_apigatewayv2_api.users_api.id
  integration_type = "AWS_PROXY"
  integration_uri  = module.list_users_lambda.function_invoke_arn
  integration_method = "POST"
  payload_format_version = "2.0"
}

# Route для GET /{project_name}/users
resource "aws_apigatewayv2_route" "list_users" {
  api_id    = aws_apigatewayv2_api.users_api.id
  route_key = "GET /${local.project_name}/users"
  target    = "integrations/${aws_apigatewayv2_integration.list_users.id}"
  authorizer_id = aws_apigatewayv2_authorizer.lambda.id
  authorization_type = "CUSTOM"
}

# Stage для API Gateway
resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.users_api.id
  name        = "$default"
  auto_deploy = true

  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.api_gateway.arn
    format = jsonencode({
      requestId      = "$context.requestId"
      ip            = "$context.identity.sourceIp"
      requestTime   = "$context.requestTime"
      httpMethod    = "$context.httpMethod"
      routeKey      = "$context.routeKey"
      status        = "$context.status"
      protocol      = "$context.protocol"
      responseLength = "$context.responseLength"
    })
  }

  tags = var.tags
}

# CloudWatch Log Group для API Gateway
resource "aws_cloudwatch_log_group" "api_gateway" {
  name              = "/aws/apigateway/${local.project_name}-users-api-${var.environment}"
  retention_in_days = 7
  tags              = var.tags
}

# Permissions для Lambda функций (разрешить вызов из API Gateway)
resource "aws_lambda_permission" "create_user_api" {
  statement_id  = "${local.project_name}-users-create-AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = module.create_user_lambda.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.users_api.execution_arn}/*/*"
}

resource "aws_lambda_permission" "get_user_api" {
  statement_id  = "${local.project_name}-users-get-AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = module.get_user_lambda.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.users_api.execution_arn}/*/*"
}

resource "aws_lambda_permission" "update_user_api" {
  statement_id  = "${local.project_name}-users-update-AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = module.update_user_lambda.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.users_api.execution_arn}/*/*"
}

resource "aws_lambda_permission" "delete_user_api" {
  statement_id  = "${local.project_name}-users-delete-AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = module.delete_user_lambda.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.users_api.execution_arn}/*/*"
}

resource "aws_lambda_permission" "list_users_api" {
  statement_id  = "${local.project_name}-users-list-AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = module.list_users_lambda.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.users_api.execution_arn}/*/*"
}

# Permission for API Gateway to invoke authorizer
resource "aws_lambda_permission" "authorizer_api" {
  statement_id  = "${local.project_name}-users-authorizer-AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = module.api_authorizer_lambda.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.users_api.execution_arn}/authorizers/*"
}
