# AWS emulator test (LocalStack)

Verified the course's AWS labs against **LocalStack 3.8.1** (community
edition) in Docker, with Terraform 1.17.

## Run it

```bash
docker run -d --name localstack-test -p 4566:4566 \
  -e SERVICES=s3,dynamodb,ec2,iam,sts localstack/localstack:3
# wait ~15s, then:
cd s3-backend    && terraform init && terraform plan && terraform apply
cd ../backend-test
export AWS_ENDPOINT_URL=http://localhost:4566 \
       AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test
terraform init -reconfigure && terraform apply
curl http://localhost:4566/terraform-state-nirg1/terraform.tfstate   # state in S3!
terraform destroy
docker rm -f localstack-test
```

## Results

| Check                                        | Result |
| -------------------------------------------- | ------ |
| s3-backend lab: init / validate / plan / apply (S3 bucket, versioning, public-access block, DynamoDB lock table) | PASS - 4 resources applied |
| Remote backend: `terraform init` with `backend "s3"` against LocalStack | PASS |
| State round-trip: `terraform.tfstate` visible in the LocalStack S3 bucket after apply | PASS |
| `terraform destroy` through the remote backend | PASS |

## Findings about the lab code (fixed in the adapted copies here)

1. `labs/s3-backend/provider.tf` pins AWS provider **4.27.0**, but
   `backend.tf` uses the **2.x-style** inline `versioning {}` and
   `server_side_encryption_configuration {}` blocks - those were removed in
   provider 4.0. As written the lab cannot plan on the pinned version; the
   adapted copy splits them into `aws_s3_bucket_versioning` /
   `aws_s3_bucket_server_side_encryption_configuration` resources.
2. `labs/s3-backend/main.tf` imports `./modules/globals` but the module file
   ships at `backend-s3/modules/globals/` - path mismatch.
3. The `aws_s3_bucket_policy` principals use `"USER:arn"`, which is not a
   valid ARN form.
4. LocalStack needs the **sts** service enabled for `backend "s3"` account
   resolution (Services: `s3,dynamodb,ec2,iam,sts`).
5. Terraform >= 1.10 deprecates the backend's `dynamodb_table` parameter in
   favor of `use_lockfile` (S3 native locking) - the lab still works with a
   warning.

## GUI options for viewing the emulated AWS resources

LocalStack **community edition has no built-in web UI** (verified: `/web-ui`
returns 404). Options to *see* the resources:

1. **AWS CLI pointed at LocalStack** (no install needed beyond `aws` CLI):
   ```bash
   export AWS_ENDPOINT_URL=http://localhost:4566 \
          AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test
   aws --endpoint-url=$AWS_ENDPOINT_URL s3 ls
   aws --endpoint-url=$AWS_ENDPOINT_URL s3api list-buckets
   aws --endpoint-url=$AWS_ENDPOINT_URL dynamodb list-tables
   aws --endpoint-url=$AWS_ENDPOINT_URL ec2 describe-instances
   ```

2. **LocalStack Pro web dashboard** (paid, license required):
   `docker run ... -e LICENSE=<key> ... localstack/localstack-pro`, then open
   `http://localhost:4566/web-ui` - a full GUI showing buckets, tables,
   messages, logs, etc.

3. **Any AWS SDK/console-style tool with a custom endpoint** - e.g. point the
   `aws` CLI, `s3browser`, or a cloud-IDE plugin at `http://localhost:4566`
   with dummy credentials.

4. **Terraform itself** - `terraform state list`, `terraform show`, and
   `terraform plan` all reflect the emulated resources live.

The `run-aws-lab.sh` script prints the proof automatically (state JSON from
the bucket + `terraform state list`).
