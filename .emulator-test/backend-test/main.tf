# Tests the lab's remote-backend pattern against LocalStack:
# state stored in an S3 bucket, locked by a DynamoDB table
# (the exact shape of the lab's backend "s3" block, adapted to LocalStack).

terraform {
  backend "s3" {
    bucket = "terraform-state-nirg1"
    key    = "terraform.tfstate"
    region = "us-east-1"

    dynamodb_table = "terraform-state"
    encrypt        = true

    # LocalStack overrides (community edition has no account id)
    skip_credentials_validation = true
    skip_region_validation      = true
    skip_metadata_api_check     = true
    use_path_style              = true
  }

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.4"
    }
  }
}

resource "local_file" "state_marker" {
  content  = "this state lives in the LocalStack S3 backend"
  filename = "${path.cwd}/backend-marker.txt"
}