Drift is when real infrastructure changes outside Terraform. Someone tags a bucket by hand, an autoscaler resizes a pool, a console click deletes a rule - and the state no longer describes reality. This lab causes drift on purpose and then looks at what Terraform does about it, using the S3 bucket from the first AWS lab.

```bash
cd ~/terraform-aws-labs/01-s3-bucket
```

## 01. Tag the bucket behind Terraform's back

```bash
aws s3api put-bucket-tagging --bucket lab-logs-bucket \
  --tagging 'TagSet=[{Key=owner,Value=someone-else}]'

aws s3api get-bucket-tagging --bucket lab-logs-bucket
```

## 02. The plan shows the drift

Terraform refreshes state before planning, so the plan now sees the tag:

```bash
terraform plan
```

The plan proposes to remove the tag (the configuration has no tags). Read it - the drift appears as a change Terraform wants to make, even though *you* did nothing.

## 03. Two ways to handle drift

```bash
# 1. Reconcile: bring reality back to the configuration
terraform apply -auto-approve
aws s3api get-bucket-tagging --bucket lab-logs-bucket   # errors: no tags

# 2. Or accept reality: change the configuration instead
```

- **Reconcile** (apply) when the configuration is right and reality is wrong.
- **Accept** when reality is right - adopt the change into code, review it, and commit it.

## 04. Adopt the tag properly

Optionally add the tag to the bucket in `main.tf`:

```hcl
  tags = {
    owner = "someone-else"
  }
```

Apply, change the tag via the CLI again, and observe `terraform plan -refresh-only` - it only updates state, it changes nothing in AWS.

## 05. Exercise - drift detection in CI

`terraform plan -detailed-exitcode` returns exit code 2 when changes are pending - that is exactly how CI detects drift: run a plan on a schedule, fail the job when the exit code is 2, and investigate.
