locals {
  resource_prefix = "${var.project_name}-${var.environment}"
  report_prefix   = "cost-reports"

  tags = {
    Environment = var.environment
    Project     = var.project_name
    Team        = "FinOps"
    ManagedBy   = "Terraform"
  }
}

# S3 bucket to store Cost and Usage Reports
resource "aws_s3_bucket" "cur_bucket" {
  bucket_prefix = "${local.resource_prefix}-cur-"

  tags = local.tags
}

# Block public access to CUR bucket
resource "aws_s3_bucket_public_access_block" "cur_bucket_block" {
  bucket = aws_s3_bucket.cur_bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# S3 bucket policy to allow AWS to deliver CUR files
resource "aws_s3_bucket_policy" "cur_bucket_policy" {
  bucket = aws_s3_bucket.cur_bucket.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "billingreports.amazonaws.com"
        }
        Action = [
          "s3:GetBucketAcl",
          "s3:GetBucketPolicy"
        ]
        Resource = aws_s3_bucket.cur_bucket.arn
      },
      {
        Effect = "Allow"
        Principal = {
          Service = "billingreports.amazonaws.com"
        }
        Action = "s3:PutObject"
        Resource = "${aws_s3_bucket.cur_bucket.arn}/*"
      }
    ]
  })
}

# AWS CUR Report Definition
resource "aws_cur_report_definition" "cost_optimization_cur" {
  report_name                = "${local.resource_prefix}-cur-report"
  time_unit                  = "HOURLY"
  format                     = "Parquet"
  compression                = "Parquet"
  additional_schema_elements = ["RESOURCES", "SPLIT_COST_ALLOCATION_DATA"]
  s3_bucket                  = aws_s3_bucket.cur_bucket.bucket
  s3_prefix                  = local.report_prefix
  s3_region                  = "us-east-1"
  additional_artifacts       = ["ATHENA"]
  refresh_closed_reports     = true
  report_versioning          = "OVERWRITE_REPORT"
}

# Athena workgroup for querying CUR data
resource "aws_athena_workgroup" "cur_analysis" {
  name = "${local.resource_prefix}-workgroup"

  configuration {
    result_configuration {
      output_location = "s3://${aws_s3_bucket.cur_bucket.bucket}/athena-results/"
    }
  }

  tags = local.tags
}