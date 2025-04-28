locals {
  resource_prefix = "${var.project_name}-${var.environment}"

  tags = {
    Environment = var.environment
    Project     = var.project_name
    Team        = "FinOps"
    ManagedBy   = "Terraform"
  }
}

# S3 bucket to store normalized cost data
resource "aws_s3_bucket" "processed_data_bucket" {
  bucket_prefix = "${local.resource_prefix}-processed-"

  tags = local.tags
}

# Block public access to processed data bucket
resource "aws_s3_bucket_public_access_block" "processed_data_bucket_block" {
  bucket = aws_s3_bucket.processed_data_bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# IAM role for the Lambda function
resource "aws_iam_role" "lambda_cost_processor_role" {
  name = "${local.resource_prefix}-processor-role"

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

# Policy for Lambda to read from CUR bucket and write to processed bucket
resource "aws_iam_policy" "lambda_s3_access" {
  name        = "${local.resource_prefix}-s3-access"
  description = "Allow Lambda to access S3 buckets for cost processing"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = [
          "arn:aws:s3:::${var.cur_bucket_name}",
          "arn:aws:s3:::${var.cur_bucket_name}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:ListBucket"
        ]
        Resource = [
          "${aws_s3_bucket.processed_data_bucket.arn}",
          "${aws_s3_bucket.processed_data_bucket.arn}/*"
        ]
      }
    ]
  })
}

# Attach policies to the Lambda role
resource "aws_iam_role_policy_attachment" "lambda_logs" {
  role       = aws_iam_role.lambda_cost_processor_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy_attachment" "lambda_s3" {
  role       = aws_iam_role.lambda_cost_processor_role.name
  policy_arn = aws_iam_policy.lambda_s3_access.arn
}

# Allow Athena access for querying CUR data
resource "aws_iam_role_policy_attachment" "lambda_athena" {
  role       = aws_iam_role.lambda_cost_processor_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonAthenaFullAccess"
}

# Lambda function to process CUR files
resource "aws_lambda_function" "cost_processor" {
  function_name = "${local.resource_prefix}-processor"
  description   = "Processes AWS Cost and Usage Reports"
  role          = aws_iam_role.lambda_cost_processor_role.arn
  handler       = "bootstrap"
  runtime       = "provided.al2023"
  timeout       = 300 # 5 minutes
  memory_size   = 1024 # More memory for processing larger files

  # Placeholder for Go binary zip
  filename      = "${path.module}/lambda_cost_processor.zip"

  environment {
    variables = {
      TARGET_BUCKET = aws_s3_bucket.processed_data_bucket.bucket
      DEBUG_LEVEL   = "INFO"
    }
  }

  tags = local.tags
}

# S3 event trigger to invoke Lambda when new CUR files arrive
resource "aws_s3_bucket_notification" "cur_notification" {
  bucket = var.cur_bucket_name

  lambda_function {
    lambda_function_arn = aws_lambda_function.cost_processor.arn
    events              = ["s3:ObjectCreated:*"]
    filter_prefix       = "${var.cur_report_prefix}/"
    filter_suffix       = ".parquet"
  }
}

# Permission for S3 to invoke Lambda
resource "aws_lambda_permission" "allow_s3" {
  statement_id  = "AllowExecutionFromS3"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.cost_processor.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = "arn:aws:s3:::${var.cur_bucket_name}"
}