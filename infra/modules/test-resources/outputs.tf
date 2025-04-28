output "s3_bucket_name" {
  value = aws_s3_bucket.test_bucket.bucket
}

output "lambda_function_name" {
  value = aws_lambda_function.test_lambda.function_name
}