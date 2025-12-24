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

provider "aws" {
  region = var.region
}

# EventBridge bus for platform events
module "platform_bus" {
  source = "../../modules/eventbridge_bus"

  bus_name = "${var.project_name}-platform-bus"
  tags     = var.tags
}

# Users DynamoDB table
module "users_table" {
  source = "../../modules/dynamodb_table"

  table_name = "${var.project_name}-users-${var.environment}"
  hash_key   = "user_id"
  hash_key_type = "S"

  # GSI for email lookup
  global_secondary_indexes = [
    {
      name            = "${var.project_name}-email-index"
      hash_key        = "email"
      hash_key_type   = "S"
      range_key       = null
      range_key_type  = null
      projection_type = "ALL"
      read_capacity   = null
      write_capacity  = null
    }
  ]

  billing_mode = "PAY_PER_REQUEST" # Free tier: 25 GB storage, 25 read/write units
  tags         = var.tags
}

# S3 bucket for Lambda code storage
module "lambda_code_bucket" {
  source = "../../modules/s3_bucket"

  bucket_name = "${var.project_name}-lambda-code-${var.environment}"

  # Lifecycle rule: delete old versions after 30 days
  lifecycle_rules = [
    {
      id             = "delete-old-versions"
      status         = "Enabled"
      expiration_days = 30
    }
  ]

  tags = var.tags
}

# IAM role for developers (optional - for local development)
module "developer_access" {
  source = "../../modules/iam_developer_access"

  role_name = "${var.project_name}-developer-${var.environment}"
  
  # Allow developers from same account to assume role
  # For AWS SSO, specify allowed_principals with SSO role ARNs
  allowed_principals = []
  
  allowed_regions = [var.region]
  
  tags = var.tags
}

# IAM role for CI/CD via GitHub Actions (optional)
# Uncomment and configure if using GitHub Actions
# module "github_actions_cicd" {
#   source = "../../modules/iam_cicd_oidc"
#
#   role_name = "${var.project_name}-github-actions-${var.environment}"
#   oidc_provider_url = "https://token.actions.githubusercontent.com"
#   oidc_audience = "sts.amazonaws.com"
#
#   github_repositories = [
#     "your-github-org/your-repo:*"  # All branches
#   ]
#
#   allowed_regions = [var.region]
#   tags = var.tags
# }

# Outputs for use by service-specific infrastructure
output "platform_bus_name" {
  value = module.platform_bus.bus_name
}

output "platform_bus_arn" {
  value = module.platform_bus.bus_arn
}

output "users_table_name" {
  value = module.users_table.table_name
}

output "users_table_arn" {
  value = module.users_table.table_arn
}

output "developer_role_arn" {
  description = "ARN of the developer IAM role (for assume role)"
  value       = module.developer_access.role_arn
}

output "lambda_code_bucket_name" {
  description = "Name of S3 bucket for Lambda code"
  value       = module.lambda_code_bucket.bucket_name
}

output "lambda_code_bucket_arn" {
  description = "ARN of S3 bucket for Lambda code"
  value       = module.lambda_code_bucket.bucket_arn
}

output "project_name" {
  description = "Project name for resource naming"
  value       = var.project_name
}

