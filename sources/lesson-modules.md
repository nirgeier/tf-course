This lab shows how to package infrastructure as a **module** - reusable,
parameterized code with its own inputs and outputs - and how to consume one
from the Terraform Registry.

---

## 01. Why modules?

- A module is a folder of `.tf` files that other configurations can call.
- Modules let you separate concerns: one module per concern (networking,
  compute, globals), composed into a root configuration.
- A module exposes **input variables** (parameters) and **outputs**
  (values returned to the caller).

Every Terraform configuration is technically a module; the root module is
the one you run `terraform apply` in.

---

## 02. Calling a module

The sample in `labs/modules/main.tf` calls a community module from GitHub
and passes it arguments through variables:

```hcl
# Demonstration of passing arguments in module using variable
module "module-example" {
  source = "github.com/Patelvijaykumar/terraform-aws-instance-template.git"

  region        = "${var.region}"
  ami_id        = "${var.ami_id}"
  instance_type = "${var.instance_type}"
  tag           = "${var.tag}"
}

output "instance_public_ip_address" {
  value = "${module.module-example.instance_ip}"
}
```

with matching inputs in `variables.tf`:

```hcl
variable "region" {
  default = "us-east-1"
}

variable "ami_id" {
  default = "ami-035b3c7efe6d061d5"
}

variable "instance_type" {
  default = "t2.micro"
}

variable "tag" {
  default = "t2.micro"
}
```

Key points:

- `source` can be a local path, a registry module, a Git URL or HTTP.
- You reference module outputs with `module.<NAME>.<OUTPUT>`.
- Keep module parameters in variables so the root configuration stays
  environment-agnostic.

---

## 03. Module sources

| Source                          | Example                                              |
| ------------------------------- | ---------------------------------------------------- |
| Local path                      | `source = "./modules/globals"`                       |
| Terraform Registry              | `source = "terraform-aws-modules/vpc/aws"`           |
| Git                             | `source = "github.com/org/repo.git"`                 |
| HTTP URL                        | `source = "https://example.com/module.zip"`          |

Version any remote source with `version`, `ref` or a `git` commit argument.

---

## 04. The globals pattern

A very common pattern (used throughout the AWS labs of this course) is a
`modules/globals` module that centralizes shared values and re-exports them
as outputs:

```hcl
# modules/globals/vars.tf
variable "region" {
  default = "us-east-1"
}

output "region" {
  value = var.region
}
```

and consumed by the root module:

```hcl
module "globals" {
  source = "./modules/globals"
}

provider "aws" {
  region = module.globals.region
}
```

This gives you a single place to change shared configuration, and makes each
consumer module self-documenting about what it needs.

---

## 05. Explore the module interactively

```sh
echo 'module' | terraform console   # not a command - use the CLI below
terraform init
terraform plan
terraform output
terraform graph | dot -Tsvg > graph.svg   # see the module graph
```

---

## 06. Cleanup

```sh
terraform destroy -auto-approve
```

> **Note**
> The sample targets AWS - it requires credentials and a free-tier eligible
> region. Everything except the actual `apply` works offline.