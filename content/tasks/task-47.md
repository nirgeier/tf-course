# Guided Lab: Terraformer - Examples & Cleanup

## Before you start
  - Work through the lesson material - a sandbox account (or LocalStack) and read-only credentials are best.
  - Terraformer installed: https://github.com/GoogleCloudPlatform/terraformer

## Scope
  - Scoped imports with --resources / --regions / --filter
  - The post-import cleanup loop until zero-diff plan
  - Provider quirks and the import-block combo
  - A slice-by-slice workflow for a legacy account

## Exercises
1. Import one service (s3 or sqs) from your sandbox into a scratch directory with `terraformer import aws --resources=s3 --regions=<your region>`.
2. Count the generated resources and list five attributes you would remove before a clean plan (id, arn, tags_all, timestamps...).
3. Run the cleanup loop: edit until `terraform plan` shows **zero changes**.
4. Convert one kept resource into an `import` block and delete its Terraformer-generated twin.
5. Re-run the import with a `--filter=Tag:...` and compare the output size with the unfiltered run.

## Suggested solution

The key insight: Terraformer writes *computed* attributes as literals, so the
first plan always shows changes. The loop is:

```sh
terraformer import aws --resources=s3 --regions=us-east-1
terraform init && terraform plan | grep -E "~|destroy"   # see the noise
```

Then edit the generated HCL - remove `id`, `arn`, `tags_all`, `website_endpoint`,
`request_payment_configuration`-style computed blocks, and any attribute the plan
wants to change. Hoist repeated literals into variables:

```hcl
variable "region" { default = "us-east-1" }

resource "aws_s3_bucket" "lab_logs" {
  bucket = "lab-logs-bucket"
  # id   = "lab-logs-bucket"   <- delete: computed
}
```

Repeat `terraform plan` until it prints `No changes`. For the import-block combo:

```hcl
import {
  to = aws_s3_bucket.lab_logs
  id = "lab-logs-bucket"
}
```

then `terraform apply` - the block imports, the generated twin is gone, and the
plan is clean. Success = zero-diff plan + one resource expressed declaratively.

## Goal
Finish with a cleaned, zero-diff import of one service slice - and the workflow to repeat it for a whole estate.
