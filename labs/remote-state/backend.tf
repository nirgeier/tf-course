# Historical S3 backend settings: the bucket and DynamoDB table must already
# exist. Verify the sandbox account and state key before configuring a backend.
terraform {
  required_version = ">= 0.11.0"
  backend "s3" {
    bucket = "backup-state-terraform"
    key    = "terraform/test"
    region = "us-east-1"
    dynamodb_table = "backend-test"
  }
}
