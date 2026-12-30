- The first real resource: an S3 bucket.
- This is the whole Terraform loop - write, init, plan, apply - against the emulator instead
  of AWS, plus the point every beginner misses: Terraform only manages what is in its state.

- Create a lab directory and copy the shared provider configuration:

```bash
mkdir -p ~/terraform-aws-labs/01-s3-bucket
cd ~/terraform-aws-labs/01-s3-bucket
cp ../provider.tf .
```

## 01. Create main.tf

```bash
cat <<'EOF' > main.tf
resource "aws_s3_bucket" "logs" {
  bucket = "lab-logs-bucket"
}
EOF
```

- A resource block has three parts: the resource type (`aws_s3_bucket`), the local name (`logs` - how the
  rest of the configuration refers to it) and the arguments (`bucket`).

## 02. Run the core loop

```bash
terraform init
terraform validate
terraform plan
terraform apply      # type yes when prompted
```

- `init` downloads the AWS provider and prepares the working directory.
- `validate` checks the syntax and the references.
- `plan` shows what would change - always read it before applying.
- `apply` executes the plan.

- Terraform called the AWS Emulator (not AWS) to create the bucket.

## 03. Verify with the AWS CLI

- Both tools see the same emulator state:

```bash
aws s3 ls
aws s3api list-buckets --query "Buckets[].Name" --output table
terraform state list
```

- Terraform records what it created in `terraform.tfstate` - the CLI sees the resource in the emulator,
  Terraform sees it in its state.
- They agree because Terraform just created it.

## 04. Create something outside Terraform

- Put a file in the bucket with the CLI:

```bash
echo "hello from the emulator" > hello.txt
aws s3 cp hello.txt s3://lab-logs-bucket/hello.txt
aws s3 ls s3://lab-logs-bucket/
```

## 05. Exercise

- Run `terraform plan` again.
- Terraform does not manage the object you uploaded with the CLI, so the plan stays clean -
  only resources in the state are Terraform's responsibility.
- That is the same blind spot that later becomes drift (lesson on drift detection).

- Keep this bucket around: the drift-detection lab will use it.
