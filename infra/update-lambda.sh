# Update the main Lambda function
aws lambda update-function-code \
  --function-name cost-pipeline-dev-processor \
  --zip-file fileb://modules/lambda-ingest/lambda_cost_processor.zip

# Update the test Lambda function
aws lambda update-function-code \
  --function-name cost-pipeline-dev-test-function \
  --zip-file fileb://modules/test-resources/lambda_function_payload.zip