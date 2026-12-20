This lab covers Terraform's iteration and expression toolkit: the `count`
meta-argument, `for_each`, dynamic blocks, and the built-in function library
used to build real (and repeatable) infrastructure.

All samples run locally against the `local_file` / `local` providers - no
cloud account required.

---

## 01. `count` - create N identical resources

The `count` meta-argument accepts a whole number and creates that many
instances of the resource. Each instance gets a distinct object with a
`count.index` attribute starting at 0:

```hcl
### This demo will create local files with a prefix counter index
### https://registry.terraform.io/providers/hashicorp/local/latest/docs/resources/file
resource "local_file" "counter_demo" {

  # The count meta-argument creates that many instances of the resource.
  # This `count` object has one attribute: `count.index` starting with 0
  count = 3

  # The content of the file
  content = "Count index: ${count.index}"

  # The file name to generate
  filename = "${path.cwd}/counter-${count.index}.txt"
}
```

Run it:

```sh
terraform init
terraform plan
terraform apply -auto-approve
ls counter-*.txt
```

> **Warning**
> `count` indexes resources **positionally**. Removing an item in the middle
> renumbers everything after it and forces destroy/recreate - which is the
> main reason `for_each` exists.

---

## 02. `count` with a variable

Make the number of resources configurable instead of hardcoded:

```hcl
variable "number_of_files" {}

resource "local_file" "demo1" {
  count    = var.number_of_files
  content  = count.index
  filename = "${path.cwd}/demo-${count.index}.txt"
}
```

```sh
terraform plan -var="number_of_files=5"
```

---

## 03. `count` + workspace

Combine `count` with the current workspace to generate per-environment files
(used later by the Workspaces lab):

```hcl
variable "number_of_files" {}

resource "local_file" "demo1" {
  count    = var.number_of_files
  content  = count.index
  filename = "${path.cwd}/${terraform.workspace}-${count.index}.txt"
}
```

```sh
terraform workspace new dev
terraform apply -var="number_of_files=1"
terraform workspace new prod
terraform apply -var="number_of_files=3"
# files are now dev-0.txt, prod-0.txt, prod-1.txt, prod-2.txt
```

---

## 04. `for_each` - iterate maps and sets

`for_each` iterates over a **map or set** and gives each instance a stable
`each.key` / `each.value` pair:

```hcl
locals {
  file_names = ["aa", "b", "c", "a"]
}

resource "local_file" "demo1" {

  for_each = { for key, value in local.file_names : key => value }

  content  = each.value
  filename = "${path.cwd}/${each.key}.txt"
}
```

> **Note**
> Keys must be unique - `"a"` appears twice in the list above, so the
> resulting map has only one `a` entry. That deduplication is exactly the
> stability `count` lacks.

---

## 05. Dynamic blocks

`dynamic "block"` generates nested blocks from a collection. This AWS sample
opens one `ingress` rule per entry of a map variable:

```hcl
variable "ports" {
  type = map(list(string))
  default = {
    "22"  = ["127.0.0.1/32", "192.168.0.0/24"]
    "443" = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "example" {
  name = "example" # can use expressions here

  dynamic "ingress" {
    for_each = var.ports
    content {
      from_port   = ingress.key
      to_port     = ingress.key
      cidr_blocks = ingress.value
      protocol    = "tcp"
    }
  }
}
```

---

## 06. Functions in the wild

Terraform ships a rich function library. Handy everyday examples:

```sh
echo 'split(",", "foo,bar,baz")' | terraform console
echo 'zipmap(["a","b"], [1,2])'  | terraform console
echo 'merge({a=1}, {b=2})'       | terraform console
```

The `labs/13-FunctionsB` folder holds more advanced samples
(`zipmap`, `file` from JSON/YAML).

---

## 07. Cleanup

```sh
terraform destroy -auto-approve
rm -f counter-*.txt demo-*.txt dev-*.txt prod-*.txt
```