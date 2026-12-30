- Import adopts a resource that already exists into Terraform state - without recreating it.
- This is the everyday rescue operation: someone clicked in the console, and now Terraform
  has to learn about it.

## 01. Create a queue outside Terraform

```bash
aws sqs create-queue --queue-name imported-queue
aws sqs get-queue-url --queue-name imported-queue
```

- Terraform knows nothing about it.

## 02. Write the configuration that should own it

```bash
mkdir -p ~/terraform-aws-labs/06-import
cd ~/terraform-aws-labs/06-import
cp ../provider.tf .
```

- `main.tf`:

```bash
cat <<'EOF' > main.tf
resource "aws_sqs_queue" "imported" {
  name = "imported-queue"
}
EOF
```

## 03. Plan - it proposes to create what already exists

```bash
terraform init
terraform plan     # proposes to CREATE it - the queue already exists!
```

- Without state, Terraform has no idea the queue exists.
- Applying now would fail - the name is taken.

## 04. Import it

- The import id for an SQS queue is its URL:

```bash
terraform import aws_sqs_queue.imported \
  "$(aws sqs get-queue-url --queue-name imported-queue --query QueueUrl --output text)"

terraform state list
terraform plan
```

- `terraform import` fills the state from the real resource; it does not read or change the configuration
  - that is your job, and the plan after the import shows exactly where configuration and
  reality disagree.

- The plan may still show a few attribute differences (for example `max_message_size`): the emulator
  returns its own defaults for some queue attributes, which differ from the provider
  defaults.
- That is expected - import only fills the state, and the next apply aligns the resource
  with your configuration.
- Read the plan and decide whether you want to change the configuration or the resource.

## 05. Declarative import

- Modern Terraform can also import declaratively - in `main.tf`:

```hcl
import {
  to = aws_sqs_queue.imported
  id = "https://127.0.0.1:9297/000000000000/imported-queue"
}
```

- then `terraform plan` generates the state entry on the next apply.
- The `import` block is reviewable in code, unlike a one-off CLI command - and it can be removed
  after the import succeeded. `terraform plan -generate-config-out=generated.tf` also writes the matching configuration for you.
