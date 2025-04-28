locals {
  resource_prefix = "${var.project_name}-${var.environment}"

  tags = {
    Environment = var.environment
    Project     = var.project_name
    Team        = "FinOps"
    ManagedBy   = "Terraform"
  }
}

# S3 bucket for testing - minimal cost (only pay for storage used)
resource "aws_s3_bucket" "test_bucket" {
  bucket_prefix = "${local.resource_prefix}-test-"

  tags = local.tags
}

# IAM role for Lambda
resource "aws_iam_role" "lambda_exec" {
  name = "${local.resource_prefix}-test-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })

  tags = local.tags
}

# Add basic CloudWatch logs permission
resource "aws_iam_role_policy_attachment" "lambda_logs" {
  role       = aws_iam_role.lambda_exec.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# Lambda function - falls within free tier for testing
resource "aws_lambda_function" "test_lambda" {
  function_name = "${local.resource_prefix}-test-function"
  role          = aws_iam_role.lambda_exec.arn
  handler       = "bootstrap"
  runtime       = "provided.al2023"
  timeout       = 10
  memory_size   = 128

  filename      = "${path.module}/lambda_function_payload.zip"

  tags = local.tags
}