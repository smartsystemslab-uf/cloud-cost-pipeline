package main

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"os"
	"time"

	"github.com/aws/aws-lambda-go/events"
	"github.com/aws/aws-lambda-go/lambda"
	"github.com/aws/aws-sdk-go/aws"
	"github.com/aws/aws-sdk-go/aws/session"
	"github.com/aws/aws-sdk-go/service/s3"
	"github.com/google/uuid"
)

// CostRecord represents a normalized cost record
type CostRecord struct {
	Timestamp     string  `json:"timestamp"`
	CloudProvider string  `json:"cloud_provider"`
	AccountID     string  `json:"account_id"`
	ServiceName   string  `json:"service_name"`
	UsageType     string  `json:"usage_type"`
	Region        string  `json:"region"`
	ResourceID    string  `json:"resource_id"`
	Cost          float64 `json:"cost"`
	UsageQuantity float64 `json:"usage_quantity"`
	Team          string  `json:"team"`
	Project       string  `json:"project"`
}

// Handler processes S3 events triggered by new CUR files
func Handler(ctx context.Context, s3Event events.S3Event) (string, error) {
	// Print the event for debugging
	eventJSON, _ := json.MarshalIndent(s3Event, "", "  ")
	fmt.Printf("Processing event: %s\n", eventJSON)

	// Initialize AWS session
	sess, err := session.NewSession(&aws.Config{
		Region: aws.String("us-east-1"),
	})
	if err != nil {
		return "", fmt.Errorf("failed to create AWS session: %v", err)
	}

	// Create S3 and Athena clients
	s3Client := s3.New(sess)
	//athenaClient := athena.New(sess)

	// For testing, if there are no records, create a dummy record
	if len(s3Event.Records) == 0 {
		fmt.Println("No S3 records in event, generating mock data for testing")

		// Process mock CUR data
		costData, err := processMockData()
		if err != nil {
			return "", fmt.Errorf("failed to process mock data: %v", err)
		}

		// Upload normalized data to the target bucket
		targetBucket := os.Getenv("TARGET_BUCKET")
		if targetBucket == "" {
			return "", fmt.Errorf("TARGET_BUCKET environment variable not set")
		}

		err = uploadNormalizedData(ctx, s3Client, targetBucket, costData)
		if err != nil {
			return "", fmt.Errorf("failed to upload normalized data: %v", err)
		}

		return "Generated and uploaded mock cost data for testing", nil
	}

	// Process each S3 event (new CUR file)
	for _, record := range s3Event.Records {
		s3Entity := record.S3
		fmt.Printf("Processing file: s3://%s/%s\n", s3Entity.Bucket.Name, s3Entity.Object.Key)

		// Process CUR data (using mock data for now)
		costData, err := processMockData()
		if err != nil {
			return "", fmt.Errorf("failed to process CUR data: %v", err)
		}

		// Upload normalized data to the target bucket
		targetBucket := os.Getenv("TARGET_BUCKET")
		if targetBucket == "" {
			return "", fmt.Errorf("TARGET_BUCKET environment variable not set")
		}

		err = uploadNormalizedData(ctx, s3Client, targetBucket, costData)
		if err != nil {
			return "", fmt.Errorf("failed to upload normalized data: %v", err)
		}

		fmt.Printf("Successfully processed file and uploaded normalized data\n")
	}

	return "CUR file(s) processed successfully", nil
}

// processMockData generates mock cost data for testing
func processMockData() ([]CostRecord, error) {
	// Generate mock data
	mockCostData := []CostRecord{
		{
			Timestamp:     time.Now().Format(time.RFC3339),
			CloudProvider: "AWS",
			AccountID:     "123456789012",
			ServiceName:   "AmazonS3",
			UsageType:     "TimedStorage-ByteHrs",
			Region:        "us-east-1",
			ResourceID:    "example-bucket",
			Cost:          0.02,
			UsageQuantity: 10.5,
			Team:          "FinOps",
			Project:       "CostPipeline",
		},
		{
			Timestamp:     time.Now().Format(time.RFC3339),
			CloudProvider: "AWS",
			AccountID:     "123456789012",
			ServiceName:   "EC2",
			UsageType:     "BoxUsage:t3.micro",
			Region:        "us-east-1",
			ResourceID:    "i-0123456789abcdef0",
			Cost:          0.05,
			UsageQuantity: 1.0,
			Team:          "Development",
			Project:       "WebApp",
		},
	}

	return mockCostData, nil
}

// uploadNormalizedData uploads the normalized cost data to the target S3 bucket
func uploadNormalizedData(ctx context.Context, s3Client *s3.S3, bucket string, costData []CostRecord) error {
	// Create a unique filename based on the current timestamp
	timestamp := time.Now().Format("2006-01-02-15-04-05")
	uuid := uuid.New().String()
	key := fmt.Sprintf("normalized-data/aws-cost-data-%s-%s.json", timestamp, uuid[:8])

	// Convert the data to JSON
	jsonData, err := json.MarshalIndent(costData, "", "  ")
	if err != nil {
		return fmt.Errorf("failed to marshal cost data to JSON: %v", err)
	}

	// Upload to S3
	_, err = s3Client.PutObject(&s3.PutObjectInput{
		Bucket:      aws.String(bucket),
		Key:         aws.String(key),
		Body:        aws.ReadSeekCloser(bytes.NewReader(jsonData)),
		ContentType: aws.String("application/json"),
	})
	if err != nil {
		return fmt.Errorf("failed to upload normalized data to S3: %v", err)
	}

	fmt.Printf("Uploaded normalized data to s3://%s/%s\n", bucket, key)
	return nil
}

func main() {
	// Start the lambda handler
	lambda.Start(Handler)
}
