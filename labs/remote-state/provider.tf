# This legacy AWS provider pin belongs to the workload, not the S3 backend.
# Use sandbox credentials via the AWS credential chain rather than source.
provider "aws" {
  region     = "${var.region}"
  version    = "~> 2.0"
}
