output "processed_data_bucket" {
  value = aws_s3_bucket.processed_data_bucket.bucket
}

output "lambda_function_name" {
  value = aws_lambda_function.cost_processor.function_name
}