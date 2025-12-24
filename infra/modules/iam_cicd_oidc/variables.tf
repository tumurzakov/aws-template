variable "role_name" {
  description = "Name of the IAM role for CI/CD"
  type        = string
}

variable "oidc_provider_url" {
  description = "URL of the OIDC provider (e.g., https://token.actions.githubusercontent.com)"
  type        = string
}

variable "oidc_audience" {
  description = "Audience for OIDC tokens (usually sts.amazonaws.com)"
  type        = string
  default     = "sts.amazonaws.com"
}

variable "github_repositories" {
  description = "List of GitHub repositories that can assume this role (format: owner/repo:ref)"
  type        = list(string)
  default     = []
}

variable "gitlab_projects" {
  description = "List of GitLab project paths that can assume this role"
  type        = list(string)
  default     = []
}

variable "terraform_state_bucket" {
  description = "S3 bucket for Terraform state"
  type        = string
  default     = null
}

variable "terraform_state_dynamodb" {
  description = "DynamoDB table for Terraform state lock"
  type        = string
  default     = null
}

variable "allowed_regions" {
  description = "List of AWS regions where CI/CD can deploy"
  type        = list(string)
  default     = ["eu-central-1"]
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}

