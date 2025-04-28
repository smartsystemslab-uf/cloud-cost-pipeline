output "cur_bucket_name" {
  value = aws_s3_bucket.cur_bucket.bucket
}

output "cur_report_name" {
  value = aws_cur_report_definition.cost_optimization_cur.report_name
}

output "cur_report_prefix" {
  value = local.report_prefix
}

output "cur_report_path" {
  value = "s3://${aws_s3_bucket.cur_bucket.bucket}/${local.report_prefix}/"
}