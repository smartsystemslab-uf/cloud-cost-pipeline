output "test_resources" {
  value = {
    s3_bucket_name    = module.test_resources.s3_bucket_name
    lambda_function   = module.test_resources.lambda_function_name
  }
}

output "cur_setup" {
  value = {
    bucket_name  = module.cur_setup.cur_bucket_name
    report_name  = module.cur_setup.cur_report_name
    report_path  = module.cur_setup.cur_report_path
  }
}

output "lambda_ingest" {
  value = {
    function_name        = module.lambda_ingest.lambda_function_name
    processed_data_bucket = module.lambda_ingest.processed_data_bucket
  }
}