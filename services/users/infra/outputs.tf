output "create_user_lambda_arn" {
  description = "ARN of create_user Lambda function"
  value       = module.create_user_lambda.function_arn
}

output "get_user_lambda_arn" {
  description = "ARN of get_user Lambda function"
  value       = module.get_user_lambda.function_arn
}

output "update_user_lambda_arn" {
  description = "ARN of update_user Lambda function"
  value       = module.update_user_lambda.function_arn
}

output "delete_user_lambda_arn" {
  description = "ARN of delete_user Lambda function"
  value       = module.delete_user_lambda.function_arn
}

output "list_users_lambda_arn" {
  description = "ARN of list_users Lambda function"
  value       = module.list_users_lambda.function_arn
}

output "sync_from_crm_lambda_arn" {
  description = "ARN of sync_from_crm Lambda function"
  value       = module.sync_from_crm_lambda.function_arn
}

output "api_gateway_url" {
  description = "API Gateway endpoint URL (HTTP API doesn't need stage in path)"
  value       = aws_apigatewayv2_api.users_api.api_endpoint
}

output "api_gateway_id" {
  description = "API Gateway ID"
  value       = aws_apigatewayv2_api.users_api.id
}

