- Two resources that know about each other.
- A DynamoDB table and an SQS queue whose name is *derived* from the table - the reference
  between them is what teaches Terraform about ordering.

- Create a new lab directory:

```bash
mkdir -p ~/terraform-aws-labs/03-dynamodb
cd ~/terraform-aws-labs/03-dynamodb
cp ../provider.tf .
```

## 01. main.tf - a table plus a queue that depends on it

```bash
cat <<'EOF' > main.tf
resource "aws_dynamodb_table" "orders" {
  name         = "lab-orders"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "order_id"

  attribute {
    name = "order_id"
    type = "S"
  }
}

resource "aws_sqs_queue" "order_events" {
  name = "${aws_dynamodb_table.orders.name}-events"
}

output "table_arn" {
  value = aws_dynamodb_table.orders.arn
}

output "events_queue_url" {
  value = aws_sqs_queue.order_events.url
}
EOF
```

- `${aws_dynamodb_table.orders.name}` is an interpolation: the queue name is only known after the table exists.

## 02. Apply

```bash
terraform init
terraform apply -auto-approve
terraform output
```

## 03. The implicit dependency graph

- The reference creates an implicit dependency: Terraform knows the queue must wait for the
  table.
- Look at the graph:

```bash
terraform graph | grep -E 'dynamodb|sqs'
```

- You do not declare this dependency anywhere - it follows from the expression.

## 04. Verify and use both resources

```bash
aws dynamodb list-tables
aws dynamodb describe-table --table-name lab-orders --query "Table.TableStatus"

aws dynamodb put-item --table-name lab-orders \
  --item '{"order_id": {"S": "order-1"}, "total": {"N": "42"}}'
aws dynamodb get-item --table-name lab-orders \
  --key '{"order_id": {"S": "order-1"}}'

aws sqs list-queues
```

- The DynamoDB item is written and read back with the CLI, outside Terraform - the same "not
  in state" situation as the S3 object in the first lab.

## 05. Exercise

- Run `terraform state list` - note how each resource is addressed (`aws_dynamodb_table.orders`, `aws_sqs_queue.order_events`).
- The address is `type.local_name`, and modules and `count`/`for_each` add prefixes and keys to it later.

- If an operation above returns "not implemented", that is an emulator fidelity gap; the
  Terraform part of the lab is still complete.
