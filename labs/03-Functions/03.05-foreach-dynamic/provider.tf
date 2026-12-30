# Select the AWS region for the security group and its generated ingress rules.
provider "aws" {
  region = var.AWS_REGION
}

