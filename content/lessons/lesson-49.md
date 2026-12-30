- Data sources read information Terraform does not manage - they never create anything.
- This lab reads who you are and where you run from the emulator.

```bash
mkdir -p ~/terraform-aws-labs/04-data-sources
cd ~/terraform-aws-labs/04-data-sources
cp ../provider.tf .
```

## 01. main.tf

```bash
cat <<'EOF' > main.tf
data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

output "account_id" {
  value = data.aws_caller_identity.current.account_id
}

output "caller_arn" {
  value = data.aws_caller_identity.current.arn
}

output "region" {
  value = data.aws_region.current.name
}
EOF
```

- A `data` block is read, not created: it queries the provider during plan/apply and stores
  the result in the state. `aws_caller_identity` answers "who am I", `aws_region` answers "where am I".

## 02. Apply - nothing is created, the outputs are filled

```bash
terraform init
terraform apply -auto-approve
terraform output
```

## 03. Compare with the CLI

```bash
aws sts get-caller-identity
echo "$AWS_REGION"
```

- You should see the same account id (`000000000000`) and region (`us-east-1`).
- The emulator serves a single region per process - to test another region you would start
  another emulator on another port.

## 04. Exercise

- `terraform state list` shows the data sources as well.
- What happens to them on `terraform destroy`?
- (Nothing - there is nothing to delete.)
