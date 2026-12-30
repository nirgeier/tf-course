## Terraform CLI docs - `terraform providers`

- Docs: [https://developer.hashicorp.com/terraform/cli/commands/providers](https://developer.hashicorp.com/terraform/cli/commands/providers)

#### Notes

- The `terraform providers` command evaluates the configuration and prints its provider requirements.

## 01. Which providers does this configuration need?

```sh
terraform providers            # requirements of the root module
terraform providers schema -json   # full schema of all providers
terraform providers lock       # write .terraform.lock.hcl entries
```

- The output shows every provider the configuration depends on, with the version constraints collected from all modules.

## 02. Why it matters

- Missing or conflicting provider versions are one of the most common `init` failures - `providers` shows the requirement tree without applying anything.
- `providers schema -json` is the canonical source for IDE plugins and validation tools.

  | Command                          | Description                                  |
  | -------------------------------- | -------------------------------------------- |
  | `terraform providers`            | provider requirement tree                    |
  | `terraform providers schema`     | human-readable provider schemas              |
  | `terraform providers schema -json` | schemas as JSON (tooling)                  |
  | `terraform providers lock`       | pin provider checksums in the lock file      |

## 03. Hands-On

- Add a second provider (for example `random`) to the lab configuration and watch `terraform providers` show both; then run `terraform providers lock` and inspect `.terraform.lock.hcl`.
