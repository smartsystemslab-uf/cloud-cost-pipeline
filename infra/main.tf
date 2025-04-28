# Module for low-cost test resources
module "test_resources" {
  source = "./modules/test-resources"

  environment  = var.environment
  project_name = var.project_name
}

# Module for AWS Cost and Usage Reports setup
module "cur_setup" {
  source = "./modules/cur-setup"

  environment  = var.environment
  project_name = var.project_name
}

# Module for Lambda ingestion function
module "lambda_ingest" {
  source = "./modules/lambda-ingest"

  environment       = var.environment
  project_name      = var.project_name
  cur_bucket_name   = module.cur_setup.cur_bucket_name
  cur_report_prefix = module.cur_setup.cur_report_prefix
}