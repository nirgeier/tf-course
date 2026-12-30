- The habits that separate a Terraform beginner from a professional - the checklist from the
  ProgrammingKnowledge full course ("best practices and common mistakes"), condensed into
  rules you can apply today.

---

## 01. The golden rules

- 1.
- **Always `plan` before `apply`** - and read the plan.
- A plan with `destroy` you didn't expect is the course's most important warning sign.
- 2.
- **Never commit state** - `*.tfstate` can contain secrets in plaintext; keep it in a remote
  backend with locking (lesson 17).
- 3.
- **Never hardcode** values that change - regions, sizes, names, counts belong in variables
  with sensible defaults.
- 4.
- **Pin versions** - `required_version` and provider constraints in `versions.tf`; commit `.terraform.lock.hcl` for exact
  reproducibility.
- 5.
- **One file per concern** - `main.tf`, `variables.tf`, `outputs.tf`, `providers.tf`, `versions.tf` (see `templates/` in this course).
- 6.
- **Use modules** the moment a folder is reused twice.
- 7.
- **Least privilege** - the Terraform credential should only touch what the stack needs.

---

## 02. Common mistakes (and the fix)

| Mistake                                | Fix                                        |
| -------------------------------------- | ------------------------------------------ |
| `terraform apply` without reading plan | `plan` first; `-out=tfplan` for big changes |
| State committed to Git                  | `.gitignore` + remote backend               |
| Hardcoded AMI IDs / instance sizes      | variables + `.tfvars` per environment       |
| Editing state by hand                   | `terraform state` commands or `-replace`    |
| Giant single state for the whole company| split into per-stack states, share outputs  |
| `count` for everything                  | `for_each` with stable keys (lesson 14)     |
| Secrets in `.tf` files                  | secret managers / Vault, `sensitive = true` |
| No locking in a team                    | S3+DynamoDB / Terraform Cloud backend       |

---

## 03. Sensible defaults vs explicitness

```hcl
variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"          # safe default...

  validation {                 # ...but enforce the contract
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be dev, staging or prod."
  }
}
```

---

## 04. A project hygiene checklist

- [ ] `terraform fmt -check -recursive` passes
- [ ] `terraform validate` passes
- [ ] `.gitignore` covers `.terraform/`, `*.tfstate*`, `*.tfvars`
- [ ] `versions.tf` pins Terraform + providers
- [ ] Remote backend with locking configured
- [ ] No credentials anywhere in the repo
- [ ] README explains how to run the stack
- [ ] `destroy` tested in a sandbox before touching real environments

---

## 05. Interview-frequency facts

- The same checklist doubles as Terraform Associate exam prep: what state is for, why
  locking exists, `for_each` vs `count`, workspace isolation, `import`, plan files, and the difference
  between `refresh` and `apply -refresh-only`.

---

## 06. Keep practicing

- Run the checklist against `templates/` - every item should pass.
- Then walk the capstone project (lesson 27) end to end.
