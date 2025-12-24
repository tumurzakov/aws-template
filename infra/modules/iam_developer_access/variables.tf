variable "role_name" {
  description = "Name of the IAM role for developers"
  type        = string
}

variable "group_name" {
  description = "Name of the IAM group for developers"
  type        = string
  default     = null
}

variable "allowed_principals" {
  description = "List of ARNs or identifiers that can assume this role (e.g., AWS SSO, other roles)"
  type        = list(string)
  default     = []
}

variable "terraform_state_bucket" {
  description = "S3 bucket for Terraform state (for read-only access)"
  type        = string
  default     = null
}

variable "terraform_state_dynamodb" {
  description = "DynamoDB table for Terraform state lock (for read-only access)"
  type        = string
  default     = null
}

variable "allowed_regions" {
  description = "List of AWS regions where developers can work"
  type        = list(string)
  default     = ["eu-central-1"]
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}

