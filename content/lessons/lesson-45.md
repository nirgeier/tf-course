- This section mirrors the Killercoda **Terraform AWS Labs** scenario as course lessons -
  every step of the scenario is one lesson, with the full lab content.
- Everything runs against the **AWS Emulator**, a local service that speaks the AWS APIs, so
  no real AWS account is involved and nothing costs money.
- The interactive version is at
  <https://killercoda.com/codewizard/scenario/TerraformAWSLabs>.

- The lab machine ships with Terraform, AWS CLI v2 and the emulator preinstalled.
- On a plain Ubuntu machine you install the emulator from its deb package:

```bash
curl -fsSL --retry 3 -o /tmp/aws-emulator.deb \
  "https://downloads.aws.com/aws-emulator/packages/aws-emulator/LTS/latest/aws-emulator_amd64.deb"
sudo apt-get install -y /tmp/aws-emulator.deb
```

## 01. Verify the tools are installed

```bash
terraform version
aws --version
aws-emulator -v
```

## 02. The emulator environment

- The environment for talking to the emulator is already exported in your shell.
- Look at it:

```bash
env | grep -E '^AWS_|^TF_'
```

- If the variables are missing (for example in a new shell), load them:

```bash
source /etc/profile.d/aws-emulator.sh
```

- or export them manually:

```bash
export AWS_ENDPOINT_URL=https://127.0.0.1:9297
export AWS_CA_BUNDLE=$HOME/.aws/emulator/9297/ca.pem
export AWS_SHARED_CREDENTIALS_FILE=$HOME/.aws/emulator/9297/emulator_credentials
export AWS_CONFIG_FILE=$HOME/.aws/emulator/9297/config
export AWS_REGION=us-east-1
export AWS_DEFAULT_REGION=us-east-1
export AWS_EC2_METADATA_DISABLED=true
```

- The emulator has no anonymous mode: `aws --no-sign-request` fails with `MissingAuthenticationToken`, and without credentials you get
  `NoCredentials`.
- The credentials are generated when the emulator starts, so reload the variables after a
  restart.

## 03. Check that the emulator is alive

```bash
curl --cacert "$AWS_CA_BUNDLE" "$AWS_ENDPOINT_URL/__admin/health"

```

- The emulator authenticates requests with SigV4, using per-run credentials generated at
  startup.
- Ask it who you are:

```bash
aws sts get-caller-identity
```

- You will see the single emulator account `000000000000` and the user `emulator` - there is no real AWS
  account behind this.

## 04. The workspace

- List the (empty) AWS resources:

```bash
aws s3 ls
aws sqs list-queues
aws dynamodb list-tables
```

- Your workspace is `~/terraform-aws-labs` with the shared provider configuration:

```bash
cd ~/terraform-aws-labs
cat provider.tf
```

```hcl
# Shared provider configuration for the Terraform AWS Labs.
# Copy this file into every step directory: cp ../provider.tf .

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Everything talks to the AWS Emulator running on this machine -
# these are not real AWS APIs and no AWS account is involved.
provider "aws" {
  region = "us-east-1"

  endpoints {
    s3       = "https://127.0.0.1:9297"
    sqs      = "https://127.0.0.1:9297"
    dynamodb = "https://127.0.0.1:9297"
    iam      = "https://127.0.0.1:9297"
    sts      = "https://127.0.0.1:9297"
  }

  s3_use_path_style = true

  # The emulator does not implement the real account and metadata APIs.
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
}
```

- Note two things in `provider.tf`:

- `endpoints { ... }` sends every service call to `https://127.0.0.1:9297`
- `s3_use_path_style = true` keeps S3 requests as `https://127.0.0.1:9297/bucket-name` (the emulator endpoint is an IP, so SDKs cannot put the bucket in the host name)

## 05. A word on fidelity

- The emulator implements services from the AWS API models, but not every operation of every
  service is supported yet (CloudFormation, EC2 and others are still growing).
- If a command returns "not implemented", that is an emulator gap - not your mistake.

- The next lessons build resources one lab at a time.
- Each one is self-contained, but they share the same workspace and the same emulator - a
  resource created in one lesson is still there in the next until you destroy it.
