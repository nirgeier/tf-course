- Resources with hardcoded values do not scale.
- This lab adds the two pieces that make a configuration reusable: input **variables** and
  output **values** - here on an SQS queue.

- Create a new lab directory:

```bash
mkdir -p ~/terraform-aws-labs/02-sqs-queue
cd ~/terraform-aws-labs/02-sqs-queue
cp ../provider.tf .
```

## 01. variables.tf

```bash
cat <<'EOF' > variables.tf
variable "queue_name" {
  description = "Name of the orders queue"
  type        = string
  default     = "lab-orders"
}
EOF
```

## 02. main.tf

```bash
cat <<'EOF' > main.tf
resource "aws_sqs_queue" "orders" {
  name = var.queue_name
}
EOF
```

## 03. outputs.tf

```bash
cat <<'EOF' > outputs.tf
output "queue_url" {
  description = "URL of the orders queue"
  value       = aws_sqs_queue.orders.url
}
EOF
```

- An output exposes a value of the configuration: for humans reading `terraform output`, for other tools
  consuming it, and for other configurations using this one as a module.

## 04. Apply and inspect

```bash
terraform init
terraform apply -auto-approve
terraform output
terraform output -raw queue_url
```

## 05. Use the output with the AWS CLI

```bash
QUEUE_URL="$(terraform output -raw queue_url)"

aws sqs list-queues
aws sqs send-message --queue-url "$QUEUE_URL" --message-body "order-1001"
aws sqs receive-message --queue-url "$QUEUE_URL"
```

- The queue receives the message and hands it back - one more time and the emulator marks it
  invisible for the visibility timeout, exactly like SQS.

## 06. Exercise

- Change the default of `queue_name` to `"lab-orders-v2"` and run `terraform plan`.
- Because `name` is a force-new attribute, Terraform proposes to replace the queue - read the
  plan before answering.
- A "replace" means destroy + create, which for a queue means losing its messages.
