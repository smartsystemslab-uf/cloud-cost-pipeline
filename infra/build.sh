#!/bin/bash
set -e

echo "Building Lambda functions for AWS AL2023 runtime..."

# Build the main processor Lambda function
echo "Building main Lambda function..."
pushd lambda
go mod tidy
GOOS=linux GOARCH=amd64 CGO_ENABLED=0 go build -tags lambda.norpc -o bootstrap main.go
chmod 755 bootstrap

# Clean up existing zip if it exists
rm -f ../modules/lambda-ingest/lambda_cost_processor.zip

# Create the zip file with the bootstrap executable at root level
zip -j ../modules/lambda-ingest/lambda_cost_processor.zip bootstrap

# Verify the zip contents
echo "Verifying main Lambda zip contents:"
unzip -l ../modules/lambda-ingest/lambda_cost_processor.zip
popd

# Build the test Lambda function
echo "Building test Lambda function..."
pushd modules/test-resources
# Clean up existing zip if it exists
rm -f lambda_function_payload.zip

# Make sure test_main.go exists or create it
if [ ! -f test_main.go ]; then
  echo 'package main

import (
	"context"
	"fmt"
	"github.com/aws/aws-lambda-go/lambda"
)

func Handler(ctx context.Context) (string, error) {
	fmt.Println("Test function executed")
	return "Test function executed successfully", nil
}

func main() {
	lambda.Start(Handler)
}' > test_main.go
fi

GOOS=linux GOARCH=amd64 CGO_ENABLED=0 go build -tags lambda.norpc -o bootstrap test_main.go
chmod 755 bootstrap

# Create the zip file for test function
zip -j lambda_function_payload.zip bootstrap

# Verify the zip contents
echo "Verifying test function zip contents:"
unzip -l lambda_function_payload.zip
popd

echo "Lambda functions built successfully!"