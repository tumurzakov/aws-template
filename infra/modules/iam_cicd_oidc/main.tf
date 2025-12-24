terraform {
  required_version = ">= 1.0"
}

data "aws_caller_identity" "current" {}

# OIDC provider for CI/CD
resource "aws_iam_openid_connect_provider" "cicd" {
  url = var.oidc_provider_url

  client_id_list = [var.oidc_audience]

  # Thumbprint list for GitHub (may need update)
  # For GitHub: https://github.com/aws-actions/configure-aws-credentials#configuring-a-role-to-trust-github
  thumbprint_list = [
    "6938fd4d98bab03faadb97b34396831e3780aea1", # GitHub
    "1c58a3a8518e8759bf075b76b750d4f2df264fcd"  # GitHub backup
  ]

  tags = var.tags
}

# IAM role for CI/CD
resource "aws_iam_role" "cicd" {
  name = var.role_name

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      # GitHub Actions
      length(var.github_repositories) > 0 ? [
        {
          Effect = "Allow"
          Principal = {
            Federated = aws_iam_openid_connect_provider.cicd.arn
          }
          Action = "sts:AssumeRoleWithWebIdentity"
          Condition = {
            StringEquals = {
              "${replace(var.oidc_provider_url, "https://", "")}:aud" = var.oidc_audience
            }
            StringLike = {
              "${replace(var.oidc_provider_url, "https://", "")}:sub" = [
                for repo in var.github_repositories : "repo:${repo}"
              ]
            }
          }
        }
      ] : [],
      # GitLab CI
      length(var.gitlab_projects) > 0 ? [
        {
          Effect = "Allow"
          Principal = {
            Federated = aws_iam_openid_connect_provider.cicd.arn
          }
          Action = "sts:AssumeRoleWithWebIdentity"
          Condition = {
            StringEquals = {
              "${replace(var.oidc_provider_url, "https://", "")}:aud" = var.oidc_audience
            }
            StringLike = {
              "${replace(var.oidc_provider_url, "https://", "")}:sub" = [
                for project in var.gitlab_projects : "project_path:${project}:ref_type:branch:*"
              ]
            }
          }
        }
      ] : []
    )
  })

  tags = var.tags
}

# Policy for CI/CD operations (full Terraform access)
resource "aws_iam_role_policy" "cicd" {
  name = "${var.role_name}-policy"
  role = aws_iam_role.cicd.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      # Terraform state access
      var.terraform_state_bucket != null ? [
        {
          Effect = "Allow"
          Action = [
            "s3:GetObject",
            "s3:PutObject",
            "s3:ListBucket",
            "s3:DeleteObject"
          ]
          Resource = [
            "arn:aws:s3:::${var.terraform_state_bucket}",
            "arn:aws:s3:::${var.terraform_state_bucket}/*"
          ]
        }
      ] : [],
      var.terraform_state_dynamodb != null ? [
        {
          Effect = "Allow"
          Action = [
            "dynamodb:GetItem",
            "dynamodb:PutItem",
            "dynamodb:DeleteItem",
            "dynamodb:DescribeTable"
          ]
          Resource = "arn:aws:dynamodb:${var.allowed_regions[0]}:${data.aws_caller_identity.current.account_id}:table/${var.terraform_state_dynamodb}"
        }
      ] : [],
      # Full Lambda access
      [
        {
          Effect = "Allow"
          Action = [
            "lambda:*"
          ]
          Resource = "*"
        }
      ],
      # Full DynamoDB access
      [
        {
          Effect = "Allow"
          Action = [
            "dynamodb:*"
          ]
          Resource = "*"
        }
      ],
      # Full EventBridge access
      [
        {
          Effect = "Allow"
          Action = [
            "events:*"
          ]
          Resource = "*"
        }
      ],
      # Full CloudWatch access
      [
        {
          Effect = "Allow"
          Action = [
            "logs:*"
          ]
          Resource = "*"
        }
      ],
      # IAM (for Lambda roles)
      [
        {
          Effect = "Allow"
          Action = [
            "iam:CreateRole",
            "iam:DeleteRole",
            "iam:GetRole",
            "iam:ListRoles",
            "iam:PassRole",
            "iam:PutRolePolicy",
            "iam:DeleteRolePolicy",
            "iam:AttachRolePolicy",
            "iam:DetachRolePolicy"
          ]
          Resource = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/*"
        }
      ],
      # SQS
      [
        {
          Effect = "Allow"
          Action = [
            "sqs:*"
          ]
          Resource = "*"
        }
      ],
      # SSM
      [
        {
          Effect = "Allow"
          Action = [
            "ssm:*"
          ]
          Resource = "*"
        }
      ]
    )
  })
}

