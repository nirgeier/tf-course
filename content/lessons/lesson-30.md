- This lab shows how to package infrastructure as a **module** - reusable, parameterized
  code with its own inputs and outputs - and how to consume one from the Terraform Registry.

---

## 01. Why modules?

- A module is a folder of `.tf` files that other configurations can call.
- Modules let you separate concerns: one module per concern (networking,
  compute, globals), composed into a root configuration.
- A module exposes **input variables** (parameters) and **outputs**
  (values returned to the caller).

- Every Terraform configuration is technically a module; the root module is the one you run
  `terraform apply` in.

---

## 02. Calling a module

- The sample in `labs/modules/main.tf` calls a community module from GitHub and passes it arguments through
  variables:

```hcl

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

- with matching inputs in `variables.tf`:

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

- Key points:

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

- Version any remote source with `version`, `ref` or a `git` commit argument.

---

## 04. The globals pattern

- A very common pattern (used throughout the AWS labs of this course) is a `modules/globals` module that
  centralizes shared values and re-exports them as outputs:

```hcl
# modules/globals/vars.tf
variable "region" {
  default = "us-east-1"
}

output "region" {
  value = var.region
}
```

- and consumed by the root module:

```hcl
module "globals" {
  source = "./modules/globals"
}

provider "aws" {
  region = module.globals.region
}
```

- This gives you a single place to change shared configuration, and makes each consumer
  module self-documenting about what it needs.

---

## 05. Build your own module from scratch

- Everything so far consumed someone else's module.
- The rest of this section builds one: a small `label` module that standardizes naming and
  tags, then uses it from a root configuration.
- No cloud account needed - it uses no resources, only locals and outputs.

### a. When to extract a module

- Extract when at least one holds:

- the same block is pasted in 2+ places,
- the block has invariants callers must not break (encryption, tags, naming),
- the block is a concept ("a queue with its dead-letter policy").

- Do not wrap a single resource "just because" - every module is indirection you will have
  to debug later.

### b. Scaffold the module

```sh
mkdir -p ~/terraform-workshop/30-modules/modules/label
cd ~/terraform-workshop/30-modules
```

- A module is just a folder of `.tf` files.
- Four files is the conventional shape: `versions.tf`, `variables.tf`, `main.tf`, `outputs.tf`.

- `modules/label/versions.tf` - what the module needs, not what the caller needs:

```hcl
terraform {
  required_version = ">= 1.5.0"
}
```

- `modules/label/variables.tf` - the module's public API.
- Everything callers can set lives here, with a type, a description and `validation` where a wrong
  value would be expensive:

```hcl
variable "name" {
  description = "Base name of the resource"
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.name))
    error_message = "name must be lowercase letters, digits or dashes (2-21 chars)."
  }
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be dev, staging or prod."
  }
}

variable "extra_tags" {
  description = "Additional tags merged into the default set"
  type        = map(string)
  default     = {}
}
```

- `modules/label/main.tf` - the implementation.
- Callers never see this part:

```hcl
locals {
  prefix = "${var.environment}-${var.name}"
  tags = merge(
    {
      managed-by  = "terraform"
      environment = var.environment
    },
    var.extra_tags,
  )
}
```

- `modules/label/outputs.tf` - the only values the caller can reach:

```hcl
output "prefix" {
  description = "Namespaced name for every resource in this stack"
  value       = local.prefix
}

output "tags" {
  description = "Standard tag set for every resource"
  value       = local.tags
}
```

### c. Call it from the root module

- `main.tf` in the project root:

```hcl
module "app" {
  source = "./modules/label"

  name        = "orders"
  environment = "dev"
  extra_tags  = { team = "payments" }
}

output "app_prefix" {
  value = module.app.prefix
}

output "app_tags" {
  value = module.app.tags
}
```

```sh
terraform init
terraform validate
terraform plan
terraform apply -auto-approve
terraform output
```

- `terraform init` records local modules in `.terraform/modules/modules.json`.
- Changes to a **local** module are picked up on the next command; remote sources (git,
  registry) only refresh with `terraform init -upgrade`.

### d. Prove the contract

- A module's validation is only real if you test it.
- Break it on purpose:

```sh
sed -i 's/environment = "dev"/environment = "production"/' main.tf
terraform plan
# Error: Invalid value for variable
#   environment must be dev, staging or prod.
sed -i 's/environment = "production"/environment = "dev"/' main.tf
```

- The caller gets a clear message instead of a half-applied mess.

### e. Optional inputs and object types

- Long input lists get unwieldy - group them into an object with `optional()` defaults:

```hcl
variable "settings" {
  description = "Fine tuning - every field has a default"
  type = object({
    replicas = optional(number, 1)
    logs     = optional(bool, true)
  })
  default = {}
}
```

- `optional(type, default)` lets callers set only what they care about: `settings = { replicas = 3 }` keeps `logs = true`.
- Mark secrets with `sensitive = true` - Terraform then hides the value from plan/apply output.

### f. Modules behave like resources

```hcl
module "queue" {
  for_each = toset(["orders", "events"])

  source = "./modules/label"
  name   = each.key
}
```

- `count` and `for_each` work on modules exactly as on resources.
- `source` must be a **literal string** - you cannot interpolate a variable into it.
- Per-instance differences go through variables.

### g. Providers and modules

- A child module **inherits** the caller's provider configuration - never
  put a `provider` block inside a module.
- Declare what you need in `required_providers` (versions.tf), not where it
  comes from.
- Pass aliased providers explicitly when the module needs a specific one:

```hcl
module "west" {
  source    = "./modules/label"
  providers = { aws = aws.west }
}
```

### h. Share it

```hcl
# same repository - a relative path
source = "./modules/label"

# git - // separates the repo from the module folder, ref pins a tag
source = "git::https://github.com/you/infra-modules.git//label?ref=v1.2.0"

# public registry - provider and name come from the repo name
source  = "terraform-aws-modules/vpc/aws"
version = "~> 5.0"
```

- Never point production at a branch - pin a tag or commit.
- Bump the version deliberately and read the module's CHANGELOG.

### i. Module checklist

- inputs: type, description, sensible defaults, validation for the risky ones
- outputs: everything the caller needs, nothing more
- no `provider` blocks, no backend configuration
- `versions.tf` with `required_version` + `required_providers`
- a README with a usage example
- `terraform fmt -check` and `terraform validate` in CI
- one module = one concept; compose small modules instead of one mega-module
- refactoring into a module?
- Move state with `moved` blocks instead of destroy/recreate

### j. Cleanup

```sh
cd ~/terraform-workshop/30-modules
terraform destroy -auto-approve   # no resources - removes outputs from state
cd ~ && rm -rf ~/terraform-workshop/30-modules
```

---

## 06. Explore the module interactively

```sh
echo 'module' | terraform console   # not a command - use the CLI below
terraform init
terraform plan
terraform output
terraform graph | dot -Tsvg > graph.svg   # see the module graph
```

---

## 07. Cleanup

```sh
terraform destroy -auto-approve
```

> **Note**
> The sample targets AWS - it requires credentials and a free-tier eligible
> region. Everything except the actual `apply` works offline.
