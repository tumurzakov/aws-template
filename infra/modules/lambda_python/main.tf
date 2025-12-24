terraform {
  required_version = ">= 1.0"
}

# Prepare Lambda code before packaging
# Clean up any old shared/domain copies if using layers
resource "null_resource" "prepare_lambda" {
  triggers = {
    source_hash = sha256(join("", [
      for f in fileset("${path.root}/../../tools", "prepare_lambdas.sh") : filesha256("${path.root}/../../tools/${f}")
    ]))
  }

  provisioner "local-exec" {
    command = "USE_LAYERS=true bash ${path.root}/../../../tools/prepare_lambdas.sh"
  }
}

data "archive_file" "lambda_zip" {
  type        = "zip"
  source_dir  = var.source_path
  output_path = "${path.module}/.terraform/${var.function_name}.zip"
  excludes = [
    "__pycache__",
    "*.pyc",
    ".pytest_cache",
    "tests",
    "*.md",
    ".git",
    ".gitignore",
    "*.zip",
    ".terraform",
    "*.tf",
    "*.tfvars",
    ".DS_Store",
    "*.swp",
    "*.swo",
    "*.log",
  ]
  
  depends_on = [null_resource.prepare_lambda]
}

# Get S3 bucket data if bucket is provided
data "aws_s3_bucket" "lambda_code" {
  count  = var.s3_bucket_name != null ? 1 : 0
  bucket = var.s3_bucket_name
}

# Upload Lambda code to S3 if bucket is provided
resource "aws_s3_object" "lambda_code" {
  count = var.s3_bucket_name != null ? 1 : 0

  bucket       = var.s3_bucket_name
  key          = var.project_name != "" ? "${var.project_name}/lambda/${var.function_name}/${data.archive_file.lambda_zip.output_base64sha256}.zip" : "lambda/${var.function_name}/${data.archive_file.lambda_zip.output_base64sha256}.zip"
  source       = data.archive_file.lambda_zip.output_path
  etag         = data.archive_file.lambda_zip.output_md5
  content_type = "application/zip"

  tags = var.tags

  # Ensure the file is fully uploaded before Lambda tries to use it
  depends_on = [data.archive_file.lambda_zip]
}

resource "aws_lambda_function" "this" {
  # Use S3 if bucket provided, otherwise use filename (backward compatibility)
  s3_bucket     = var.s3_bucket_name != null ? aws_s3_object.lambda_code[0].bucket : null
  s3_key        = var.s3_bucket_name != null ? aws_s3_object.lambda_code[0].key : null
  filename      = var.s3_bucket_name == null ? data.archive_file.lambda_zip.output_path : null

  function_name    = var.function_name
  role             = aws_iam_role.lambda.arn
  handler          = var.handler
  runtime          = var.runtime
  timeout          = var.timeout
  memory_size      = var.memory_size
  layers           = var.layers
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  # Terraform automatically detects dependency on aws_s3_object through s3_bucket/s3_key references

  environment {
    variables = var.environment_variables
  }

  dynamic "vpc_config" {
    for_each = var.vpc_config != null ? [var.vpc_config] : []
    content {
      subnet_ids         = vpc_config.value.subnet_ids
      security_group_ids = vpc_config.value.security_group_ids
    }
  }

  dynamic "dead_letter_config" {
    for_each = var.create_dlq ? [1] : (var.dead_letter_queue_arn != null ? [1] : [])
    content {
      target_arn = var.create_dlq ? aws_sqs_queue.dlq[0].arn : var.dead_letter_queue_arn
    }
  }

  tags = var.tags
}

resource "aws_cloudwatch_log_group" "lambda" {
  name              = "/aws/lambda/${var.function_name}"
  retention_in_days = var.log_retention_days
  tags              = var.tags
}

resource "aws_sqs_queue" "dlq" {
  count = var.create_dlq ? 1 : 0

  name                      = "${var.function_name}-dlq"
  message_retention_seconds = 1209600 # 14 days
  tags                      = var.tags
}

resource "aws_iam_role" "lambda" {
  name = "${var.function_name}-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy" "lambda_logs" {
  name = "${var.function_name}-logs"
  role = aws_iam_role.lambda.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

resource "aws_iam_role_policy" "lambda_vpc" {
  count = var.vpc_config != null ? 1 : 0

  name = "${var.function_name}-vpc"
  role = aws_iam_role.lambda.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:CreateNetworkInterface",
          "ec2:DescribeNetworkInterfaces",
          "ec2:DeleteNetworkInterface"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy" "lambda_dynamodb" {
  count = length(var.dynamodb_table_arns) > 0 ? 1 : 0

  name = "${var.function_name}-dynamodb"
  role = aws_iam_role.lambda.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "dynamodb:GetItem",
          "dynamodb:PutItem",
          "dynamodb:UpdateItem",
          "dynamodb:DeleteItem",
          "dynamodb:Query",
          "dynamodb:Scan"
        ]
        Resource = var.dynamodb_table_arns
      },
      {
        Effect = "Allow"
        Action = [
          "dynamodb:Query"
        ]
        # Allow Query on GSI indexes (all indexes for the table)
        Resource = [for arn in var.dynamodb_table_arns : "${arn}/index/*"]
      }
    ]
  })
}

resource "aws_iam_role_policy" "lambda_s3" {
  count = length(var.s3_bucket_arns) > 0 ? 1 : 0

  name = "${var.function_name}-s3"
  role = aws_iam_role.lambda.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = [for arn in var.s3_bucket_arns : "${arn}/*"]
      },
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket"
        ]
        Resource = var.s3_bucket_arns
      }
    ]
  })
}

# IAM policy for Lambda to read its own code from S3 (if using S3)
resource "aws_iam_role_policy" "lambda_code_s3" {
  count = var.s3_bucket_name != null ? 1 : 0

  name = "${var.function_name}-code-s3"
  role = aws_iam_role.lambda.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject"
        ]
        Resource = "${data.aws_s3_bucket.lambda_code[0].arn}/*"
      }
    ]
  })
}

# IAM policy for Lambda to send messages to DLQ
resource "aws_iam_role_policy" "lambda_dlq" {
  count = var.create_dlq || var.dead_letter_queue_arn != null ? 1 : 0

  name = "${var.function_name}-dlq"
  role = aws_iam_role.lambda.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "sqs:SendMessage"
        ]
        Resource = var.create_dlq ? aws_sqs_queue.dlq[0].arn : var.dead_letter_queue_arn
      }
    ]
  })
}

resource "aws_iam_role_policy" "lambda_secrets" {
  count = length(var.secrets_manager_arns) > 0 ? 1 : 0

  name = "${var.function_name}-secrets"
  role = aws_iam_role.lambda.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue"
        ]
        Resource = var.secrets_manager_arns
      }
    ]
  })
}

resource "aws_iam_role_policy" "lambda_ssm" {
  count = length(var.ssm_parameter_arns) > 0 ? 1 : 0

  name = "${var.function_name}-ssm"
  role = aws_iam_role.lambda.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ssm:GetParameter",
          "ssm:GetParameters",
          "ssm:GetParametersByPath"
        ]
        Resource = var.ssm_parameter_arns
      }
    ]
  })
}

resource "aws_iam_role_policy" "lambda_eventbridge" {
  count = length(var.eventbridge_permissions) > 0 ? 1 : 0

  name = "${var.function_name}-eventbridge"
  role = aws_iam_role.lambda.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      for perm in var.eventbridge_permissions : {
        Effect = "Allow"
        Action = perm.actions
        Resource = "arn:aws:events:*:*:event-bus/${perm.bus_name}"
      }
    ]
  })
}

resource "aws_cloudwatch_metric_alarm" "errors" {
  count = var.enable_alarms ? 1 : 0

  alarm_name          = "${var.function_name}-errors"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "Errors"
  namespace           = "AWS/Lambda"
  period              = 60
  statistic           = "Sum"
  threshold           = 0
  alarm_description   = "This metric monitors lambda errors"
  alarm_actions       = []

  dimensions = {
    FunctionName = aws_lambda_function.this.function_name
  }

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "duration" {
  count = var.enable_alarms ? 1 : 0

  alarm_name          = "${var.function_name}-duration"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "Duration"
  namespace           = "AWS/Lambda"
  period              = 60
  statistic           = "Average"
  threshold           = var.timeout * 1000 * 0.8 # 80% of timeout
  alarm_description   = "This metric monitors lambda duration"
  alarm_actions       = []

  dimensions = {
    FunctionName = aws_lambda_function.this.function_name
  }

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "throttles" {
  count = var.enable_alarms ? 1 : 0

  alarm_name          = "${var.function_name}-throttles"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "Throttles"
  namespace           = "AWS/Lambda"
  period              = 60
  statistic           = "Sum"
  threshold           = 0
  alarm_description   = "This metric monitors lambda throttles"
  alarm_actions       = []

  dimensions = {
    FunctionName = aws_lambda_function.this.function_name
    Resource     = aws_lambda_function.this.function_name
  }

  tags = var.tags
}

