terraform {
  required_version = ">= 1.0"
}

# IAM role for developers
resource "aws_iam_role" "developer" {
  name = var.role_name

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      # Allow specified principals (for AWS SSO or other services)
      length(var.allowed_principals) > 0 ? [
        {
          Effect = "Allow"
          Principal = {
            AWS = var.allowed_principals
          }
          Action = "sts:AssumeRole"
          Condition = {
            StringEquals = {
              "aws:RequestedRegion" = var.allowed_regions
            }
          }
        }
      ] : [],
      # Allow developers from same account
      [
        {
          Effect = "Allow"
          Principal = {
            AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
          }
          Action = "sts:AssumeRole"
          Condition = {
            StringEquals = {
              "aws:RequestedRegion" = var.allowed_regions
            }
            # Optional: Require MFA (uncomment to enable)
            # Bool = {
            #   "aws:MultiFactorAuthPresent" = "true"
            # }
          }
        }
      ]
    )
  })

  tags = var.tags
}

data "aws_caller_identity" "current" {}

# Policy for Terraform operations
resource "aws_iam_role_policy" "terraform" {
  name = "${var.role_name}-terraform"
  role = aws_iam_role.developer.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      # Terraform state access (read-only)
      var.terraform_state_bucket != null ? [
        {
          Effect = "Allow"
          Action = [
            "s3:GetObject",
            "s3:ListBucket"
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
            "dynamodb:DescribeTable"
          ]
          Resource = "arn:aws:dynamodb:${var.allowed_regions[0]}:${data.aws_caller_identity.current.account_id}:table/${var.terraform_state_dynamodb}"
        }
      ] : [],
      # Lambda operations
      [
        {
          Effect = "Allow"
          Action = [
            "lambda:GetFunction",
            "lambda:ListFunctions",
            "lambda:UpdateFunctionCode",
            "lambda:UpdateFunctionConfiguration",
            "lambda:CreateFunction",
            "lambda:DeleteFunction",
            "lambda:InvokeFunction"
          ]
          Resource = "arn:aws:lambda:${join(":*:", var.allowed_regions)}:*:function:*"
        }
      ],
      # DynamoDB operations
      [
        {
          Effect = "Allow"
          Action = [
            "dynamodb:DescribeTable",
            "dynamodb:ListTables",
            "dynamodb:GetItem",
            "dynamodb:PutItem",
            "dynamodb:UpdateItem",
            "dynamodb:DeleteItem",
            "dynamodb:Query",
            "dynamodb:Scan"
          ]
          Resource = "arn:aws:dynamodb:${join(":*:", var.allowed_regions)}:*:table/*"
        }
      ],
      # EventBridge operations
      [
        {
          Effect = "Allow"
          Action = [
            "events:DescribeRule",
            "events:ListRules",
            "events:PutRule",
            "events:DeleteRule",
            "events:PutTargets",
            "events:RemoveTargets",
            "events:DescribeEventBus",
            "events:ListEventBuses"
          ]
          Resource = "*"
        }
      ],
      # CloudWatch Logs
      [
        {
          Effect = "Allow"
          Action = [
            "logs:CreateLogGroup",
            "logs:DescribeLogGroups",
            "logs:GetLogEvents",
            "logs:FilterLogEvents"
          ]
          Resource = "arn:aws:logs:${join(":*:", var.allowed_regions)}:*:*"
        }
      ],
      # IAM (limited - only for Lambda roles)
      [
        {
          Effect = "Allow"
          Action = [
            "iam:GetRole",
            "iam:ListRoles",
            "iam:PassRole"
          ]
          Resource = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/*-role"
          Condition = {
            StringLike = {
              "iam:PassedToService" = "lambda.amazonaws.com"
            }
          }
        }
      ],
      # SQS (for DLQ)
      [
        {
          Effect = "Allow"
          Action = [
            "sqs:GetQueueAttributes",
            "sqs:CreateQueue",
            "sqs:DeleteQueue"
          ]
          Resource = "arn:aws:sqs:${join(":*:", var.allowed_regions)}:*:*"
        }
      ],
      # SSM Parameter Store (read-only)
      [
        {
          Effect = "Allow"
          Action = [
            "ssm:GetParameter",
            "ssm:GetParameters",
            "ssm:GetParametersByPath"
          ]
          Resource = "arn:aws:ssm:${join(":*:", var.allowed_regions)}:*:parameter/app/*"
        }
      ]
    )
  })
}

# Optional: IAM group for developers
resource "aws_iam_group" "developers" {
  count = var.group_name != null ? 1 : 0
  name  = var.group_name
}

resource "aws_iam_group_policy" "assume_role" {
  count = var.group_name != null ? 1 : 0
  name  = "${var.group_name}-assume-role"
  group = aws_iam_group.developers[0].name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = "sts:AssumeRole"
        Resource = aws_iam_role.developer.arn
      }
    ]
  })
}

