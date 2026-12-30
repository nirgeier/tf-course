- "Terraform won't run it" is not the same as "Terraform works".
- This lab covers the testing ladder from the DevOps Directive course ("Testing Terraform
  Code") and the syllabus: built-in checks, the native test framework, linters and security
  scanners.

---

## 01. The cheap checks first

```sh
terraform fmt -check -recursive   # formatting
terraform validate                # syntax + internal consistency
terraform plan -detailed-exitcode # 0 = no changes, 2 = changes pending
```

- `validate` catches typos, wrong argument names and unknown resources - run it in every commit.

---

## 02. Built-in validation on variables and resources

```hcl
variable "instance_type" {
  type    = string
  default = "t2.micro"

  validation {
    condition     = contains(["t2.micro", "t3.micro", "t3.small"], var.instance_type)
    error_message = "Only t2/t3 micro and small instances are allowed."
  }
}

resource "aws_instance" "web" {
  ami           = var.ami_id
  instance_type = var.instance_type

  lifecycle {
    precondition {
      condition     = var.ami_id != ""
      error_message = "ami_id must be provided."
    }
  }
}
```

- `terraform validate` and `terraform plan` now fail with your own message - policy enforcement at the configuration
  layer.

---

## 03. The native test framework: `terraform test`

- Terraform 1.6+ ships a built-in test runner.
- Files named `*.tftest.hcl` describe scenarios; `terraform test` runs them:

```hcl

run "namespace_created" {
  command = plan

  assert {
    condition     = kubernetes_namespace.this.metadata[0].name == "codewizard"
    error_message = "Namespace name is wrong"
  }
}

run "prod_has_three_files" {
  command = apply

  variables {
    number_of_files = 3
  }

  assert {
    condition     = length(local_file.demo) == 3
    error_message = "Expected 3 files"
  }
}
```

```sh
terraform test          # runs every *.tftest.hcl in the directory
terraform test -verbose # step-by-step output
```

- A `command = plan` run is free - no resources are created - which makes it perfect for CI on every
  pull request.

---

## 04. Linters and security scanners

```sh
# tflint - catches bugs, deprecated syntax, missing provider constraints
tflint --init && tflint

# checkov / tfsec - policy + security scanning (CIS, least privilege, ...)
checkov -d .
tfsec .
```

- Typical findings they catch for you: public S3 buckets, `0.0.0.0/0` ingress on management ports,
  unencrypted state buckets, missing tags.

---

## 05. Heavier options (when you outgrow the above)

- **Terratest** - Go-based end-to-end tests that apply real infrastructure,
  verify it (HTTP checks, DB connections) and destroy it.
- **kitchen-terraform** - Test Kitchen integration for the same lifecycle.
- **Sentinel / OPA** - policy-as-code engines for organizations (lesson 12
  of the syllabus).

> **Tip**
> Test pyramid for Terraform: `fmt`/`validate` on every edit → `tflint` +
> `checkov` on every commit → `terraform test` (plan runs) on every PR →
> full apply/destroy Terratest nightly.

---

## 06. Cleanup

```sh
rm -f *.tftest.hcl.bak
terraform destroy -auto-approve
```
