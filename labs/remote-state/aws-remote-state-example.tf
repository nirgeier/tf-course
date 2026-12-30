# Example workload bucket, not the backend bucket or a remote-state data source.
# The name must be globally unique, and the ACL is from an older AWS schema.

resource "aws_s3_bucket" "bucket" {
  bucket = "my-tf-test-bucket"
  acl    = "private"

  tags = {
    Name        = "CodeWizard bucket"
    Environment = "dev"
  }
}
