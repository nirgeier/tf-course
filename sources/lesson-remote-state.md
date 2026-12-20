This lab covers **state backends**: moving `terraform.tfstate` out of your
laptop and into a shared, locked, encrypted remote store (S3 + DynamoDB),
and reading another stack's state with `terraform_remote_state`.

---

## 01. Why remote state?

- By default Terraform stores state in a local `terraform.tfstate` file.
- Local state breaks teams: no sharing, no locking, easy to lose.
- A **backend** defines where state lives and how operations are executed.
- Remote backends add **state locking** so two runs can't corrupt state, and
  **encryption** so secrets in state are protected at rest.

Backends supported by Terraform include **S3 + DynamoDB** (AWS), **Azure
Storage**, **GCS** (GCP), **Terraform Cloud** and **Consul**.

---

## 02. Bootstrap the state bucket first

State cannot store its own backend - so the S3 bucket and lock table are
created first, in a tiny bootstrap configuration
(`labs/s3-backend/`):

```hcl
### Step 01 - Create the bucket
resource "aws_s3_bucket" "terraform-state" {
  bucket = "terraform-state-nirg1"
  acl    = "private"

  # Enable versioning so we can see the full revision history of
  # our state files
  versioning {
    enabled = true
  }

  # Enable server-side encryption by default
  server_side_encryption_configuration {
    rule {
      apply_server_side_encryption_by_default {
        sse_algorithm = "aws:kms"
      }
    }
  }
}
```

> **Warning**
> State files can contain secrets in plaintext. Always use a private,
> encrypted, versioned bucket - and never commit `terraform.tfstate` to Git.

---

## 03. Switch the configuration to the S3 backend

With the bucket in place, declare it as the backend
(`labs/remote-state/backend.tf`):

```hcl
terraform {
  required_version = ">= 0.11.0"
  backend "s3" {
    bucket         = "backup-state-terraform"
    key            = "terraform/test"
    region         = "us-east-1"
    dynamodb_table = "backend-test"
  }
}
```

- `key` - the path of the state object inside the bucket (one per stack).
- `dynamodb_table` - the lock table; Terraform grabs a lock while planning
  or applying and releases it afterwards.

Migrate an existing local state to the new backend:

```sh
terraform init            # detects backend change
terraform init -migrate-state   # copy local state into S3
terraform state list      # same resources, new home
```

---

## 04. Consume another stack's state

Stacks communicate through outputs, not through copy-paste. The sample
(`labs/remote-state/aws-remote-state-example.tf`) reads the bootstrap stack's
state:

```hcl
data "terraform_remote_state" "backend" {
  backend = "s3"
  config = {
    bucket = "backup-state-terraform"
    key    = "terraform/test"
    region = "us-east-1"
  }
}

output "remote_bucket_arn" {
  value = data.terraform_remote_state.backend.outputs.bucket_arn
}
```

This is the standard way to wire a VPC stack into an app stack without
duplicating values.

---

## 05. Backend best practices

- Always use remote state in teams; enable locking.
- Keep the state bucket versioned and encrypted.
- One state per stack; share only through outputs.
- Never edit state by hand - use `terraform state` commands instead.
- Back up state (versioning covers this on S3).

---

## 06. Cleanup

```sh
terraform destroy -auto-approve
# then destroy the bootstrap stack that holds the state bucket
```