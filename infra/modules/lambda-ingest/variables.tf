variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "project_name" {
  description = "Project name to be used in resource naming"
  type        = string
}

variable "cur_bucket_name" {
  description = "Name of the S3 bucket where CUR files are delivered"
  type        = string
}

variable "cur_report_prefix" {
  description = "Prefix path in the S3 bucket where CUR files are delivered"
  type        = string
}