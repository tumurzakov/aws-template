output "role_arn" {
  description = "ARN of the developer IAM role"
  value       = aws_iam_role.developer.arn
}

output "role_name" {
  description = "Name of the developer IAM role"
  value       = aws_iam_role.developer.name
}

output "group_name" {
  description = "Name of the developer IAM group (if created)"
  value       = var.group_name != null ? aws_iam_group.developers[0].name : null
}

