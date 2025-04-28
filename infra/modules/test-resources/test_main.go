package main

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
}
