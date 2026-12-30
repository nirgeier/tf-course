- The same resource block, many instances. `count` and `for_each` are Terraform's two ways to repeat
  a resource - and they behave very differently when something is removed from the middle.

```bash
mkdir -p ~/terraform-aws-labs/05-count-for-each
cd ~/terraform-aws-labs/05-count-for-each
cp ../provider.tf .
```

## 01. main.tf

```bash
cat <<'EOF' > main.tf
locals {
  team_buckets = toset(["alpha", "beta", "gamma"])
}

resource "aws_s3_bucket" "by_count" {
  count  = 2
  bucket = "lab-count-${count.index}"
}

resource "aws_s3_bucket" "by_foreach" {
  for_each = local.team_buckets
  bucket   = "lab-team-${each.key}"
}

output "by_count_ids" {
  value = aws_s3_bucket.by_count[*].id
}

output "by_foreach_ids" {
  value = { for k, b in aws_s3_bucket.by_foreach : k => b.id }
}
EOF
```

- `count` gives each instance a numeric index: `[0]`, `[1]`, ... available as `count.index`.
- `for_each` takes a map or a set and gives each instance a key: `["alpha"]`, `["beta"]`, ... available as `each.key` (and `each.value` for maps).
- The `[*]` splat and the `for` expression turn the instances back into outputs.

## 02. Apply and inspect

```bash
terraform init
terraform apply -auto-approve
terraform output
terraform state list
aws s3 ls
```

- Notice the state addresses: `aws_s3_bucket.by_count[0]`, `aws_s3_bucket.by_foreach["alpha"]`, ...

## 03. Exercise - the middle-removal problem

- Change `count = 2` to `count = 1` and run `terraform plan`.

- Terraform destroys the bucket at index `[1]` and keeps `[0]` - with `count`, removing an item
  from the *middle* of a list shifts every index, and Terraform can only match instances by
  position, so it may destroy and recreate resources that did not really change.

- With `for_each` keyed by name, removing `"beta"` only touches `"beta"`.

- Set `count` back to `2` and apply before moving on.
