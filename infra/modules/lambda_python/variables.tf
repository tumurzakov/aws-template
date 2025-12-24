variable "function_name" {
  description = "Name of the Lambda function"
  type        = string
}

variable "project_name" {
  description = "Project name for S3 path isolation (optional, extracted from function_name if not provided)"
  type        = string
  default     = ""
}

variable "handler" {
  description = "Lambda handler (e.g., app.lambda_handler)"
  type        = string
}

variable "runtime" {
  description = "Python runtime version"
  type        = string
  default     = "python3.11"
}

variable "source_path" {
  description = "Path to Lambda source code directory"
  type        = string
}

variable "timeout" {
  description = "Lambda timeout in seconds"
  type        = number
  default     = 30
}

variable "memory_size" {
  description = "Lambda memory size in MB"
  type        = number
  default     = 128
}

variable "environment_variables" {
  description = "Environment variables for Lambda"
  type        = map(string)
  default     = {}
}

variable "layers" {
  description = "List of Lambda layer ARNs"
  type        = list(string)
  default     = []
}

variable "vpc_config" {
  description = "VPC configuration (subnet_ids, security_group_ids)"
  type = object({
    subnet_ids         = list(string)
    security_group_ids = list(string)
  })
  default = null
}

variable "dead_letter_queue_arn" {
  description = "ARN of SQS queue for dead letter queue (optional)"
  type        = string
  default     = null
}

variable "create_dlq" {
  description = "Whether to create a DLQ for this Lambda"
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days"
  type        = number
  default     = 7
}

variable "enable_alarms" {
  description = "Whether to create CloudWatch alarms"
  type        = bool
  default     = true
}

variable "eventbridge_permissions" {
  description = "List of EventBridge permissions (bus_name, actions)"
  type = list(object({
    bus_name = string
    actions  = list(string)
  }))
  default = []
}

variable "dynamodb_table_arns" {
  description = "List of DynamoDB table ARNs for permissions"
  type        = list(string)
  default     = []
}

variable "s3_bucket_arns" {
  description = "List of S3 bucket ARNs for permissions"
  type        = list(string)
  default     = []
}

variable "secrets_manager_arns" {
  description = "List of Secrets Manager secret ARNs for permissions"
  type        = list(string)
  default     = []
}

variable "ssm_parameter_arns" {
  description = "List of SSM parameter ARNs for permissions"
  type        = list(string)
  default     = []
}

variable "s3_bucket_name" {
  description = "S3 bucket name for storing Lambda code (optional, uses filename if not provided)"
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}

