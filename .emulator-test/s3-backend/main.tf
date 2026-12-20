# LocalStack-adapted copy of labs/s3-backend/backend.tf
# Changes vs the lab: modern provider (5.x), versioning split into its own
# resource (4.x removed the inline block), LocalStack endpoint overrides.

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region     = "us-east-1"
  access_key = "test"
  secret_key = "test"

  # LocalStack overrides
  endpoints {
    s3       = "http://localhost:4566"
    dynamodb = "http://localhost:4566"
    iam      = "http://localhost:4566"
    sts      = "http://localhost:4566"
  }
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  s3_use_path_style           = true
}

### Step 01 - Create the bucket
resource "aws_s3_bucket" "terraform-state" {
  bucket = "terraform-state-nirg1"

  # Force deletion of non-empty buckets
  force_destroy = true
  tags = {
    Name = "Terraform state"
  }
}

resource "aws_s3_bucket_versioning" "versioning" {
  bucket = aws_s3_bucket.terraform-state.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_public_access_block" "block" {
  bucket = aws_s3_bucket.terraform-state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Step 02 - Create dynamodb table
resource "aws_dynamodb_table" "terraform-state" {
  name         = "terraform-state"
  hash_key     = "LockID"
  billing_mode = "PAY_PER_REQUEST"

  attribute {
    name = "LockID"
    type = "S"
  }
}